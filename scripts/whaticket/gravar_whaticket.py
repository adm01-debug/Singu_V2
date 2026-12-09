"""SQL de gravação do importador do WhaTicket. Só completa vazio; idempotente pela chave do número.

Testado num Postgres descartável (test_gravar_whaticket.py). Efeitos de trigger conhecidos:
- inserir em contact_phones dispara singu_sync_contact_phone, que reescreve contacts.phone e
  contacts.whatsapp com o telefone "preferido" (is_primary, depois o mais novo). Para não trocar o
  telefone de quem já tem um, a linha nova entra com created_at ANTERIOR à mais antiga do contato:
  ela só vira phone/whatsapp de quem não tinha nenhum (= completa vazio).
- preencher company_id vazio (--preencher-empresa-vazia) grava um evento "Mudança de empresa" em
  people_intelligence_events (trigger detect_contact_intel_changes).
- a mudança de contacts.phone entra em validation_queue (validação local, libphonenumber) e em
  audit_log; contacts novos com relationship_score padrão 50 acionam a avaliação de nutrição
  (nenhum fluxo ativo hoje — o importador confere antes de gravar).
"""
from __future__ import annotations

import json

FONTE = "whaticket_2026-02-08"
CHAVE_RASTRO = "importacao_whaticket"

# mesmo número para o contato = mesmo DDD + mesmos 8 últimos dígitos
_SEM_TELEFONE = """not exists (select 1 from public.contact_phones cp
    where cp.contact_id = {cid} and left(cp.numero_normalizado, 2) = left(%(chave)s, 2)
      and right(cp.numero_normalizado, 8) = right(%(chave)s, 8))"""

SQL_TELEFONE = f"""
insert into public.contact_phones (contact_id, numero, is_primary, is_whatsapp, fonte, contexto, created_at)
select %(cid)s::uuid, %(numero)s, false, true, '{FONTE}', 'importacao_whaticket',
       least(%(criado_em)s::timestamptz,
             coalesce((select min(created_at) from public.contact_phones where contact_id = %(cid)s::uuid),
                      %(criado_em)s::timestamptz) - interval '1 second')
where {_SEM_TELEFONE.format(cid="%(cid)s::uuid")}
returning id"""

SQL_COMPLETA = f"""
update public.contacts set
  company_id = coalesce(company_id, %(company_id)s::uuid),
  cargo = case when nullif(btrim(cargo), '') is null then coalesce(%(cargo)s, cargo) else cargo end,
  first_name = case when nullif(btrim(first_name), '') is null and nullif(btrim(last_name), '') is null
                    then coalesce(%(first_name)s, first_name) else first_name end,
  last_name = case when nullif(btrim(first_name), '') is null and nullif(btrim(last_name), '') is null
                   then coalesce(%(last_name)s, last_name) else last_name end,
  last_interaction_at = case when last_interaction_at is null then coalesce(%(ultima)s::timestamptz, last_interaction_at)
                             else last_interaction_at end,
  extra_data = coalesce(extra_data, '{{}}'::jsonb) || jsonb_build_object('{CHAVE_RASTRO}', %(rastro)s::jsonb)
where id = %(cid)s::uuid and deleted_at is null"""

SQL_NOVO = f"""
insert into public.contacts (user_id, company_id, first_name, last_name, cargo, source, last_interaction_at, extra_data)
select %(user_id)s::uuid, %(company_id)s::uuid, %(first_name)s, %(last_name)s, %(cargo)s, 'WHATSAPP',
       %(ultima)s::timestamptz, jsonb_build_object('{CHAVE_RASTRO}', %(rastro)s::jsonb)
where not exists (select 1 from public.contacts c
                   where c.extra_data -> '{CHAVE_RASTRO}' ->> 'chave' = %(chave)s)
  and not exists (select 1 from public.contact_phones cp join public.contacts c on c.id = cp.contact_id
                   where c.deleted_at is null and left(cp.numero_normalizado, 2) = left(%(chave)s, 2)
                     and right(cp.numero_normalizado, 8) = right(%(chave)s, 8))
returning id"""

SQL_NUTRICAO_ATIVA = """select count(*) from public.nurturing_workflows
 where user_id = %s::uuid and is_active and trigger_type <> 'manual'"""


def separar_primeiro(nome: str | None) -> tuple[str | None, str | None]:
    if not nome:
        return None, None
    partes = nome.split()
    return partes[0], (" ".join(partes[1:]) or None)


def incluir_telefone(conn, cid: str, numero: str, chave: str, criado_em: str) -> bool:
    """Só o telefone WhatsApp, se o contato ainda não tiver o número."""
    return conn.execute(SQL_TELEFONE, {"cid": cid, "numero": numero, "chave": chave,
                                       "criado_em": criado_em}).fetchone() is not None


def completar_contato(conn, cid: str, numero: str, chave: str, criado_em: str, *, cargo: str | None,
                      nome: str | None, ultima: str | None, rastro: dict, company_id: str | None = None) -> dict:
    """Contato que já existe: telefone se faltar + campos vazios + rastro. Devolve o que mudou."""
    tel = incluir_telefone(conn, cid, numero, chave, criado_em)
    first, last = separar_primeiro(nome)
    conn.execute(SQL_COMPLETA, {"cid": cid, "company_id": company_id, "cargo": cargo, "first_name": first, "last_name": last,
                                "ultima": ultima, "rastro": json.dumps(rastro, ensure_ascii=False)})
    return {"telefone": tel}


def criar_contato(conn, user_id: str, company_id: str | None, numero: str, chave: str, *,
                  nome: str | None, cargo: str | None, ultima: str | None, rastro: dict) -> str | None:
    """Contato novo + telefone WhatsApp. Não cria se a chave já tem rastro ou o número já existe."""
    first, last = separar_primeiro(nome)
    linha = conn.execute(SQL_NOVO, {"user_id": user_id, "company_id": company_id, "first_name": first,
                                    "last_name": last, "cargo": cargo, "ultima": ultima, "chave": chave,
                                    "rastro": json.dumps(rastro, ensure_ascii=False)}).fetchone()
    if not linha:
        return None
    cid = str(linha[0])
    conn.execute(SQL_TELEFONE, {"cid": cid, "numero": numero, "chave": chave, "criado_em": rastro["em"]})
    return cid
