#!/usr/bin/env python3
"""Cria no Singu as empresas citadas nas conversas do WhaTicket que ainda não existem (fornecedores, transportadoras e
clientes), com o papel certo, e liga os contatos. Depende do candidatos.csv do extrator (--ia-alvo
whaticket-sem-empresa, PR #623): usa as linhas com situacao=fora_do_singu.

Simulação (padrão; Singu só leitura): agrupa por nome normalizado (empresas_novas.py), acha o CNPJ na Receita pelo
BigQuery (receita_conversas.py: CNPJ citado, telefone do contato, nome — só casamento único), confere duplicata no
Singu (CNPJ em empresa viva ou excluída; mesma raiz viva), propõe o papel (IA de papel opcional + CNAE + nome) e
escreve em --saida (chmod 700): RELATORIO.md (só contagens), empresas_a_criar.csv, amostra_revisao.csv (50 sorteadas,
semente fixa, coluna `conferido`), revisao.csv (ambíguos, sem CNPJ, papel incerto) e plano.jsonl (o que --aplicar grava).
--ia-executar: chama a IA de papel (Haiku 5.5, Message Batches, teto --ia-teto-usd, padrão US$ 5); sem ele só estima.
--aplicar: grava o plano.jsonl já conferido (gravar_empresas_novas.py), em lotes com autocommit; não consulta nada.

Variáveis: SINGU_DB_URL; GOOGLE_APPLICATION_CREDENTIALS (simulação); ANTHROPIC_API_KEY (só --ia-executar).
"""
from __future__ import annotations

import argparse
import csv
import json
import os
import random
import sys
from collections import Counter
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
import empresas_novas as E  # noqa: E402
from gravar_empresas_novas import aplicar_plano  # noqa: E402
from papel_conversas import (CATEGORIA_SINGU, ESQUEMA_PAPEL, INSTRUCAO_PAPEL, SAIDA_PAPEL, caso_papel,  # noqa: E402
                             cnpjs_citados, ids_por_contato)

TMP = Path.home() / "projetos/_tmp/claude/extrator-conversas"
SEMENTE = 20261209
COLS_CRIAR = ["acao", "grupo", "nome_citado", "cnpj", "razao_social", "nome_fantasia", "uf", "situacao_rf", "cnae_principal",
              "cnpj_origem", "cnpj_confianca", "papeis", "papel_fonte", "papel_confianca", "categoria", "tipo_atuacao",
              "contatos", "company_id_existente", "prova_papel"]
COLS_AMOSTRA = ["acao", "nome_citado", "cnpj", "razao_social", "nome_fantasia", "cnpj_origem", "cnpj_confianca", "papeis",
                "papel_fonte", "prova", "contact_id", "conferido"]
COLS_REV = ["grupo", "nome_citado", "motivo", "contatos", "n_raizes", "cnpj_candidato", "razao_candidata", "contact_ids"]


def ler_fora(arq: Path) -> list[dict]:
    with arq.open(encoding="utf-8") as f:
        return [r for r in csv.DictReader(f) if r["situacao"] == "fora_do_singu"]


def escrever(arq: Path, cols: list[str], linhas: list[dict]) -> None:
    with arq.open("w", newline="", encoding="utf-8") as f:
        w = csv.DictWriter(f, fieldnames=cols, extrasaction="ignore")
        w.writeheader()
        w.writerows(linhas)
    arq.chmod(0o600)


def receita_do_estab(e: dict, det: dict, sim: dict, regime) -> tuple[dict, str | None]:
    cnae = (e.get("cnae_fiscal_principal") or "").strip()
    secs = [x.strip().zfill(7) for x in (det.get("cnae_fiscal_secundaria") or "").split(",") if x.strip().isdigit()]
    cep = E.re.sub(r"\D", "", det.get("cep") or "")
    r = {"razao_social": e.get("razao_social"), "nome_fantasia": (e.get("nome_fantasia") or "").strip() or None,
         "identificador_matriz_filial": str(e.get("identificador_matriz_filial") or ""),
         "situacao_rf": E.SITUACAO.get(str(e.get("situacao_cadastral") or "").lstrip("0")),
         "data_situacao_cadastral": det.get("data_situacao_cadastral"), "data_inicio_atividade": det.get("data_inicio_atividade"),
         "natureza_juridica": (e.get("natureza_juridica") or "").strip() or None,
         "porte_rf": E.PORTE.get(str(e.get("porte") or "").lstrip("0")), "capital_social": e.get("capital_social"),
         "cnae_principal": cnae.zfill(7) if cnae.isdigit() else None,
         "cnaes_secundarios": sorted(set(secs) - {cnae.zfill(7)}),
         "endereco": {"cep": f"{cep[:5]}-{cep[5:]}" if len(cep) == 8 else None, "tipo_logradouro": det.get("tipo_logradouro"),
                      "logradouro": det.get("logradouro"), "numero": det.get("numero"), "complemento": det.get("complemento"),
                      "bairro": det.get("bairro"), "uf": e.get("sigla_uf"), "ibge": det.get("id_municipio")}}
    return r, regime(sim.get(e["cnpj_basico"]))


def singu_por_cnpj(conn) -> tuple[dict, dict]:
    """CNPJ (dígitos) -> [(id, viva)] e raiz viva -> [ids] (só leitura)."""
    por_cnpj, por_raiz = {}, {}
    for cid, d, viva in conn.execute("select id::text, regexp_replace(cnpj, '\\D', '', 'g'), deleted_at is null from public.companies "
                                     "where cnpj is not null"):
        por_cnpj.setdefault(d, []).append((cid, viva))
        if viva and len(d) == 14:
            por_raiz.setdefault(d[:8], []).append(cid)
    return por_cnpj, por_raiz


def simular(a) -> int:
    import psycopg  # noqa: PLC0415
    from google.cloud import bigquery  # noqa: PLC0415

    from ia_whaticket import ArquivoWhaticket  # noqa: PLC0415
    from receita_conversas import Receita, regime  # noqa: PLC0415

    a.saida.mkdir(parents=True, exist_ok=True)
    a.saida.chmod(0o700)
    linhas = ler_fora(a.candidatos)
    cont = Counter(citacoes=len(linhas))
    with psycopg.connect(os.environ["SINGU_DB_URL"], autocommit=True) as conn:
        conn.execute("set default_transaction_read_only = on; set statement_timeout = '5min'")
        vivos = {r[0] for r in conn.execute("select id::text from public.contacts where id = any(%s::uuid[]) and deleted_at is null "
                                            "and company_id is null", ([ln["contact_id"] for ln in linhas],))}
        cont["contatos_ja_com_empresa_ou_excluidos"] = sum(ln["contact_id"] not in vivos for ln in linhas)
        linhas = [ln for ln in linhas if ln["contact_id"] in vivos]
        ids = ids_por_contato(conn, [ln["contact_id"] for ln in linhas])
        por_cnpj, por_raiz = singu_por_cnpj(conn)
    arquivo = ArquivoWhaticket(a.arquivo_whaticket)
    citados = cnpjs_citados(linhas, ids, arquivo, a.pasta_ia_origem)
    cont["contatos_com_cnpj_citado"] = len(citados)
    grupos, fora = E.agrupar(linhas, citados)
    cont["grupos"] = len(grupos)
    print(f"citações {len(linhas)} · grupos {len(grupos)} · descartadas {dict(fora)}", flush=True)

    rf = Receita(bigquery.Client(project=a.projeto_bq), a.bq_teto_gb, a.saida / "receita")
    data_base = a.data_base or rf.data_base()
    cand, muitos = rf.candidatos(grupos, data_base)
    dec = {ch: E.decidir_cnpj(g, cand.get(ch, []), ch in muitos) for ch, g in grupos.items()}

    plano, revisao = [], []

    def rever(g, motivo, d=None, contatos=None):
        cs = contatos if contatos is not None else g.contatos
        revisao.append({"grupo": g.chave, "nome_citado": g.nome, "motivo": motivo, "contatos": len(cs),
                        "n_raizes": d.n_raizes if d else "", "cnpj_candidato": (d.cnpj or "") if d else "",
                        "razao_candidata": ((d.estab or {}).get("razao_social") or "") if d else "",
                        "contact_ids": " ".join(c.contact_id for c in cs)})

    aceitos = {}
    for ch, d in dec.items():
        g = grupos[ch]
        cont[f"cnpj|{d.status}|{d.origem or '-'}|{d.confianca or '-'}"] += 1
        if d.status != "aceito":
            rever(g, d.motivo, d)
            continue
        vivas = [cid for cid, viva in por_cnpj.get(d.cnpj, []) if viva]
        if por_cnpj.get(d.cnpj) and not vivas:
            rever(g, "empresa excluída no Singu com este CNPJ (não recria)", d)
            continue
        raiz = por_raiz.get(d.cnpj[:8], [])
        if not vivas and len(raiz) > 1:
            rever(g, "mesma raiz de CNPJ em várias empresas do Singu", d)
            continue
        aceitos[ch] = (d, (vivas or raiz or [None])[0])
    ufs = rf.ufs_das_raizes(sorted({d.cnpj[:8] for d, _ in aceitos.values()}), data_base)

    casos = {}
    for ch in aceitos:
        if t := caso_papel(grupos[ch], ids, arquivo):
            casos[("grupo", ch)] = t
    ia = {}
    from ia_conversas import MODELOS, EtapaIA, TetoExcedido, custo_estimado  # noqa: PLC0415
    est_usd = custo_estimado(MODELOS["haiku"], list(casos.values()), INSTRUCAO_PAPEL, SAIDA_PAPEL)
    info_ia = {"casos": len(casos), "estimativa_usd": round(est_usd, 4), "gasto_usd": 0.0}
    print(f"IA de papel: {len(casos)} casos, estimativa US$ {est_usd:.2f} (teto US$ {a.ia_teto_usd:.2f})", flush=True)
    if a.ia_executar and casos:
        import anthropic  # noqa: PLC0415
        etapa = EtapaIA(anthropic.Anthropic(), a.saida / "ia", a.ia_teto_usd, instrucao=INSTRUCAO_PAPEL, esquema=ESQUEMA_PAPEL, saida=SAIDA_PAPEL)
        try:
            ia = {p[1]: r for p, r in etapa.rodar("haiku", casos).items()}
        except TetoExcedido as e:
            info_ia["abortado"] = str(e)
        info_ia["gasto_usd"] = round(etapa.total_gasto(), 4)
        (a.saida / "ia").chmod(0o700)

    escolhidos = {}
    for ch, (d, cid_existente) in aceitos.items():
        g = grupos[ch]
        pp = E.combinar_papel(ia.get(ch), d.estab.get("cnae_fiscal_principal"), ch)
        if pp["motivo_revisao"]:
            rever(g, pp["motivo_revisao"], d)
            cont["papel|revisao"] += 1
            continue
        uf_ok = ufs.get(d.cnpj[:8], set())
        evid = d.origem in ("cnpj_citado", "telefone")
        ligar = [c for c in g.contatos if not c.uf or c.uf in uf_ok or (evid and (d.cnpj in c.cnpjs or c.chave_tel in
                                                                                  {d.estab.get("_f1"), d.estab.get("_f2")}))]
        resto = [c for c in g.contatos if c not in ligar]
        if resto:
            rever(g, "contato de UF onde a empresa não tem estabelecimento", d, resto)
        if not ligar:
            continue
        escolhidos[ch] = (d, cid_existente, pp, ligar)
    det, sim = rf.detalhes(sorted({d.cnpj for d, cid, *_ in escolhidos.values() if not cid}), data_base)

    por_cnpj_plano: dict[str, dict] = {}
    for ch, (d, cid_existente, pp, ligar) in escolhidos.items():
        g = grupos[ch]
        receita, reg = receita_do_estab(d.estab, det.get(d.cnpj, {}), sim, regime)
        it = {"acao": "ligar_existente" if cid_existente else "criar", "grupo": ch, "nome_citado": g.nome, "cnpj": d.cnpj,
              "company_id": cid_existente, "data_base": data_base, "cnpj_origem": d.origem, "cnpj_confianca": d.confianca,
              "papeis": pp["papeis"], "papel_fonte": pp["fonte"], "papel_confianca": pp["confianca"],
              "categoria": CATEGORIA_SINGU.get(pp["categoria"] or ""), "tipo_atuacao": (pp["tipo_atuacao"] or None) if pp["tipo_atuacao"] != "outro" else None,
              "prova_papel": E.re.sub(r"\s+", " ", pp["prova"])[:80], "receita": receita, "regime": reg,
              "contatos": [{"contact_id": c.contact_id, "chave": c.chave_tel, "prova": c.prova[:80]} for c in ligar]}
        if ja := por_cnpj_plano.get(d.cnpj):  # outro nome citado da mesma empresa: um item só, papéis e contatos somados
            cont["grupos_juntados_no_mesmo_cnpj"] += 1
            ja["contatos"] += [c for c in it["contatos"] if c["contact_id"] not in {x["contact_id"] for x in ja["contatos"]}]
            ja["papeis"] = sorted(set(ja["papeis"]) | set(it["papeis"]))
            ja["papel_fonte"] = ";".join(dict.fromkeys(ja["papel_fonte"].split(";") + it["papel_fonte"].split(";")))
            ja["papel_confianca"] = E.ALTA if E.ALTA in (ja["papel_confianca"], it["papel_confianca"]) else ja["papel_confianca"]
            if ja["cnpj_confianca"] != E.ALTA and it["cnpj_confianca"] == E.ALTA:
                ja["cnpj_origem"], ja["cnpj_confianca"] = it["cnpj_origem"], it["cnpj_confianca"]
            ja["categoria"], ja["tipo_atuacao"] = ja["categoria"] or it["categoria"], ja["tipo_atuacao"] or it["tipo_atuacao"]
            continue
        por_cnpj_plano[d.cnpj] = it
        plano.append(it)
    for it in plano:
        cont[f"acao|{it['acao']}"] += 1
        cont[f"contatos|{it['acao']}"] += len(it["contatos"])
        for p in it["papeis"]:
            cont[f"papel|{it['acao']}|{p}|{it['papel_confianca']}"] += 1
        cont[f"situacao|{it['acao']}|{it['receita']['situacao_rf']}"] += 1

    saida_csv = [{**it, **{k: it["receita"].get(k) for k in ("razao_social", "nome_fantasia", "situacao_rf", "cnae_principal")},
                  "uf": it["receita"]["endereco"]["uf"], "papeis": "+".join(it["papeis"]), "contatos": len(it["contatos"]),
                  "company_id_existente": it["company_id"] or ""} for it in plano]
    escrever(a.saida / "empresas_a_criar.csv", COLS_CRIAR, saida_csv)
    rnd = random.Random(SEMENTE)
    amostra = [{**s, "prova": s["prova_papel"] or next(c["prova"] for c in it["contatos"]), "contact_id": it["contatos"][0]["contact_id"],
                "conferido": ""} for s, it in rnd.sample(list(zip(saida_csv, plano)), min(a.amostra, len(plano)))]
    escrever(a.saida / "amostra_revisao.csv", COLS_AMOSTRA, amostra)
    escrever(a.saida / "revisao.csv", COLS_REV, revisao)
    with (a.saida / "plano.jsonl").open("w", encoding="utf-8") as f:
        for it in plano:
            f.write(json.dumps(it, ensure_ascii=False, default=str) + "\n")
    (a.saida / "plano.jsonl").chmod(0o600)
    relatorio(a.saida / "RELATORIO.md", cont, fora, revisao, rf, data_base, info_ia)
    print((a.saida / "RELATORIO.md").read_text(encoding="utf-8"))
    return 0


def relatorio(arq: Path, cont: Counter, fora: Counter, revisao: list[dict], rf, data_base: str, ia: dict) -> None:
    c = cont.get
    md = ["# Criar empresas citadas nas conversas — SIMULAÇÃO (só contagens)", "",
          f"- Citações `fora_do_singu` no candidatos.csv: {c('citacoes', 0)}; contato já com empresa ou excluído hoje: "
          f"{c('contatos_ja_com_empresa_ou_excluidos', 0)}",
          f"- Descartadas antes da Receita: {sum(fora.values())} ({', '.join(f'{k}: {v}' for k, v in fora.most_common())})",
          f"- Grupos (empresa = nome normalizado): {c('grupos', 0)}; contatos com CNPJ citado válido: {c('contatos_com_cnpj_citado', 0)}; "
          f"grupos juntados por apontarem o mesmo CNPJ: {c('grupos_juntados_no_mesmo_cnpj', 0)}",
          f"- Receita: partição {data_base}; BigQuery {rf.gb:.2f} GB faturados nesta rodada, {rf.gb_acumulado():.2f} GB no total da pasta; {len(rf.consultas)} consultas "
          f"({'; '.join(f'{n} {g} GB' for n, g, _ in rf.consultas)})",
          f"- IA de papel (Haiku 5.5, Batch): {ia['casos']} casos, estimativa US$ {ia['estimativa_usd']}, gasto real US$ {ia['gasto_usd']}"
          + (f" — **abortada: {ia['abortado']}**" if ia.get("abortado") else ""), "",
          "## CNPJ por grupo", "", "| status | origem | confiança | grupos |", "|---|---|---|---:|"]
    md += [f"| {k.split('|')[1]} | {k.split('|')[2]} | {k.split('|')[3]} | {v} |" for k, v in sorted(cont.items()) if k.startswith("cnpj|")]
    md += ["", "## O que o --aplicar faria", "", "| ação | empresas | contatos a ligar |", "|---|---:|---:|"]
    md += [f"| {x} | {c(f'acao|{x}', 0)} | {c(f'contatos|{x}', 0)} |" for x in ("criar", "ligar_existente")]
    md += ["", "| ação | papel | confiança | empresas |", "|---|---|---|---:|"]
    md += [f"| {k.split('|')[1]} | {k.split('|')[2]} | {k.split('|')[3]} | {v} |" for k, v in sorted(cont.items()) if k.count("|") == 3 and k.startswith("papel|")]
    md += ["", "| ação | situação na Receita | empresas |", "|---|---|---:|"]
    md += [f"| {k.split('|')[1]} | {k.split('|')[2]} | {v} |" for k, v in sorted(cont.items()) if k.startswith("situacao|")]
    md += ["", "## Revisão (revisao.csv)", "", "| motivo | linhas | contatos |", "|---|---:|---:|"]
    mot = Counter()
    con = Counter()
    for r in revisao:
        m = r["motivo"]
        if " casa com " in m:
            m = m.split(" casa com ")[0] + " casa com várias empresas (ambíguo)"
        elif "desempate" in m:
            m += " — confiança baixa"
        mot[m] += 1
        con[m] += r["contatos"]
    md += [f"| {m} | {n} | {con[m]} |" for m, n in mot.most_common()]
    md += ["", "Cliente novo entra sem dono (sem linha em customers: fora do rodízio, o gestor distribui). Situação "
           "baixada/inapta/nula/suspensa fica em situacao_rf + data. Contato só é ligado se company_id ainda estiver vazio."]
    arq.write_text("\n".join(md) + "\n", encoding="utf-8")
    arq.chmod(0o600)


def main() -> int:
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("--candidatos", type=Path, default=TMP / "ia-todos/candidatos.csv")
    ap.add_argument("--saida", type=Path, default=TMP / "criar-empresas")
    ap.add_argument("--arquivo-whaticket", type=Path, default=Path.home() / "projetos/_arquivos/whaticket")
    ap.add_argument("--pasta-ia-origem", type=Path, default=TMP / "ia-todos/ia", help="cache da IA que gerou o candidatos.csv")
    ap.add_argument("--projeto-bq", default="cnpj-matching")
    ap.add_argument("--bq-teto-gb", type=float, default=50.0)
    ap.add_argument("--data-base", help="partição da Receita (padrão: a carga real mais recente)")
    ap.add_argument("--ia-executar", action="store_true", help="chama a IA de papel (sem isto só estima)")
    ap.add_argument("--ia-teto-usd", type=float, default=5.0)
    ap.add_argument("--amostra", type=int, default=50)
    ap.add_argument("--aplicar", action="store_true", help="grava --plano no Singu (não roda a simulação)")
    ap.add_argument("--plano", type=Path, help="plano.jsonl para --aplicar (padrão: --saida/plano.jsonl)")
    ap.add_argument("--lote", type=int, default=100)
    a = ap.parse_args()
    if not os.environ.get("SINGU_DB_URL"):
        print("defina SINGU_DB_URL", file=sys.stderr)
        return 2
    if not a.aplicar:
        return simular(a)
    import psycopg  # noqa: PLC0415

    arq = a.plano or a.saida / "plano.jsonl"
    plano = [json.loads(x) for x in arq.read_text(encoding="utf-8").splitlines() if x.strip()]
    # autocommit: cada lote (`with conn.transaction()`) é uma transação própria; falha no meio não desfaz o que já foi
    with psycopg.connect(os.environ["SINGU_DB_URL"], autocommit=a.aplicar) as conn:
        conn.execute("set statement_timeout = '15min'")
        res = aplicar_plano(conn, plano, a.lote, log=lambda m: print(m, file=sys.stderr, flush=True))
    print(json.dumps(res, ensure_ascii=False))
    (a.saida / "aplicacao.json").write_text(json.dumps(res, ensure_ascii=False) + "\n", encoding="utf-8")
    return 0


if __name__ == "__main__":
    sys.exit(main())
