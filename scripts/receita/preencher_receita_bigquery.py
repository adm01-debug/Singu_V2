#!/usr/bin/env python3
"""Preenche no Singu os dados da Receita que estão VAZIOS, a partir da base pública
`basedosdados.br_me_cnpj` no BigQuery.

Regras (decididas pelo dono em 06/12/2026, ver docs/contexto/regras/manual/regras.md):
- Só PREENCHE campo vazio. Nunca sobrescreve valor que já existe. Divergências só entram no relatório.
- Nunca mexe em razão social, nome fantasia ou nome no CRM.
- PA de cooperativa (tipo_cooperativa = 'PAC'): o CNPJ é filial da singular. Recebe a data de abertura,
  a situação e o CNAE do próprio estabelecimento, além de natureza e porte. O capital social é da
  singular e não é copiado para o PA.
- Nada é apagado. Cada empresa alterada ganha em `extra_data_rf.rf_bigquery` a data da base, o momento
  do preenchimento e os campos preenchidos (rastreabilidade e reversão).

Uso:
  # simulação (padrão): não grava nada, só gera o relatório
  SINGU_DB_URL=... GOOGLE_APPLICATION_CREDENTIALS=... python3 preencher_receita_bigquery.py --saida DIR
  # gravação
  ... python3 preencher_receita_bigquery.py --saida DIR --aplicar

Dependências: google-cloud-bigquery, psycopg[binary]. Credenciais só por variável de ambiente.
"""
from __future__ import annotations

import argparse
import csv
import datetime as dt
import json
import os
import sys
from collections import Counter
from pathlib import Path

import psycopg
from google.cloud import bigquery

SITUACAO = {"1": "Nula", "2": "Ativa", "3": "Suspensa", "4": "Inapta", "8": "Baixada"}
PORTE = {"1": "Microempresa", "3": "Empresa de Pequeno Porte", "5": "Demais"}  # 0 = não informado
LIMITE_BYTES = 200_000_000_000  # trava de custo por consulta (200 GB ≈ US$ 1,25)

SQL_ALVO = """
select c.id::text, regexp_replace(c.cnpj, '\\D', '', 'g') as cnpj, c.tipo_cooperativa,
       c.capital_social, c.data_fundacao, c.natureza_juridica, c.natureza_juridica_desc,
       c.porte_rf, c.situacao_rf, c.situacao_rf_data,
       exists (select 1 from public.company_cnaes cc where cc.company_id = c.id and cc.is_principal) as tem_cnae,
       exists (select 1 from public.company_cnaes cc where cc.company_id = c.id and not cc.is_principal) as tem_cnae_sec
from public.companies c
where c.deleted_at is null and c.is_customer
  and length(regexp_replace(coalesce(c.cnpj, ''), '\\D', '', 'g')) = 14
  and (c.capital_social is null or c.data_fundacao is null or c.natureza_juridica is null
       or c.porte_rf is null or c.situacao_rf is null
       or not exists (select 1 from public.company_cnaes cc where cc.company_id = c.id and cc.is_principal)
       or not exists (select 1 from public.company_cnaes cc where cc.company_id = c.id and not cc.is_principal))
order by c.id
"""

SQL_BQ = """
with e as (
  select cnpj, cnpj_basico, identificador_matriz_filial, situacao_cadastral, data_situacao_cadastral,
         data_inicio_atividade, cnae_fiscal_principal, cnae_fiscal_secundaria
  from `basedosdados.br_me_cnpj.estabelecimentos`
  where data = @data_base and cnpj in unnest(@cnpjs)
), m as (
  select cnpj_basico, natureza_juridica, capital_social, porte
  from `basedosdados.br_me_cnpj.empresas`
  where data = @data_base and cnpj_basico in unnest(@basicos)
)
select e.*, m.natureza_juridica, m.capital_social, m.porte from e left join m using (cnpj_basico)
"""


def data_base_mais_recente(bq: bigquery.Client) -> str:
    """Última data com carga COMPLETA. A base pública cria partições com 1 linha (ou cuja contagem real é
    zero) antes de carregar; por isso conta as linhas de verdade em vez de confiar nos metadados."""
    q = """select data from `basedosdados.br_me_cnpj.estabelecimentos`
           where data >= date_sub(current_date(), interval 24 month)
           group by data having count(*) > 1000000 order by data desc limit 1"""
    job = bq.query(q, job_config=bigquery.QueryJobConfig(maximum_bytes_billed=LIMITE_BYTES))
    return str(next(iter(job.result()))[0])


def consultar_receita(bq: bigquery.Client, data_base: str, cnpjs: list[str]) -> dict[str, dict]:
    cfg = bigquery.QueryJobConfig(
        maximum_bytes_billed=LIMITE_BYTES,
        query_parameters=[
            bigquery.ScalarQueryParameter("data_base", "DATE", data_base),
            bigquery.ArrayQueryParameter("cnpjs", "STRING", cnpjs),
            bigquery.ArrayQueryParameter("basicos", "STRING", sorted({c[:8] for c in cnpjs})),
        ],
    )
    job = bq.query(SQL_BQ, job_config=cfg)
    linhas = {r["cnpj"]: dict(r) for r in job.result()}
    print(f"  BigQuery: {len(linhas)}/{len(cnpjs)} encontrados, {(job.total_bytes_billed or 0) / 1e9:.2f} GB", file=sys.stderr)
    return linhas


def montar_preenchimento(alvo: dict, rf: dict, naturezas: dict[str, str]) -> dict:
    """Só devolve campos VAZIOS no Singu que a Receita tem."""
    novo: dict = {}
    e_pa = (alvo["tipo_cooperativa"] or "").upper() == "PAC"
    cap = rf.get("capital_social")
    if alvo["capital_social"] is None and cap is not None and float(cap) > 0 and not e_pa:
        novo["capital_social"] = round(float(cap), 2)
    if alvo["data_fundacao"] is None and rf.get("data_inicio_atividade"):
        novo["data_fundacao"] = rf["data_inicio_atividade"]
    nat = (rf.get("natureza_juridica") or "").strip()
    if alvo["natureza_juridica"] is None and nat:
        novo["natureza_juridica"] = nat
        if alvo["natureza_juridica_desc"] is None and nat in naturezas:
            novo["natureza_juridica_desc"] = naturezas[nat]
    porte = PORTE.get(str(rf.get("porte") or "").lstrip("0"))
    if alvo["porte_rf"] is None and porte:
        novo["porte_rf"] = porte
    sit = SITUACAO.get(str(rf.get("situacao_cadastral") or "").lstrip("0"))
    if alvo["situacao_rf"] is None and sit:
        novo["situacao_rf"] = sit
        if alvo["situacao_rf_data"] is None and rf.get("data_situacao_cadastral"):
            novo["situacao_rf_data"] = rf["data_situacao_cadastral"]
    cnae = (rf.get("cnae_fiscal_principal") or "").strip()
    if not alvo["tem_cnae"] and cnae.isdigit():
        novo["_cnae_principal"] = cnae.zfill(7)
    sec = [x.strip().zfill(7) for x in (rf.get("cnae_fiscal_secundaria") or "").split(",") if x.strip().isdigit()]
    sec = sorted(set(sec) - {cnae.zfill(7)}) if sec else []
    if not alvo["tem_cnae_sec"] and sec:
        novo["_cnaes_secundarios"] = sec
    return novo


def divergencias(alvo: dict, rf: dict) -> list[tuple[str, str, str]]:
    """Valores que existem nos dois lados e são diferentes (só relatório, nunca aplicado)."""
    out = []
    sit = SITUACAO.get(str(rf.get("situacao_cadastral") or "").lstrip("0"))
    if alvo["situacao_rf"] and sit and alvo["situacao_rf"].lower() != sit.lower():
        out.append(("situacao_rf", alvo["situacao_rf"], sit))
    if alvo["data_fundacao"] and rf.get("data_inicio_atividade") and str(alvo["data_fundacao"]) != str(rf["data_inicio_atividade"]):
        out.append(("data_fundacao", str(alvo["data_fundacao"]), str(rf["data_inicio_atividade"])))
    return out


def gravar(conn: psycopg.Connection, alvo: dict, novo: dict, data_base: str, agora: str) -> None:
    cnae = novo.pop("_cnae_principal", None)
    secs = novo.pop("_cnaes_secundarios", None)
    campos = sorted(novo)
    if campos:
        sets = ", ".join(f"{c} = coalesce({c}, %({c})s)" for c in campos)
        rastro = json.dumps({"rf_bigquery": {"data_base": data_base, "preenchido_em": agora,
                                             "campos": campos + (["cnae_principal"] if cnae else []) + (["cnaes_secundarios"] if secs else [])}})
        # `coalesce` + filtro `is null` garantem que nada já preenchido é sobrescrito, mesmo em corrida.
        conn.execute(
            f"update public.companies set {sets}, "
            f"extra_data_rf = coalesce(extra_data_rf, '{{}}'::jsonb) || %(rastro)s::jsonb "
            f"where id = %(id)s::uuid",
            {**novo, "rastro": rastro, "id": alvo["id"]},
        )
    if cnae:
        par = {"id": alvo["id"], "cnae": cnae, "origem": f"receita_bigquery_{data_base}"}
        # a empresa não tem principal: se o código já está cadastrado como secundário, ele vira o principal
        conn.execute(
            "update public.company_cnaes set is_principal = true, updated_at = now() "
            "where company_id = %(id)s::uuid and cnae_codigo = %(cnae)s "
            "and not exists (select 1 from public.company_cnaes where company_id = %(id)s::uuid and is_principal)", par)
        conn.execute(
            "insert into public.company_cnaes (company_id, cnae_codigo, is_principal, origem) "
            "select %(id)s::uuid, %(cnae)s, true, %(origem)s "
            "where not exists (select 1 from public.company_cnaes where company_id = %(id)s::uuid and is_principal) "
            "on conflict (company_id, cnae_codigo) do nothing", par)
        novo["_cnae_principal"] = cnae
    if secs:
        conn.execute(
            "insert into public.company_cnaes (company_id, cnae_codigo, is_principal, origem) "
            "select %(id)s::uuid, x, false, %(origem)s from unnest(%(secs)s::text[]) x "
            "where not exists (select 1 from public.company_cnaes where company_id = %(id)s::uuid and not is_principal) "
            "on conflict (company_id, cnae_codigo) do nothing",
            {"id": alvo["id"], "secs": secs, "origem": f"receita_bigquery_{data_base}"},
        )
        novo["_cnaes_secundarios"] = secs


def main() -> int:
    ap = argparse.ArgumentParser(description=__doc__.split("\n")[0])
    ap.add_argument("--aplicar", action="store_true", help="grava no banco (sem isto é só simulação)")
    ap.add_argument("--lote", type=int, default=2000)
    ap.add_argument("--data-base", help="partição da Receita (padrão: a última completa)")
    ap.add_argument("--saida", required=True, help="pasta do relatório")
    a = ap.parse_args()

    saida = Path(a.saida)
    saida.mkdir(parents=True, exist_ok=True)
    bq = bigquery.Client()
    data_base = a.data_base or data_base_mais_recente(bq)
    agora = dt.datetime.now(dt.timezone.utc).isoformat(timespec="seconds")
    print(f"Base da Receita: {data_base} | modo: {'APLICAR' if a.aplicar else 'SIMULAÇÃO'}", file=sys.stderr)

    with psycopg.connect(os.environ["SINGU_DB_URL"], autocommit=False) as conn:
        conn.execute("set statement_timeout = '120s'; set lock_timeout = '10s'")
        cur = conn.execute(SQL_ALVO)
        cols = [d.name for d in cur.description]
        alvos = [dict(zip(cols, r)) for r in cur.fetchall()]
        # descrição mais usada para cada código (a de maior frequência é a da Receita; variantes
        # como "Cooperativa Singular" são rótulos locais e não devem ser copiadas para outras empresas)
        naturezas = dict(conn.execute(
            "select distinct on (natureza_juridica) natureza_juridica, trim(natureza_juridica_desc) "
            "from public.companies where natureza_juridica is not null and nullif(trim(natureza_juridica_desc), '') is not null "
            "group by 1, 2 order by natureza_juridica, count(*) desc").fetchall())
        conn.rollback()
        print(f"Clientes com algum dado da Receita vazio: {len(alvos)}", file=sys.stderr)

        cont, diverg = Counter(), Counter()
        nao_achados = 0
        with open(saida / "alteracoes.csv", "w", newline="", encoding="utf-8") as fa, \
             open(saida / "divergencias.csv", "w", newline="", encoding="utf-8") as fd, \
             open(saida / "erros.csv", "w", newline="", encoding="utf-8") as fe:
            wa, wd, we = csv.writer(fa), csv.writer(fd), csv.writer(fe)
            we.writerow(["company_id", "erro", "mensagem"])
            wa.writerow(["company_id", "campo", "antes", "depois"])
            wd.writerow(["company_id", "campo", "singu", "receita_" + data_base])
            for i in range(0, len(alvos), a.lote):
                lote = alvos[i:i + a.lote]
                rf = consultar_receita(bq, data_base, [x["cnpj"] for x in lote])
                for alvo in lote:
                    r = rf.get(alvo["cnpj"])
                    if not r:
                        nao_achados += 1
                        continue
                    for campo, s, b in divergencias(alvo, r):
                        diverg[campo] += 1
                        wd.writerow([alvo["id"], campo, s, b])
                    novo = montar_preenchimento(alvo, r, naturezas)
                    if not novo:
                        continue
                    if a.aplicar:
                        try:
                            with conn.transaction():  # savepoint: erro numa empresa não derruba o lote
                                gravar(conn, alvo, dict(novo), data_base, agora)
                        except psycopg.Error as err:
                            cont["erros"] += 1
                            we.writerow([alvo["id"], type(err).__name__, str(err).splitlines()[0][:200]])
                            continue
                    cont["empresas"] += 1
                    for campo, valor in novo.items():
                        cont[campo] += 1
                        if campo == "_cnaes_secundarios":
                            cont["cnaes_secundarios_linhas"] += len(valor)
                            valor = ";".join(valor)
                        wa.writerow([alvo["id"], campo.lstrip("_"), "", valor])
                if a.aplicar:
                    conn.commit()  # um commit por lote: falha no meio não deixa lote pela metade
                print(f"  lote {i // a.lote + 1}: ok", file=sys.stderr)

    rel = [f"# Preenchimento pela Receita (BigQuery) — {'APLICADO' if a.aplicar else 'SIMULAÇÃO'}",
           "", f"- Base da Receita: `basedosdados.br_me_cnpj` partição **{data_base}**",
           f"- Executado em: {agora}",
           f"- Clientes com algum dado vazio: **{len(alvos)}**; não encontrados na Receita: {nao_achados}",
           f"- Empresas que recebem algum dado: **{cont['empresas']}**; com erro (não gravadas): {cont['erros']}", "",
           "| Campo | Preenchidos |", "|---|---|"]
    rel += [f"| {k.lstrip('_')} | {v} |" for k, v in sorted(cont.items()) if k not in ("empresas", "erros")]
    rel += ["", "Divergências (existem nos dois lados e diferem; **não aplicadas**):", "", "| Campo | Qtde |", "|---|---|"]
    rel += [f"| {k} | {v} |" for k, v in sorted(diverg.items())] or ["| — | 0 |"]
    (saida / "RELATORIO.md").write_text("\n".join(rel) + "\n", encoding="utf-8")
    print("\n".join(rel))
    return 0


if __name__ == "__main__":
    sys.exit(main())
