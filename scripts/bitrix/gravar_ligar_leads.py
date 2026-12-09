"""Gravação (só com --aplicar) do plano de ligar leads do Bitrix: plano.jsonl -> Singu. Testado em Postgres descartável
(test_ligar_leads.py), com as triggers reais de leads, contact_phones e contact_emails copiadas da produção.

Ordem: 1) empresas a criar (gravar_empresas_novas.criar, mesmas regras do PR #625: dados da Receita, cliente sem dono e
fora do rodízio, encerrada marcada, nunca recria CNPJ existente/excluído); 2) contatos a criar (só se nenhum contato vivo
tem o telefone/e-mail; dono = vendedor do lead mapeado ou admin; rastro extra_data.vinculo_leads_bitrix); 3) leads:
contact_id/company_id SÓ SE VAZIOS, conferido de novo no UPDATE, contato/empresa ainda vivos, rastro
dados_extras.vinculo_singu. O UPDATE não toca etapa/status/dono: tr_lead_history (registrar_lead_history) só grava em
lead_history quando stage_id/status/owner_id mudam — essa tabela está em _dormant e o INSERT quebraria.
Cada lote é uma transação própria (o chamador abre a conexão com autocommit): rodar de novo retoma sem duplicar.
"""
from __future__ import annotations

import datetime as dt
import json
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "conversas"))
from gravar_empresas_novas import criar  # noqa: E402

RASTRO_CONTATO = "vinculo_leads_bitrix"
FONTE = "bitrix_leads"

SQL_CONTATO = f"""
insert into public.contacts (user_id, company_id, first_name, last_name, cargo, source, extra_data)
select %(dono)s::uuid, (select id from public.companies where id = %(company_id)s::uuid and deleted_at is null),
       %(first)s, %(last)s, %(cargo)s, 'CRM', jsonb_build_object('{RASTRO_CONTATO}', %(rastro)s::jsonb)
where not exists (select 1 from public.contacts c where c.extra_data -> '{RASTRO_CONTATO}' ->> 'chave' = %(chave)s)
  and not exists (select 1 from public.contact_phones cp join public.contacts c on c.id = cp.contact_id
                  where c.deleted_at is null and left(cp.numero_normalizado, 2) || right(cp.numero_normalizado, 8) = any(%(chaves_tel)s::text[]))
  and not exists (select 1 from public.contact_emails ce join public.contacts c on c.id = ce.contact_id
                  where c.deleted_at is null and ce.email_normalizado = any(%(emails)s::text[]))
  and not exists (select 1 from public.contacts c where c.deleted_at is null and lower(c.email) = any(%(emails)s::text[]))
returning id::text"""

SQL_CONTATO_JA = f"select id::text from public.contacts where extra_data -> '{RASTRO_CONTATO}' ->> 'chave' = %s and deleted_at is null"

SQL_FONE = f"""insert into public.contact_phones (contact_id, numero, is_primary, fonte, contexto)
values (%s::uuid, %s, %s, '{FONTE}', '{RASTRO_CONTATO}') on conflict (contact_id, numero_normalizado) do nothing"""

SQL_EMAIL = f"""insert into public.contact_emails (contact_id, email, is_primary, fonte, contexto)
select %(cid)s::uuid, %(email)s::varchar, %(primario)s, '{FONTE}', '{RASTRO_CONTATO}'
where not exists (select 1 from public.contact_emails where contact_id = %(cid)s::uuid and email_normalizado = lower(%(email)s::varchar))"""

SQL_EMPRESA_VIVA = "select id::text from public.companies where regexp_replace(cnpj, '\\D', '', 'g') = %s and deleted_at is null"

SQL_LEAD = """
update public.leads set
  contact_id = coalesce(contact_id, %(contact_id)s::uuid),
  company_id = coalesce(company_id, %(company_id)s::uuid),
  dados_extras = coalesce(dados_extras, '{}'::jsonb) || jsonb_build_object('vinculo_singu',
    coalesce(dados_extras -> 'vinculo_singu', '{}'::jsonb) || jsonb_strip_nulls(jsonb_build_object(
      'em', %(em)s::text,
      'contato', case when contact_id is null and %(contact_id)s::uuid is not null then %(r_contato)s::jsonb end,
      'empresa', case when company_id is null and %(company_id)s::uuid is not null then %(r_empresa)s::jsonb end)))
where id = %(lead_id)s::uuid and deleted_at is null
  and ((contact_id is null and %(contact_id)s::uuid is not null) or (company_id is null and %(company_id)s::uuid is not null))
returning id"""


def _vivo(conn, tabela: str, i: str | None) -> str | None:
    if not i:
        return None
    return i if conn.execute(f"select 1 from public.{tabela} where id = %s::uuid and deleted_at is null", (i,)).fetchone() else None


def criar_contato(conn, it: dict, company_id: str | None, agora: str) -> tuple[str | None, str]:
    """-> (contact_id, 'criado' | 'ja_criado' | 'existe_outro')."""
    partes = it["nome"].split()
    rastro = {"em": agora, "fonte": "leads_bitrix", "chave": it["chave"], "leads_bitrix": it["bitrix_lead_ids"],
              "dono_fonte": it["dono_fonte"]}
    chaves_tel = [f[:2] + f[-8:] for f in it["fones"]]
    r = conn.execute(SQL_CONTATO, {"dono": it["dono"], "company_id": company_id, "first": partes[0],
                                   "last": " ".join(partes[1:]) or None, "cargo": it.get("cargo"), "chave": it["chave"],
                                   "chaves_tel": chaves_tel, "emails": it["emails"],
                                   "rastro": json.dumps(rastro, ensure_ascii=False)}).fetchone()
    if not r:
        ja = conn.execute(SQL_CONTATO_JA, (it["chave"],)).fetchone()
        return (ja[0], "ja_criado") if ja else (None, "existe_outro")
    cid = r[0]
    for n, f in enumerate(it["fones"]):
        conn.execute(SQL_FONE, (cid, f, n == 0))
    for n, e in enumerate(it["emails"]):
        conn.execute(SQL_EMAIL, {"cid": cid, "email": e, "primario": n == 0})
    return cid, "criado"


def ligar_lead(conn, it: dict, contact_id: str | None, company_id: str | None, agora: str) -> bool:
    def r(tipo):
        if not it.get(f"{tipo}_fonte"):
            return None
        return json.dumps({"fonte": it[f"{tipo}_fonte"], "confianca": it[f"{tipo}_conf"], "criado": bool(it.get(f"{tipo}_novo"))},
                          ensure_ascii=False)
    contact_id, company_id = _vivo(conn, "contacts", contact_id), _vivo(conn, "companies", company_id)
    if not contact_id and not company_id:
        return False
    return conn.execute(SQL_LEAD, {"lead_id": it["lead_id"], "contact_id": contact_id, "company_id": company_id, "em": agora,
                                   "r_contato": r("contato"), "r_empresa": r("empresa")}).fetchone() is not None


def aplicar_plano(conn, plano: list[dict], lote: int = 200, log=print) -> dict:
    """Grava as três etapas em lotes; cada `with conn.transaction()` é uma transação própria (conexão em autocommit)."""
    agora = dt.datetime.now(dt.timezone.utc).isoformat(timespec="seconds")
    cont = {"empresas_criadas": 0, "empresas_ja_criadas": 0, "empresas_cnpj_de_outra": 0, "contatos_criados": 0,
            "contatos_ja_criados": 0, "contatos_existe_outro": 0, "leads_ligados": 0, "leads_sem_mudanca": 0}
    empresa_por_cnpj: dict[str, str | None] = {}
    contato_por_chave: dict[str, str | None] = {}
    etapas = [[x for x in plano if x["tipo"] == t] for t in ("empresa", "contato", "lead")]
    for n, itens in enumerate(etapas):
        for ini in range(0, len(itens), lote):
            with conn.transaction():
                for it in itens[ini:ini + lote]:
                    if n == 0:
                        cid, st = criar(conn, it, agora)
                        if st == "existe_outra" and (viva := conn.execute(SQL_EMPRESA_VIVA, (it["cnpj"],)).fetchall()):
                            cid = viva[0][0] if len(viva) == 1 else None  # criada por outra rotina depois da simulação
                        empresa_por_cnpj[it["cnpj"]] = cid
                        cont[{"criada": "empresas_criadas", "ja_criada": "empresas_ja_criadas",
                              "existe_outra": "empresas_cnpj_de_outra"}[st]] += 1
                    elif n == 1:
                        emp = it.get("company_id") or (empresa_por_cnpj.get(it["empresa_cnpj"]) if it.get("empresa_cnpj") else None)
                        cid, st = criar_contato(conn, it, emp, agora)
                        contato_por_chave[it["chave"]] = cid
                        cont[{"criado": "contatos_criados", "ja_criado": "contatos_ja_criados", "existe_outro": "contatos_existe_outro"}[st]] += 1
                    else:
                        ct = it.get("contact_id") or (contato_por_chave.get(it["contato_chave"]) if it.get("contato_chave") else None)
                        emp = it.get("company_id") or (empresa_por_cnpj.get(it["empresa_cnpj"]) if it.get("empresa_cnpj") else None)
                        cont["leads_ligados" if ligar_lead(conn, it, ct, emp, agora) else "leads_sem_mudanca"] += 1
            log(f"ligar-leads: etapa {('empresas', 'contatos', 'leads')[n]} lote {ini // lote + 1} ({min(ini + lote, len(itens))}/{len(itens)})")
    return cont
