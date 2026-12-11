"""Banco do Singu para o extrator: leitura de referência (empresas/contatos) e a gravação do --aplicar.

Gravação (testada em Postgres descartável, test_gravar_conversas.py): só contato único, só confiança
alta, só campo vazio — nome vazio ou 'Sem nome', cargo vazio, company_id vazio. A condição de vazio é
conferida de novo no UPDATE (nada que alguém preencheu depois é sobrescrito). Rastro em
contacts.extra_data.descoberta_conversas = {em, campos: {campo: {valor, tipo, n, prova}}}.
Efeitos de trigger conhecidos (produção, 08/12/2026):
- company_id vazio -> preenchido: detect_contact_intel_changes grava 'company_change' em
  people_intelligence_events (mesmo efeito do importador do WhaTicket, PR #601).
- nome trocado: auto_atualizar_nomes_contato copia o nome novo para nome_tratamento e
  assinatura_contato quando eles estavam vazios ou iguais ao nome antigo ('Sem nome').
- auditoria (audit_contacts), versão, updated_at e search_vector seguem o fluxo normal do UPDATE.
"""
from __future__ import annotations

import datetime as dt
import json
from collections import defaultdict

from conversas_texto import chave_tel, normalizar_email

CHAVE_RASTRO = "descoberta_conversas"
_NOME_VAZIO = "(nullif(btrim(coalesce(first_name, '') || coalesce(last_name, '')), '') is null or btrim(first_name) ilike 'sem nome')"

SQL_APLICAR = f"""
update public.contacts set
  first_name = case when {_NOME_VAZIO} and %(first)s::text is not null then %(first)s else first_name end,
  last_name  = case when {_NOME_VAZIO} and %(first)s::text is not null then %(last)s else last_name end,
  cargo      = case when nullif(btrim(cargo), '') is null and %(cargo)s::text is not null then %(cargo)s else cargo end,
  company_id = coalesce(company_id, %(company_id)s::uuid),
  extra_data = coalesce(extra_data, '{{}}'::jsonb) || jsonb_build_object('{CHAVE_RASTRO}', %(rastro)s::jsonb)
where id = %(cid)s::uuid and deleted_at is null
  and (({_NOME_VAZIO} and %(first)s::text is not null)
       or (nullif(btrim(cargo), '') is null and %(cargo)s::text is not null)
       or (company_id is null and %(company_id)s::uuid is not null))
returning id"""


def carregar_singu(conn) -> dict:
    """Referência do Singu (só leitura): empresas, e-mails/cidades das empresas e contatos com e-mails/telefones."""
    s: dict = {"empresas": [], "emails_empresa": [], "cidades": [], "contatos": {},
               "contato_por_email": defaultdict(set), "contato_por_tel": defaultdict(set), "contato_por_bitrix": {}}
    cols = ("id", "nome_crm", "razao_social", "nome_fantasia", "cnpj", "cnpj_base", "website", "tipo_cooperativa",
            "singular_id", "matriz_id", "is_matriz", "numero_cooperativa", "bitrix_company_id")
    for r in conn.execute("""select id::text, nome_crm, razao_social, nome_fantasia, cnpj, cnpj_base, website, tipo_cooperativa,
            singular_id::text, matriz_id::text, is_matriz, numero_cooperativa, bitrix_company_id
            from public.companies where deleted_at is null"""):
        s["empresas"].append(dict(zip(cols, r)))
    s["emails_empresa"] = conn.execute("""select ce.company_id::text, ce.email_normalizado from public.company_emails ce
            join public.companies c on c.id = ce.company_id where c.deleted_at is null and ce.email_normalizado is not null""").fetchall()
    s["cidades"] = conn.execute("""select distinct on (company_id) company_id::text, cidade from public.company_addresses
            where cidade is not null order by company_id, is_primary desc nulls last""").fetchall()
    for cid, emp, fn, ln, cargo, bitrix, email, fone, whats in conn.execute(
            """select id::text, company_id::text, first_name, last_name, cargo, bitrix_contact_id, email, phone, whatsapp
               from public.contacts where deleted_at is null and not coalesce(is_duplicate, false)"""):
        s["contatos"][cid] = {"nome": " ".join(x for x in (fn, ln) if x and x.strip()), "company_id": emp, "cargo": cargo}
        if bitrix:
            s["contato_por_bitrix"][str(bitrix)] = cid
        if e := normalizar_email(email):
            s["contato_por_email"][e].add(cid)
        for t in (fone, whats):
            if k := chave_tel(t):
                s["contato_por_tel"][k].add(cid)
    for cid, e in conn.execute("select contact_id::text, email_normalizado from public.contact_emails"):
        if cid in s["contatos"] and (e := normalizar_email(e)):
            s["contato_por_email"][e].add(cid)
    for cid, n in conn.execute("select contact_id::text, numero_normalizado from public.contact_phones"):
        if cid in s["contatos"] and (k := chave_tel(n)):
            s["contato_por_tel"][k].add(cid)
    return s


def parametros(ln: dict, agora: str) -> dict | None:
    """Linha do plano (pessoas.csv com 'aplicavel') -> parâmetros do UPDATE; None se não há o que gravar."""
    ap = ln.get("aplicavel") or {}
    cid = ln.get("contato_singu")
    if not ap or not cid or cid == "varios":
        return None
    nome = (ap.get("nome") or {}).get("valor")
    partes = nome.split() if nome else []
    rastro = {"em": agora, "fonte": "extrator_conversas", "chave": f"{ln['chave_tipo']}:{ln['chave']}",
              "campos": {k: v for k, v in ap.items()}}
    return {"cid": cid, "first": partes[0] if partes else None, "last": (" ".join(partes[1:]) or None) if partes else None,
            "cargo": (ap.get("cargo") or {}).get("valor"), "company_id": (ap.get("empresa") or {}).get("valor"),
            "rastro": json.dumps(rastro, ensure_ascii=False)}


def aplicar(conn, plano: list[dict]) -> dict:
    """Grava o plano numa transação só (tudo ou nada). Devolve contagens."""
    agora = dt.datetime.now(dt.timezone.utc).isoformat(timespec="seconds")
    cont = {"contatos_alterados": 0, "sem_mudanca": 0}
    with conn.transaction():
        for ln in plano:
            p = parametros(ln, agora)
            if not p:
                continue
            ok = conn.execute(SQL_APLICAR, p).fetchone()
            cont["contatos_alterados" if ok else "sem_mudanca"] += 1
    return cont


# --aplicar-media: mesmo UPDATE (só vazio, conferido de novo no banco), mas o rastro anterior, se houver, é guardado
# em descoberta_conversas.anterior em vez de sobrescrito.
SQL_APLICAR_MEDIA = SQL_APLICAR.replace(
    f"jsonb_build_object('{CHAVE_RASTRO}', %(rastro)s::jsonb)",
    f"jsonb_build_object('{CHAVE_RASTRO}', %(rastro)s::jsonb || case when extra_data ? '{CHAVE_RASTRO}' "
    f"then jsonb_build_object('anterior', extra_data->'{CHAVE_RASTRO}') else '{{}}'::jsonb end)")
assert SQL_APLICAR_MEDIA != SQL_APLICAR


def aplicar_candidatos(conn, linhas: list[dict]) -> dict:
    """candidatos.csv (modo whaticket-sem-empresa) -> grava alta + média, só aplicavel_media=sim, só campo vazio,
    empresa só se ainda existe (deleted_at nulo). Uma transação só (tudo ou nada). Devolve contagens."""
    agora = dt.datetime.now(dt.timezone.utc).isoformat(timespec="seconds")
    por_contato: dict[str, dict] = defaultdict(dict)
    for ln in linhas:
        if ln.get("aplicavel_media") == "sim" and ln.get("confianca") in ("alta", "média") and ln.get("situacao") == "preenche_vazio":
            if ln["campo"] != "empresa" or ln.get("company_id"):
                por_contato[ln["contact_id"]][ln["campo"]] = ln
    cont = {"contatos_alterados": 0, "sem_mudanca": 0, "empresa_inexistente": 0}
    ids_emp = list({c["empresa"]["company_id"] for c in por_contato.values() if "empresa" in c})
    with conn.transaction():
        vivas = {r[0] for r in conn.execute("select id::text from public.companies where id = any(%s::uuid[]) and deleted_at is null",
                                            [ids_emp])} if ids_emp else set()
        for cid, campos in por_contato.items():
            if "empresa" in campos and campos["empresa"]["company_id"] not in vivas:
                cont["empresa_inexistente"] += 1
                campos = {k: v for k, v in campos.items() if k != "empresa"}
                if not campos:
                    continue
            partes = campos["nome"]["valor_proposto"].split() if "nome" in campos else []
            rastro = {"em": agora, "fonte": "extrator_conversas_ia_whaticket", "chave": f"tel:{next(iter(campos.values()))['chave']}",
                      "campos": {k: {"valor": v["company_id"] if k == "empresa" else v["valor_proposto"], "nivel": v["confianca"],
                                     "fontes": v["fontes"], "n": v["n"], "prova": v["prova"]} for k, v in campos.items()}}
            p = {"cid": cid, "first": partes[0] if partes else None, "last": (" ".join(partes[1:]) or None) if partes else None,
                 "cargo": campos["cargo"]["valor_proposto"] if "cargo" in campos else None,
                 "company_id": campos["empresa"]["company_id"] if "empresa" in campos else None,
                 "rastro": json.dumps(rastro, ensure_ascii=False)}
            ok = conn.execute(SQL_APLICAR_MEDIA, p).fetchone()
            cont["contatos_alterados" if ok else "sem_mudanca"] += 1
    return cont
