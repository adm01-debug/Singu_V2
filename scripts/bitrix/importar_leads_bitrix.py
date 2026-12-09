#!/usr/bin/env python3
"""Importa os leads do Bitrix24 (crm.lead.list) para public.leads do Singu.

Regras:
- Chave de idempotência: leads.bitrix_lead_id (migration 20261208150000). Sem a coluna no banco,
  a simulação roda e o --aplicar recusa.
- Lead novo é inserido (ON CONFLICT DO NOTHING); lead já importado só tem campo VAZIO preenchido
  (ex.: contato/empresa que só chegaram ao Singu depois). Nada é sobrescrito nem apagado.
- Vínculo: CONTACT_ID -> contacts.bitrix_contact_id; COMPANY_ID -> companies.bitrix_company_id.
  Mais de um registro vivo com o mesmo id do Bitrix = ambíguo, fica sem vínculo.
- Lead NÃO é cliente da carteira: a importação não mexe em companies/contacts nem no rodízio.
- Etapa "FORNECEDORES | CATALOGAR" (UC_F3YXWF) é cadastro de fornecedor, não lead de venda: fica fora.
- Dono (owner_id/created_by_id): --dono admin (padrão, convenção das importações) ou
  --dono responsavel (profiles.bitrix_user_id do responsável; sem par, cai no admin). O responsável
  do Bitrix fica sempre em dados_extras.bitrix.responsavel_id. Decisão do dono pendente.
- Relatório e CSV sem dado pessoal: só ids, etapa, origem e ação.

Sem --aplicar é só simulação. Variáveis: SINGU_DB_URL e BITRIX_WEBHOOK_URL ou BITRIX_MCP_URL.
"""
from __future__ import annotations

import argparse
import csv
import datetime as dt
import html
import os
import re
import sys
from collections import Counter
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
from bitrix_leitura import b24, listar  # noqa: E402

ADMIN = "0b7c504d-b3d9-4144-b6b5-40a57b84feef"  # profile "Admin Promo Brindes"
SELECT = ["ID", "TITLE", "NAME", "SECOND_NAME", "LAST_NAME", "COMPANY_TITLE", "SOURCE_ID",
          "SOURCE_DESCRIPTION", "STATUS_ID", "STATUS_DESCRIPTION", "STATUS_SEMANTIC_ID", "POST",
          "ADDRESS_CITY", "ADDRESS_PROVINCE", "OPPORTUNITY", "CURRENCY_ID", "COMMENTS",
          "ASSIGNED_BY_ID", "CREATED_BY_ID", "DATE_CREATE", "DATE_MODIFY", "DATE_CLOSED",
          "COMPANY_ID", "CONTACT_ID", "IS_RETURN_CUSTOMER", "UTM_SOURCE", "UTM_MEDIUM",
          "UTM_CAMPAIGN", "PHONE", "EMAIL", "WEB", "LAST_ACTIVITY_TIME"]
STATUS_SINGU = {"NEW": "novo", "IN_PROCESS": "qualificando", "PROCESSED": "qualificado",
                "CONVERTED": "convertido", "JUNK": "desqualificado"}
# Etapa do "Pipeline de Vendas" (único funil do Singu) para cada status do lead.
ETAPA_POR_STATUS = {"novo": "Novo Lead", "qualificando": "Qualificação", "qualificado": "Qualificação",
                    "convertido": "Ganho", "desqualificado": "Perdido"}
STATUS_FORA = {"UC_F3YXWF": "etapa FORNECEDORES | CATALOGAR (cadastro de fornecedor, não lead de venda)"}
# SOURCE_ID do Bitrix -> lead_sources.nome. Os nomes novos vêm da migration 20261208150000.
ORIGEM_SINGU = {"WEBFORM": "Prospecção SDR", "3": "Prospecção Closer", "4": "Prospecção Agente IA",
                "CALL": "WhatsApp", "EMAIL": "Email Marketing", "1": "SMS", "REPEAT_SALE": "Google Ads",
                "2": "Guias e Portais", "BOOKING": "LinkedIn", "RC_GENERATOR": "Instagram",
                "RECOMMENDATION": "Indicação", "TRADE_SHOW": "Evento", "CALLBACK": "Google Orgânico",
                "STORE": "Site"}
# Colunas que um lead já importado pode ganhar depois (só se estiverem vazias).
PREENCHIVEIS = ("company_id", "contact_id", "contato_email", "contato_telefone", "contato_cargo",
                "empresa_nome", "contato_nome", "source_id")


def texto(v, limite: int | None = None) -> str | None:
    """Texto limpo (sem HTML/BBCode); None se vazio."""
    if v is None or isinstance(v, bool):
        return None
    t = html.unescape(re.sub(r"\[/?[a-zA-Z]+[^\]]*\]|<[^>]+>", " ", str(v)))
    t = re.sub(r"\s+", " ", t).strip()
    if not t:
        return None
    return t[:limite] if limite else t


def primeiro_multi(v) -> str | None:
    """PHONE/EMAIL do Bitrix: [{"VALUE": ..., "VALUE_TYPE": ...}] -> primeiro valor não vazio."""
    for item in v or []:
        if isinstance(item, dict) and (t := texto(item.get("VALUE"))):
            return t
    return None


def status_singu(lead: dict) -> str:
    sid = lead.get("STATUS_ID") or ""
    if sid in STATUS_SINGU:
        return STATUS_SINGU[sid]
    return {"S": "convertido", "F": "desqualificado"}.get(lead.get("STATUS_SEMANTIC_ID") or "", "novo")


def origem_singu(source_id: str | None) -> str | None:
    if not source_id:
        return None
    if "WHATCRM" in source_id.upper():
        return "WhatsApp"
    return ORIGEM_SINGU.get(source_id)


def inteiro(v) -> int | None:
    try:
        n = int(str(v).strip())
    except (TypeError, ValueError):
        return None
    return n if n > 0 else None


def propor(lead: dict, rot_status: dict, rot_origem: dict) -> dict | str:
    """Lead do Bitrix -> colunas do Singu, ou o motivo (str) de ficar fora."""
    sid = lead.get("STATUS_ID") or ""
    if sid in STATUS_FORA:
        return STATUS_FORA[sid]
    nome = texto(" ".join(texto(lead.get(k)) or "" for k in ("NAME", "SECOND_NAME", "LAST_NAME")), 255)
    p = {"bitrix_lead_id": int(lead["ID"]), "codigo": f"B24-{int(lead['ID'])}",
         "status": status_singu(lead), "empresa_nome": texto(lead.get("COMPANY_TITLE"), 255),
         "contato_nome": nome, "contato_email": primeiro_multi(lead.get("EMAIL")),
         "contato_telefone": texto(primeiro_multi(lead.get("PHONE")), 50),
         "contato_cargo": texto(lead.get("POST"), 100), "origem": origem_singu(lead.get("SOURCE_ID")),
         "utm_source": texto(lead.get("UTM_SOURCE"), 100), "utm_medium": texto(lead.get("UTM_MEDIUM"), 100),
         "utm_campaign": texto(lead.get("UTM_CAMPAIGN"), 100), "observacoes": texto(lead.get("COMMENTS")),
         "data_ultimo_contato": lead.get("LAST_ACTIVITY_TIME") or None,
         "created_at": lead.get("DATE_CREATE") or None, "updated_at": lead.get("DATE_MODIFY") or None,
         "bitrix_contact_id": inteiro(lead.get("CONTACT_ID")), "bitrix_company_id": inteiro(lead.get("COMPANY_ID")),
         "responsavel_bitrix": inteiro(lead.get("ASSIGNED_BY_ID"))}
    if p["contato_email"] and len(p["contato_email"]) > 255:
        p["contato_email"] = None
    try:
        valor = float(lead.get("OPPORTUNITY") or 0)
    except ValueError:
        valor = 0
    p["valor_estimado"] = round(valor, 2) if 0 < valor < 1e13 else None
    p["data_conversao"] = (lead.get("DATE_CLOSED") or None) if p["status"] == "convertido" else None
    p["motivo_desqualificacao"] = texto(lead.get("STATUS_DESCRIPTION")) if p["status"] == "desqualificado" else None
    if not any(p[k] for k in ("contato_nome", "empresa_nome", "contato_email", "contato_telefone",
                              "bitrix_contact_id", "bitrix_company_id")):
        return "lead vazio (sem nome, empresa, e-mail, telefone ou vínculo)"
    p["bitrix"] = {"id": p["bitrix_lead_id"], "titulo": texto(lead.get("TITLE"), 255), "status_id": sid,
                   "status_nome": rot_status.get(sid), "source_id": lead.get("SOURCE_ID"),
                   "source_nome": rot_origem.get(lead.get("SOURCE_ID") or ""),
                   "source_descricao": texto(lead.get("SOURCE_DESCRIPTION"), 500),
                   "responsavel_id": p["responsavel_bitrix"], "criado_por_id": inteiro(lead.get("CREATED_BY_ID")),
                   "contact_id": p["bitrix_contact_id"], "company_id": p["bitrix_company_id"],
                   "cidade": texto(lead.get("ADDRESS_CITY"), 100), "uf": texto(lead.get("ADDRESS_PROVINCE"), 50),
                   "moeda": lead.get("CURRENCY_ID") or None, "lead_repetido": lead.get("IS_RETURN_CUSTOMER") == "Y",
                   "site": primeiro_multi(lead.get("WEB"))}
    return p


def a_preencher(atual: dict, novo: dict) -> dict:
    """Campos vazios do lead já importado que a proposta nova consegue preencher."""
    return {k: novo[k] for k in PREENCHIVEIS
            if novo.get(k) is not None and (atual.get(k) is None or str(atual.get(k)).strip() == "")}


def unico(pares) -> dict:
    """[(chave, id)] -> {chave: id}, descartando chaves com mais de um id (ambíguas)."""
    vistos: dict = {}
    for k, v in pares:
        vistos.setdefault(k, set()).add(v)
    return {k: next(iter(v)) for k, v in vistos.items() if len(v) == 1}


INSERT = """insert into public.leads (bitrix_lead_id, codigo, pipeline_id, stage_id, status, company_id,
  contact_id, empresa_nome, contato_nome, contato_email, contato_telefone, contato_cargo, source_id,
  utm_source, utm_medium, utm_campaign, valor_estimado, owner_id, created_by_id, data_ultimo_contato,
  data_conversao, observacoes, motivo_desqualificacao, dados_extras, created_at, updated_at)
values (%s, %s, %s, %s, %s::lead_status, %s, %s, %s, %s, %s, %s, %s, %s, %s, %s, %s, %s, %s, %s,
  %s::timestamptz, %s::timestamptz, %s, %s, %s, coalesce(%s::timestamptz, now()), coalesce(%s::timestamptz, now()))
on conflict (bitrix_lead_id) where bitrix_lead_id is not null do nothing"""


def main() -> int:
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("--saida", required=True, type=Path, help="pasta do RELATORIO_LEADS.md e do CSV")
    ap.add_argument("--cache", type=Path, help="pasta de cache JSONL do Bitrix (reaproveita leitura)")
    ap.add_argument("--dono", choices=("admin", "responsavel"), default="admin")
    ap.add_argument("--aplicar", action="store_true", help="grava (sem isto é só simulação)")
    ap.add_argument("--lote", type=int, default=500)
    a = ap.parse_args()
    url = os.environ.get("BITRIX_WEBHOOK_URL") or os.environ.get("BITRIX_MCP_URL")
    dsn = os.environ.get("SINGU_DB_URL")
    if not url or not dsn:
        print("defina SINGU_DB_URL e BITRIX_WEBHOOK_URL (ou BITRIX_MCP_URL)", file=sys.stderr)
        return 2
    import psycopg  # noqa: PLC0415 — só quando roda de verdade (os testes não precisam)
    from psycopg.types.json import Jsonb  # noqa: PLC0415

    st = b24(url, "crm.status.list", {"filter": {"ENTITY_ID": "STATUS"}})["result"]
    so = b24(url, "crm.status.list", {"filter": {"ENTITY_ID": "SOURCE"}})["result"]
    rot_status = {s["STATUS_ID"]: s["NAME"] for s in st}
    rot_origem = {s["STATUS_ID"]: s["NAME"] for s in so}
    leads = listar(url, "crm.lead.list", SELECT, a.cache, "leads")

    agora = dt.datetime.now(dt.timezone.utc).isoformat(timespec="seconds")
    cont, por_status, por_origem, acoes, novos, preencher = Counter(), Counter(), Counter(), [], [], []
    # autocommit no --aplicar: cada `with conn.transaction()` de lote vira transação própria e é salvo
    # ao terminar (sem isso o psycopg aninha tudo numa transação só). Gravação idempotente: rodar de novo retoma.
    with psycopg.connect(dsn, autocommit=a.aplicar) as conn:
        conn.execute("set statement_timeout = '15min'")
        tem_coluna = conn.execute("select 1 from information_schema.columns where table_schema='public' "
                                  "and table_name='leads' and column_name='bitrix_lead_id'").fetchone()
        if a.aplicar and not tem_coluna:
            print("falta a coluna leads.bitrix_lead_id: aplique a migration 20261208150000 antes", file=sys.stderr)
            return 3
        pipe = conn.execute("select id from public.pipelines where is_default order by ordem limit 1").fetchone()[0]
        etapas = dict(conn.execute("select nome, id from public.pipeline_stages where pipeline_id=%s", (pipe,)).fetchall())
        origens = dict(conn.execute("select nome, id from public.lead_sources").fetchall())
        contatos = unico(conn.execute("select bitrix_contact_id, id from public.contacts where deleted_at is null "
                                      "and coalesce(is_duplicate,false)=false and bitrix_contact_id is not null").fetchall())
        empresas = unico(conn.execute("select bitrix_company_id, id from public.companies where deleted_at is null "
                                      "and bitrix_company_id is not null").fetchall())
        perfis = unico(conn.execute("select bitrix_user_id::int, id from public.profiles where bitrix_user_id is not null "
                                    "and bitrix_user_id::text ~ '^[0-9]+$'").fetchall())
        existentes = {}
        if tem_coluna:
            cols = ", ".join(PREENCHIVEIS)
            for r in conn.execute(f"select bitrix_lead_id, id, {cols} from public.leads where bitrix_lead_id is not null"):
                existentes[r[0]] = (r[1], dict(zip(PREENCHIVEIS, r[2:])))

        for lead in leads:
            p = propor(lead, rot_status, rot_origem)
            bid = int(lead["ID"])
            if isinstance(p, str):
                cont["fora"] += 1
                cont[f"fora: {p}"] += 1
                acoes.append((bid, "", "fora", p))
                continue
            por_status[p["status"]] += 1
            p["contact_id"] = contatos.get(p["bitrix_contact_id"])
            p["company_id"] = empresas.get(p["bitrix_company_id"])
            p["source_id"] = origens.get(p["origem"]) if p["origem"] else None
            por_origem[p["origem"] or "sem origem"] += 1
            if p["origem"] and not p["source_id"]:
                cont[f"origem '{p['origem']}' aguarda migration"] += 1
            vinc = "+".join(x for x, k in (("contato", "contact_id"), ("empresa", "company_id")) if p[k]) or "nenhum"
            cont[f"vínculo: {vinc}"] += 1
            if vinc != "nenhum":
                cont["vinculaveis"] += 1
            if bid in existentes:
                lid, atual = existentes[bid]
                campos = a_preencher(atual, p)
                if campos:
                    preencher.append((lid, campos))
                    cont["so_preencheria"] += 1
                    acoes.append((bid, lid, "preenche", ";".join(sorted(campos))))
                else:
                    cont["ja_importado_sem_mudanca"] += 1
                continue
            dono = perfis.get(p["responsavel_bitrix"], ADMIN) if a.dono == "responsavel" else ADMIN
            cont["dono: responsável mapeado" if dono != ADMIN else "dono: admin"] += 1
            p["bitrix"]["importado_em"] = agora
            novos.append((p["bitrix_lead_id"], p["codigo"], pipe, etapas[ETAPA_POR_STATUS[p["status"]]], p["status"],
                          p["company_id"], p["contact_id"], p["empresa_nome"], p["contato_nome"], p["contato_email"],
                          p["contato_telefone"], p["contato_cargo"], p["source_id"], p["utm_source"], p["utm_medium"],
                          p["utm_campaign"], p["valor_estimado"], dono, dono, p["data_ultimo_contato"],
                          p["data_conversao"], p["observacoes"], p["motivo_desqualificacao"],
                          Jsonb({"bitrix": p["bitrix"]}), p["created_at"], p["updated_at"]))
            cont["criaria"] += 1
            acoes.append((bid, "", "cria", f"{p['status']}|{p['origem'] or ''}|{vinc}"))

        if a.aplicar:
            for ini in range(0, len(novos), a.lote):
                with conn.transaction(), conn.cursor() as cur:
                    cur.executemany(INSERT, novos[ini:ini + a.lote])
                print(f"leads: lote {ini // a.lote + 1} inserido ({min(ini + a.lote, len(novos))}/{len(novos)})", file=sys.stderr)
            for ini in range(0, len(preencher), a.lote):
                with conn.transaction():
                    for lid, campos in preencher[ini:ini + a.lote]:
                        sets = [f"{c} = coalesce(nullif({c}::text, '')::{'uuid' if c.endswith('_id') else 'text'}, %s)"
                                for c in campos]
                        conn.execute(f"update public.leads set {', '.join(sets)}, dados_extras = coalesce(dados_extras,"
                                     "'{}'::jsonb) || jsonb_build_object('bitrix_preenchido', %s::jsonb) where id = %s",
                                     (*campos.values(), Jsonb({"campos": sorted(campos), "em": agora}), lid))

    a.saida.mkdir(parents=True, exist_ok=True)
    with (a.saida / "acoes_leads.csv").open("w", newline="", encoding="utf-8") as f:
        w = csv.writer(f)
        w.writerow(["bitrix_lead_id", "lead_id_singu", "acao", "detalhe"])
        w.writerows(acoes)
    md = ["# Leads do Bitrix -> public.leads", "",
          f"- Modo: **{'APLICADO' if a.aplicar else 'SIMULAÇÃO'}** · dono: **{a.dono}** · coluna bitrix_lead_id: "
          f"**{'existe' if tem_coluna else 'falta (migration 20261208150000)'}**",
          f"- Leads no Bitrix: **{len(leads)}**", "", "| contagem | n |", "|---|---|"]
    md += [f"| {k.replace('|', '/')} | {v} |" for k, v in sorted(cont.items())]
    md += ["", "| status no Singu (importáveis) | n |", "|---|---|"] + [f"| {k} | {v} |" for k, v in por_status.most_common()]
    md += ["", "| origem no Singu | n |", "|---|---|"] + [f"| {k} | {v} |" for k, v in por_origem.most_common()]
    (a.saida / "RELATORIO_LEADS.md").write_text("\n".join(md) + "\n", encoding="utf-8")
    print("\n".join(md))
    return 0


if __name__ == "__main__":
    sys.exit(main())
