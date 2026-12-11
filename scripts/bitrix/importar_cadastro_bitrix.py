#!/usr/bin/env python3
"""Leva do Bitrix24 para o Singu o cadastro que falta: empresas, contatos e requisitos (dados fiscais).

Blocos (nesta ordem):
1. Empresas que faltam (id do Bitrix fora de companies.bitrix_company_id). Antes de criar, procura a
   empresa no Singu pelo CNPJ (requisito do Bitrix, ENTITY_TYPE_ID=4; na falta, campos CNPJ do card):
   achou uma só, sem id do Bitrix → só vincula. Empresa nova entra SEM carteira por padrão (--carteira).
2. Requisitos → companies: CNPJ, IE, IM e razão social só onde está vazio; divergência só no relatório.
3. Contatos que faltam. Antes de criar, procura duplicata por e-mail (não genérico), CPF e celular:
   achou um só, sem id do Bitrix → só preenche bitrix_contact_id. Telefone fixo sozinho não basta
   ("ambíguo"). Contato apagado de propósito em 21/03/2026 (--apagados) não volta: se o sobrevivente
   da duplicata existe e está sem id do Bitrix, o id e os e-mails/telefones vão para ele.
4. Datas do Bitrix: bitrix_created_at/bitrix_updated_at onde estão vazios.

Faltantes são classificados em grupos (cadastro_bitrix_regras.GRUPOS_*); só "ok" é criado por padrão.
Pessoa interna (colaborador/candidato) nunca entra. Sem --aplicar é só simulação; com --aplicar grava em
lotes (uma transação por lote), idempotente e só em campo vazio. Empresas exigem a migration
20261208150200 (companies.importacao_bitrix e bitrix_requisite_id). Relatório e CSV sem dado pessoal.
Variáveis: SINGU_DB_URL e BITRIX_WEBHOOK_URL ou BITRIX_MCP_URL.
"""
from __future__ import annotations

import argparse
import csv
import datetime as dt
import os
import sys
from collections import defaultdict
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))  # módulos irmãos também com python -I
import cadastro_bitrix_plano as P  # noqa: E402
import cadastro_bitrix_regras as R  # noqa: E402


def aplicar(conn, plano: P.Plano, lote: int) -> dict:
    import cadastro_bitrix_gravacao as G  # noqa: PLC0415 — psycopg só quando grava

    agora = dt.datetime.now(dt.timezone.utc).isoformat(timespec="seconds")
    feito = defaultdict(int)

    def em_lotes(itens, fn, nome):
        for ini in range(0, len(itens), lote):
            with conn.transaction():
                for it in itens[ini:ini + lote]:
                    feito[nome] += bool(fn(it))
            print(f"{nome}: {feito[nome]}/{len(itens)}", file=sys.stderr)

    em_lotes(plano.emp_vincular, lambda it: G.vincular_empresa(
        conn, it[0], it[1], {"em": agora, "por": "cnpj"}), "empresas vinculadas")
    em_lotes(plano.emp_criar, lambda e: G.criar_empresa(
        conn, e, {"em": agora, "carteira": e["vendedor"][0] if e["vendedor"] else None}, e["vendedor"]),
        "empresas criadas")
    em_lotes(plano.emp_preencher, lambda it: G.preencher_empresa(
        conn, it[0], it[2], {"em": agora, "campos": sorted(it[2])}), "empresas preenchidas")
    em_lotes(plano.con_vincular, lambda it: G.vincular_contato(
        conn, it[0], it[1], {"acao": f"vinculo ({it[2]})", "em": agora,
                             "emails": len(it[1]["emails"]), "telefones": len(it[1]["fones"])}),
        "contatos vinculados")
    em_lotes(plano.con_criar, lambda c: G.criar_contato(
        conn, c, P.USER_ID_IMPORTACAO, {"acao": "criado", "em": agora,
                                         "bitrix_assigned_by_id": c["bitrix_assigned_by_id"]}), "contatos criados")
    em_lotes(plano.con_datas, lambda it: G.data_contato(conn, it[0], it[1]), "contatos com data do Bitrix")
    return feito


def tabela(cont, prefixo: str, grupos: dict, padrao: set) -> list[str]:
    acoes = sorted({a for g in grupos for a in cont.get(f"{prefixo}{g}", {})})
    md = ["| grupo | padrão do --aplicar | " + " | ".join(acoes) + " |", "|---|---|" + "---|" * len(acoes)]
    for g, desc in grupos.items():
        c = cont.get(f"{prefixo}{g}", {})
        if sum(c.values()):
            md.append(f"| {g} ({desc}) | {'cria' if g in padrao else 'não cria'} | "
                      + " | ".join(str(c.get(a, 0)) for a in acoes) + " |")
    return md


def relatorio(plano: P.Plano, a, n: dict, feito: dict | None) -> str:
    c = plano.cont
    md = ["# Importação do cadastro do Bitrix (empresas, contatos, requisitos)", "",
          f"- Modo: **{'APLICADO' if feito is not None else 'SIMULAÇÃO'}** — {dt.datetime.now():%d/%m/%Y %H:%M}",
          f"- Bitrix: {n['emp']} empresas, {n['con']} contatos, {n['req']} requisitos "
          f"({n['req_emp']} de empresa, {n['req_con']} de contato)",
          f"- Singu: {n['s_emp']} empresas com id do Bitrix; {n['s_con']} contatos com id do Bitrix",
          f"- Contatos apagados de propósito (backups): {n['apagados']} ids do Bitrix, "
          f"{n['sobreviventes']} com sobrevivente conhecido",
          f"- Carteira das empresas novas: **{a.carteira}**", "",
          "## 1. Empresas que faltam no Singu", ""]
    md += tabela(c, "empresa:", {"existente": "já no Singu", **R.GRUPOS_EMPRESA}, set(a.grupos_empresa))
    md += ["", "Criadas no Bitrix antes/depois da migração inicial "
           f"({a.data_migracao}): " + ", ".join(f"{k}: {v}" for k, v in sorted(c["empresa:criada_no_bitrix"].items())),
           "", "Origem do CNPJ das faltantes: " + ", ".join(f"{k}: {v}" for k, v in c["empresa:origem_cnpj"].items()),
           "", "Carteira das empresas que seriam criadas (responsável no Bitrix): "
           + ", ".join(f"{k}: {v}" for k, v in sorted(_conta(plano.emp_criar, "carteira_bitrix").items())),
           "", "Tipo das empresas que seriam criadas: "
           + f"cliente {sum(e['is_customer'] for e in plano.emp_criar)}, "
           f"fornecedor {sum(e['is_supplier'] for e in plano.emp_criar)}, "
           f"transportadora {sum(e['is_carrier'] for e in plano.emp_criar)}",
           "", "## 2. Dados fiscais → empresas já no Singu (só campo vazio; divergência não grava)", "",
           "Fonte: requisito do Bitrix; na falta, campos do card (C)/(F). Os requisitos de empresa do Bitrix "
           "são quase todos só endereço: " + f"{n['req_rq_cnpj']} de {n['req_emp']} têm RQ_CNPJ.", "",
           "| campo | preenche | igual | divergente | sem valor no Bitrix |", "|---|---|---|---|---|"]
    for campo in P.CAMPOS_FISCAIS:
        r = {k.split("|")[1]: v for k, v in c["fiscal:campos"].items() if k.startswith(campo + "|")}
        md.append(f"| {campo} | {r.get('preenche', 0)} | {r.get('igual', 0)} | {r.get('divergente', 0)} | "
                  f"{r.get('sem_valor_no_bitrix', 0)} |")
    md += ["", "- Empresas com vários requisitos de CNPJ diferente: "
           f"{c['empresa:fiscal'].get('vários requisitos com CNPJ diferente', 0)}",
           "- Origem do que seria preenchido: " + ", ".join(f"{k}: {v}" for k, v in sorted(c["fiscal:origem"].items())),
           "", "## 3. Contatos que faltam no Singu", ""]
    md += tabela(c, "contato:", R.GRUPOS_CONTATO, set(a.grupos_contato))
    md += ["", "Criados no Bitrix antes/depois da migração inicial: "
           + ", ".join(f"{k}: {v}" for k, v in sorted(c["contato:criado_no_bitrix"].items())),
           "", "Empresa dos contatos que seriam criados: "
           + ", ".join(f"{k}: {v}" for k, v in c["contato:empresa_do_novo"].items()),
           "", "## 4. Datas do Bitrix (só onde vazio)", ""]
    md += [f"- {k}: {v}" for k, v in sorted(c["datas"].items())] or ["- nada a preencher"]
    if feito is not None:
        md += ["", "## Gravado", ""] + [f"- {k}: {v}" for k, v in feito.items()]
    md += ["", "## Decisões do dono pendentes", "",
           "1. Empresa nova entra em qual carteira? Padrão: nenhuma (fica sem responsável, fora do rodízio, "
           "para o gestor distribuir). Alternativa: `--carteira responsavel-bitrix` (vendedor responsável no "
           "Bitrix, só se for vendedor no Singu; não cria estado de rodízio).",
           "2. Criar também os grupos fora do padrão? (`--grupos-empresa` / `--grupos-contato`).",
           "3. Empresa nova sem CNPJ: o rodízio e a IC dependem do CNPJ; criar mesmo assim?",
           "", "CSV `acoes.csv`: uma linha por ação (entidade, id Singu, id Bitrix, campo, ação), sem valores."]
    return "\n".join(md) + "\n"


def _conta(itens, chave):
    out = defaultdict(int)
    for i in itens:
        out[i[chave]] += 1
    return out


def main() -> int:
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("--saida", required=True, type=Path, help="pasta do RELATORIO.md e do acoes.csv")
    ap.add_argument("--aplicar", action="store_true", help="grava (sem isto é só simulação)")
    ap.add_argument("--lote", type=int, default=200)
    ap.add_argument("--cache", type=Path, help="pasta para guardar/reusar a leitura do Bitrix (JSONL)")
    ap.add_argument("--apagados", type=Path, nargs="*", default=[],
                    help="backups dos contatos apagados de propósito (contacts_deleted_backup.json, "
                         "_backup_contacts_duplicados_rows.sql)")
    ap.add_argument("--carteira", choices=("nenhuma", "responsavel-bitrix"), default="nenhuma")
    ap.add_argument("--grupos-contato", type=lambda v: v.split(","), default=["ok"],
                    help="grupos de contato a criar (padrão: ok). Opções: " + ",".join(R.GRUPOS_CONTATO))
    ap.add_argument("--grupos-empresa", type=lambda v: v.split(","), default=["ok"],
                    help="grupos de empresa a criar (padrão: ok). Opções: " + ",".join(R.GRUPOS_EMPRESA))
    ap.add_argument("--data-migracao", default=P.DATA_MIGRACAO)
    a = ap.parse_args()
    if "pessoa_interna" in a.grupos_contato:
        ap.error("pessoa interna nunca entra (dado do DP)")
    url = os.environ.get("BITRIX_WEBHOOK_URL") or os.environ.get("BITRIX_MCP_URL")
    dsn = os.environ.get("SINGU_DB_URL")
    if not url or not dsn:
        print("defina SINGU_DB_URL e BITRIX_WEBHOOK_URL (ou BITRIX_MCP_URL)", file=sys.stderr)
        return 2
    import psycopg  # noqa: PLC0415

    cons = P.ler(url, "crm.contact.list", P.SEL_CONTATO, a.cache)
    reqs = P.ler(url, "crm.requisite.list", P.SEL_REQ, a.cache)
    emps = P.ler(url, "crm.company.list", P.SEL_EMPRESA, a.cache)
    req_emp, req_con = defaultdict(list), defaultdict(list)
    for q in reqs:
        alvo = {"4": req_emp, "3": req_con}.get(str(q.get("ENTITY_TYPE_ID")))
        if alvo is not None:
            alvo[int(q["ENTITY_ID"])].append(q)
    apagados, sobrevivente = P.ler_apagados(a.apagados)
    # autocommit no --aplicar: cada `with conn.transaction()` de lote vira uma transação própria e
    # é salvo ao terminar (sem isso o psycopg aninha tudo numa transação só, segura as linhas por
    # dezenas de minutos e perde tudo se cair). A gravação é idempotente: rodar de novo retoma.
    with psycopg.connect(dsn, autocommit=a.aplicar) as conn:
        conn.read_only = not a.aplicar  # simulação: sessão só leitura no próprio Postgres
        # a leitura do audit_log (1,8 GB) passa do statement_timeout padrão do papel; vale só nesta sessão
        conn.execute("set statement_timeout = '15min'")
        s = P.carregar_singu(conn)
        if a.aplicar and not {"importacao_bitrix", "bitrix_requisite_id"} <= s["cols"]:
            print("--aplicar exige a migration 20261208150200 (companies.importacao_bitrix e bitrix_requisite_id)",
                  file=sys.stderr)
            return 3
        plano = P.Plano()
        mapa = P.planejar_empresas(plano, emps, req_emp, s, a)
        P.planejar_contatos(plano, cons, req_con, s, mapa, apagados, sobrevivente, a)
        feito = aplicar(conn, plano, a.lote) if a.aplicar else None
    n = {"emp": len(emps), "con": len(cons), "req": len(reqs), "req_emp": sum(map(len, req_emp.values())),
         "req_con": sum(map(len, req_con.values())), "s_emp": sum(r[1] is not None for r in s["emp"]),
         "s_con": sum(r[1] is not None for r in s["con"]), "apagados": len(apagados),
         "sobreviventes": len(sobrevivente),
         "req_rq_cnpj": sum(bool(R.digitos(q.get("RQ_CNPJ"))) for v in req_emp.values() for q in v)}
    a.saida.mkdir(parents=True, exist_ok=True)
    with (a.saida / "acoes.csv").open("w", newline="", encoding="utf-8") as f:
        w = csv.writer(f)
        w.writerow(["entidade", "id_singu", "id_bitrix", "campo", "acao"])
        w.writerows(plano.acoes)
    md = relatorio(plano, a, n, feito)
    (a.saida / "RELATORIO.md").write_text(md, encoding="utf-8")
    print(md)
    return 0


if __name__ == "__main__":
    sys.exit(main())
