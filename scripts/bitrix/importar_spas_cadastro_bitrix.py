#!/usr/bin/env python3
"""Importa os smart processes (SPAs) de cadastro do Bitrix24 para o Singu.

SPAs: 1316 Empresas (Clientes), 1320 Fornecedores, 1324 Transportadoras, 1328 Stakeholders (Empresas).
As três primeiras são fichas de cadastro com dados da Receita (CNPJ, razão social, endereço...) sem
vínculo com a empresa do CRM (companyId vazio): o elo com o Singu é o CNPJ. A 1328 liga uma empresa
do CRM (UF "EMPRESA | CAPTAÇÃO") a um contato achado pelo SDR (UF "CONTATO").

Regras:
- Só vincula a empresa que JÁ existe no Singu (CNPJ único entre as vivas); não cria empresa nem
  contato (isso é da importação de contatos/empresas). Ausentes saem no relatório.
- Item em etapa "Mal sucedido" (FAIL) fica fora. Vários itens da mesma empresa: vale o mais novo.
- companies: só preenche campo vazio (razão social, fantasia, fundação, capital, natureza, porte,
  situação, matriz) e liga o papel (is_customer/is_supplier/is_carrier) se estiver falso.
  Telefone/e-mail entram se a empresa ainda não tiver o mesmo número/e-mail; endereço só se ela não
  tiver nenhum. Rastro em companies.extra_data_rf.importacao_spa_bitrix (se for objeto ou nulo).
- 1320 -> suppliers (categoria do Bitrix; TRANSPORTADORA vai para carriers; CONCORRENTE fica fora).
  1324 -> carriers. Linha nova se a empresa não tiver; se tiver, só preenche categoria/spa_data vazios.
  spa_data guarda a ficha do Bitrix (id, etapa, categoria, CNAE, sócios não: são pessoas).
- 1328 -> company_stakeholder_map (empresa + contato), user_id = admin, papel "unknown".
- Relatório e CSV sem dado pessoal: só ids, campo e ação.

Sem --aplicar é só simulação. Variáveis: SINGU_DB_URL e BITRIX_WEBHOOK_URL ou BITRIX_MCP_URL.
"""
from __future__ import annotations

import argparse
import csv
import datetime as dt
import os
import sys
from collections import Counter, defaultdict
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
from bitrix_leitura import b24, listar_itens  # noqa: E402
from bitrix_spas_ficha import (COLS_EMPRESA, NOMES, PAPEL, UF_1328, a_preencher_empresa, bitrix_id,  # noqa: E402
                               falhou, ficha, fone_normalizado, unico)

ADMIN = "0b7c504d-b3d9-4144-b6b5-40a57b84feef"  # profile "Admin Promo Brindes"


def rotulos(url: str, et: int) -> dict:
    campos = b24(url, "crm.item.fields", {"entityTypeId": et})["result"]["fields"]
    return {k: {str(i["ID"]): i["VALUE"] for i in (v.get("items") or [])} for k, v in campos.items()}


def etapas(url: str) -> dict:
    r = b24(url, "crm.status.list", {"filter": {"%ENTITY_ID": "DYNAMIC_13"}})["result"]
    return {s["STATUS_ID"]: s["NAME"] for s in r}


SQL_EMPRESA_RASTRO = ("extra_data_rf = case when extra_data_rf is null then jsonb_build_object('importacao_spa_bitrix', %s::jsonb) "
                      "when jsonb_typeof(extra_data_rf) = 'object' then extra_data_rf || jsonb_build_object('importacao_spa_bitrix', %s::jsonb) "
                      "else extra_data_rf end")
SQL_ENDERECO = ("insert into public.company_addresses (company_id, tipo, is_primary, cep, logradouro, numero, bairro, cidade, "
                "estado, cidade_ibge, origem) select %s, 'comercial', true, %s, %s, %s, %s, %s, %s, "
                "(select ibge_code from public.cidades where ibge_code = %s), %s "
                "where not exists (select 1 from public.company_addresses where company_id = %s)")
SQL_PAPEL_LINHA = {
    "suppliers": ("insert into public.suppliers (company_id, categoria, spa_data) values (%s, %s, %s) on conflict (company_id) do nothing",
                  "update public.suppliers set categoria = coalesce(nullif(categoria, ''), %s), spa_data = case when spa_data is null then %s "
                  "when jsonb_typeof(spa_data) = 'object' and not spa_data ? 'bitrix_spa' then spa_data || %s else spa_data end "
                  "where company_id = %s"),
    "carriers": ("insert into public.carriers (company_id, spa_data) values (%s, %s) on conflict (company_id) do nothing",
                 "update public.carriers set spa_data = case when spa_data is null then %s when jsonb_typeof(spa_data) = 'object' "
                 "and not spa_data ? 'bitrix_spa' then spa_data || %s else spa_data end where company_id = %s"),
}


def main() -> int:  # noqa: C901, PLR0912, PLR0915 — orquestração linear: ler, comparar, gravar, relatar
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("--saida", required=True, type=Path, help="pasta do RELATORIO_SPAS.md e do CSV")
    ap.add_argument("--cache", type=Path, help="pasta de cache JSONL do Bitrix (reaproveita leitura)")
    ap.add_argument("--aplicar", action="store_true", help="grava (sem isto é só simulação)")
    ap.add_argument("--lote", type=int, default=200)
    a = ap.parse_args()
    url = os.environ.get("BITRIX_WEBHOOK_URL") or os.environ.get("BITRIX_MCP_URL")
    dsn = os.environ.get("SINGU_DB_URL")
    if not url or not dsn:
        print("defina SINGU_DB_URL e BITRIX_WEBHOOK_URL (ou BITRIX_MCP_URL)", file=sys.stderr)
        return 2
    import psycopg  # noqa: PLC0415 — só quando roda de verdade (os testes não precisam)
    from psycopg.types.json import Jsonb  # noqa: PLC0415

    nomes_etapa = etapas(url)
    itens = {et: sorted(listar_itens(url, et, a.cache), key=lambda i: -int(i["id"])) for et in NOMES}
    agora = dt.datetime.now(dt.timezone.utc).isoformat(timespec="seconds")
    cont, campos_cont, acoes = defaultdict(Counter), Counter(), []
    plano = []  # (et, item_id, company_id, {mudanças})

    def fora(et, iid, motivo):
        cont[et]["fora"] += 1
        cont[et][f"fora: {motivo}"] += 1
        acoes.append((et, iid, "", "fora", motivo))

    # autocommit no --aplicar: cada `with conn.transaction()` de lote vira transação própria e é salvo
    # ao terminar (sem isso o psycopg aninha tudo numa transação só). Gravação idempotente: rodar de novo retoma.
    with psycopg.connect(dsn, autocommit=a.aplicar) as conn:
        conn.execute("set statement_timeout = '15min'")
        por_cnpj = unico(conn.execute("select regexp_replace(cnpj, '\\D', '', 'g'), id from public.companies "
                                      "where deleted_at is null and cnpj is not null").fetchall())
        ambiguos = {r[0] for r in conn.execute("select regexp_replace(cnpj, '\\D', '', 'g') from public.companies where "
                                               "deleted_at is null and cnpj is not null group by 1 having count(*) > 1")}
        por_bx = unico(conn.execute("select bitrix_company_id, id from public.companies where deleted_at is null "
                                    "and bitrix_company_id is not null").fetchall())
        contatos = unico(conn.execute("select bitrix_contact_id, id from public.contacts where deleted_at is null and "
                                      "coalesce(is_duplicate,false) = false and bitrix_contact_id is not null").fetchall())

        alvos: dict = {}  # (et, company_id) -> (item, ficha)
        for et in (1316, 1320, 1324):
            rot = rotulos(url, et)
            for it in itens[et]:
                cont[et]["total"] += 1
                f = ficha(et, it, rot)
                if falhou(it):
                    fora(et, it["id"], "etapa Mal sucedido no Bitrix")
                elif not f["cnpj"]:
                    fora(et, it["id"], "sem CNPJ válido")
                elif f["cnpj"] in ambiguos:
                    fora(et, it["id"], "CNPJ duplicado no Singu")
                elif f["cnpj"] not in por_cnpj:
                    fora(et, it["id"], "empresa não está no Singu")
                elif f["categoria"] == "concorrente":
                    fora(et, it["id"], "categoria CONCORRENTE (não é fornecedor)")
                elif (et, por_cnpj[f["cnpj"]]) in alvos:
                    fora(et, it["id"], "mesma empresa em item mais novo da SPA")
                else:
                    alvos[(et, por_cnpj[f["cnpj"]])] = (it, f)
        ids = list({cid for _, cid in alvos})
        cols = list(COLS_EMPRESA) + list(PAPEL.values())
        atuais = {r[0]: dict(zip(cols + ["rastro_ok"], r[1:])) for r in conn.execute(
            f"select id, {', '.join(cols)}, coalesce(jsonb_typeof(extra_data_rf), 'null') in ('object', 'null') "
            "from public.companies where id = any(%s::uuid[])", (ids,))}
        fones = defaultdict(set)
        for cid, n in conn.execute("select company_id, numero_normalizado from public.company_phones where company_id = any(%s::uuid[])", (ids,)):
            fones[cid].add(n)
        emails = defaultdict(set)
        for cid, e in conn.execute("select company_id, lower(email) from public.company_emails where company_id = any(%s::uuid[])", (ids,)):
            emails[cid].add(e)
        com_endereco = {r[0] for r in conn.execute("select distinct company_id from public.company_addresses where company_id = any(%s::uuid[])", (ids,))}
        linhas = {t: {r[0]: r[1:] for r in conn.execute(
            f"select company_id, {'categoria' if t == 'suppliers' else 'null'}, spa_data is null or (jsonb_typeof(spa_data) = 'object' "
            f"and not spa_data ? 'bitrix_spa') from public.{t} where company_id = any(%s::uuid[])", (ids,))} for t in SQL_PAPEL_LINHA}

        for (et, cid), (it, f) in alvos.items():
            cont[et]["vinculaveis"] += 1
            atual = atuais[cid]
            m = {"empresa": a_preencher_empresa(atual, f, PAPEL[et] if not (et == 1320 and f["categoria"] == "transportadora") else "is_carrier")}
            atual.update(m["empresa"])  # outra SPA da mesma empresa não conta o mesmo campo duas vezes
            m["fones"] = list({fone_normalizado(t): t for t in f["telefones"] if fone_normalizado(t) not in fones[cid]}.values())
            fones[cid].update(fone_normalizado(t) for t in m["fones"])
            m["email"] = f["email"] if f["email"] and f["email"] not in emails[cid] else None
            emails[cid].add(f["email"])
            m["endereco"] = f["endereco"] if cid not in com_endereco and f["endereco"].get("logradouro") else None
            com_endereco.add(cid)
            tabela = None if et == 1316 else "carriers" if (et == 1324 or f["categoria"] == "transportadora") else "suppliers"
            spa = {"bitrix_spa": {"entityTypeId": et, "id": it["id"], "etapa": nomes_etapa.get(it.get("stageId")),
                                  "categoria": f["categoria"], "cnae_principal": f["cnae"], "cnaes_secundarios": f["cnae_sec"],
                                  "responsavel_bitrix_id": it.get("assignedById"), "importado_em": agora}}
            m["linha"] = None
            if tabela and cid not in linhas[tabela]:
                m["linha"] = ("cria", tabela, f["categoria"], spa)
                linhas[tabela][cid] = (f["categoria"], False)
            elif tabela and (linhas[tabela][cid][1] or (tabela == "suppliers" and not linhas[tabela][cid][0] and f["categoria"])):
                m["linha"] = ("preenche", tabela, f["categoria"], spa)
                linhas[tabela][cid] = (linhas[tabela][cid][0] or f["categoria"], False)
            m["rastro"] = {"entityTypeId": et, "id": it["id"], "campos": sorted(m["empresa"]), "em": agora} if atual["rastro_ok"] else None
            for c in m["empresa"]:
                campos_cont[f"{et} companies.{c}"] += 1
            for chave, rot_ in (("fones", "company_phones"), ("email", "company_emails"), ("endereco", "company_addresses")):
                if m[chave]:
                    campos_cont[f"{et} {rot_} (nova linha)"] += len(m[chave]) if chave == "fones" else 1
            if m["linha"]:
                campos_cont[f"{et} {m['linha'][1]} ({m['linha'][0]})"] += 1
            muda = [k for k in ("empresa", "fones", "email", "endereco") if m[k]]
            acao = "cria" if m["linha"] and m["linha"][0] == "cria" else "preenche" if muda or m["linha"] else "nada"
            cont[et]["criaria" if acao == "cria" else "so_preencheria" if acao == "preenche" else "ja_completo"] += 1
            detalhe = ";".join([*sorted(m["empresa"]), *(k for k in muda if k != "empresa"), *([f"{m['linha'][1]}:{m['linha'][0]}"] if m["linha"] else [])])
            acoes.append((et, it["id"], cid, acao, detalhe))
            if acao != "nada":
                plano.append((et, it["id"], cid, m))

        pares = {}
        existentes = {(r[0], r[1]): r[2] for r in conn.execute(
            "select company_id, contact_id, coalesce(notes, '') <> '' from public.company_stakeholder_map")}
        rot = rotulos(url, 1328)
        for it in itens[1328]:
            cont[1328]["total"] += 1
            emp, con = por_bx.get(bitrix_id(it.get(UF_1328["empresa"]))), contatos.get(bitrix_id(it.get(UF_1328["contato"])))
            if falhou(it):
                fora(1328, it["id"], "etapa Mal sucedido no Bitrix")
            elif not bitrix_id(it.get(UF_1328["contato"])):
                fora(1328, it["id"], "sem contato (só pedido de prospecção)")
            elif not emp:
                fora(1328, it["id"], "empresa não está no Singu (ou ambígua)")
            elif not con:
                fora(1328, it["id"], "contato não está no Singu (ou ambíguo)")
            elif (emp, con) in pares:
                fora(1328, it["id"], "mesmo par empresa+contato em item mais novo")
            else:
                cont[1328]["vinculaveis"] += 1
                deps = [rot.get(UF_1328["departamentos"], {}).get(str(x), str(x)) for x in it.get(UF_1328["departamentos"]) or []]
                cargos = [rot.get(UF_1328["cargos"], {}).get(str(x), str(x)) for x in it.get(UF_1328["cargos"]) or []]
                nota = (f"Bitrix SPA 1328 #{it['id']} ({nomes_etapa.get(it.get('stageId'), it.get('stageId'))}). "
                        f"Prospecção: departamentos {', '.join(deps) or '-'}; cargos {', '.join(cargos) or '-'}.")
                acao = "cria" if (emp, con) not in existentes else "nada" if existentes[(emp, con)] else "preenche"
                pares[(emp, con)] = (acao, nota)
                cont[1328]["criaria" if acao == "cria" else "so_preencheria" if acao == "preenche" else "ja_completo"] += 1
                acoes.append((1328, it["id"], emp, acao, "company_stakeholder_map"))

        if a.aplicar:
            for ini in range(0, len(plano), a.lote):
                with conn.transaction():
                    for et, _iid, cid, m in plano[ini:ini + a.lote]:
                        if m["empresa"]:
                            sets = [f"{c} = case when {c} is null or {c}::text = '' then %s else {c} end"
                                    if c not in PAPEL.values() else f"{c} = true" for c in m["empresa"]]
                            vals = [v for c, v in m["empresa"].items() if c not in PAPEL.values()]
                            if m["rastro"]:
                                sets.append(SQL_EMPRESA_RASTRO)
                                vals += [Jsonb(m["rastro"]), Jsonb(m["rastro"])]
                            conn.execute(f"update public.companies set {', '.join(sets)} where id = %s", (*vals, cid))
                        for t in m["fones"]:
                            conn.execute("insert into public.company_phones (company_id, numero, numero_normalizado, fonte, contexto) "
                                         "values (%s, %s, %s, %s, 'importação SPA Bitrix') on conflict do nothing",
                                         (cid, t, fone_normalizado(t), f"bitrix_spa_{et}"))
                        if m["email"]:
                            conn.execute("insert into public.company_emails (company_id, email, email_normalizado, fonte) "
                                         "values (%s, %s, %s, %s) on conflict do nothing", (cid, m["email"], m["email"], f"bitrix_spa_{et}"))
                        if e := m["endereco"]:
                            conn.execute(SQL_ENDERECO, (cid, e.get("cep"), e.get("logradouro"), e.get("numero"), e.get("bairro"),
                                                        e.get("cidade"), e.get("estado"), e.get("cidade_ibge"), f"bitrix_spa_{et}", cid))
                        if m["linha"]:
                            modo, tabela, categoria, spa = m["linha"]
                            ins, upd = SQL_PAPEL_LINHA[tabela]
                            if tabela == "suppliers":
                                args = (cid, categoria, Jsonb(spa)) if modo == "cria" else (categoria, Jsonb(spa), Jsonb(spa), cid)
                            else:
                                args = (cid, Jsonb(spa)) if modo == "cria" else (Jsonb(spa), Jsonb(spa), cid)
                            conn.execute(ins if modo == "cria" else upd, args)
                print(f"spas: lote {ini // a.lote + 1} gravado", file=sys.stderr)
            with conn.transaction():
                for (emp, con), (acao, nota) in pares.items():
                    if acao == "cria":
                        conn.execute("insert into public.company_stakeholder_map (user_id, company_id, contact_id, buying_role, notes) "
                                     "values (%s, %s, %s, 'unknown', %s) on conflict (company_id, contact_id) do nothing", (ADMIN, emp, con, nota))
                    elif acao == "preenche":
                        conn.execute("update public.company_stakeholder_map set notes = %s where company_id = %s and contact_id = %s "
                                     "and coalesce(notes, '') = ''", (nota, emp, con))

    a.saida.mkdir(parents=True, exist_ok=True)
    with (a.saida / "acoes_spas.csv").open("w", newline="", encoding="utf-8") as fcsv:
        w = csv.writer(fcsv)
        w.writerow(["spa", "item_id", "company_id_singu", "acao", "detalhe"])
        w.writerows(acoes)
    md = ["# SPAs de cadastro do Bitrix -> Singu", "", f"- Modo: **{'APLICADO' if a.aplicar else 'SIMULAÇÃO'}**", "",
          "| SPA | total | vinculáveis | criaria | só preencheria | já completo | fora |", "|---|---|---|---|---|---|---|"]
    for et in NOMES:
        c = cont[et]
        md.append(f"| {et} {NOMES[et]} | {c['total']} | {c['vinculaveis']} | {c['criaria']} | {c['so_preencheria']} | "
                  f"{c['ja_completo']} | {c['fora']} |")
    md += ["", "## Motivos de ficar fora", ""]
    md += [f"- {et} {k.removeprefix('fora: ')}: {v}" for et in NOMES for k, v in sorted(cont[et].items()) if k.startswith("fora: ")]
    md += ["", "## O que seria gravado (por campo)", "", "| SPA e destino | n |", "|---|---|"]
    md += [f"| {k} | {v} |" for k, v in sorted(campos_cont.items())]
    (a.saida / "RELATORIO_SPAS.md").write_text("\n".join(md) + "\n", encoding="utf-8")
    print("\n".join(md))
    return 0


if __name__ == "__main__":
    sys.exit(main())
