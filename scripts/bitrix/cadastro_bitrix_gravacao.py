"""SQL de gravação do importador de cadastro do Bitrix (usado só com --aplicar).

Toda escrita é idempotente (chave = id do Bitrix) e só preenche vazio:
- empresa nova: INSERT ... ON CONFLICT (bitrix_company_id) DO NOTHING;
- contato novo: INSERT ... WHERE NOT EXISTS (mesmo bitrix_contact_id), pois a coluna não é única;
- vínculo: UPDATE ... WHERE bitrix_*_id IS NULL AND o id do Bitrix ainda não está em outro registro;
- campos: CASE WHEN vazio THEN novo ELSE atual END (nada é sobrescrito);
- e-mails/telefones: ON CONFLICT DO NOTHING (índices únicos por registro + e-mail/telefone normalizado).
Rastro: companies.importacao_bitrix (migration 20261208150200) e contacts.extra_data.importacao_bitrix_cadastro.
"""
from __future__ import annotations

from psycopg.types.json import Jsonb

CHAVE_RASTRO_CONTATO = "importacao_bitrix_cadastro"
# extra_data/importacao_bitrix como objeto: se por acaso for escalar, o valor antigo é preservado numa chave.
_OBJ = ("(case when jsonb_typeof({c}) = 'object' then {c} when {c} is null then '{{}}'::jsonb "
        "else jsonb_build_object('valor_anterior', {c}) end)")
RASTRO_EMPRESA = "importacao_bitrix = " + _OBJ.format(c="importacao_bitrix") + " || jsonb_build_object(%s::text, %s::jsonb)"
RASTRO_CONTATO = "extra_data = " + _OBJ.format(c="extra_data") + " || jsonb_build_object(%s::text, %s::jsonb)"


def _so_vazio(col: str) -> str:
    return f"{col} = case when nullif(btrim({col}::text), '') is null then %s else {col} end"


def _emails(conn, tabela: str, fk: str, rid, emails: list[str], primeiro: bool) -> int:
    n = 0
    for i, e in enumerate(emails):
        cur = conn.execute(f"insert into public.{tabela} ({fk}, email, is_primary, fonte) values (%s, %s, %s, 'bitrix') "
                           "on conflict do nothing", (rid, e, primeiro and i == 0))
        n += cur.rowcount
    return n


def _fones(conn, tabela: str, fk: str, rid, fones: list[str], primeiro: bool) -> int:
    n = 0
    for i, f in enumerate(fones):
        cur = conn.execute(f"insert into public.{tabela} ({fk}, numero, numero_normalizado, is_primary, fonte) "
                           "values (%s, %s, %s, %s, 'bitrix') on conflict do nothing", (rid, f, f, primeiro and i == 0))
        n += cur.rowcount
    return n


def criar_empresa(conn, e: dict, rastro: dict, vendedor: tuple[int, str] | None) -> str | None:
    cols = ["bitrix_company_id", "nome_crm", "razao_social", "nome_fantasia", "cnpj", "cnpj_base",
            "inscricao_estadual", "inscricao_municipal", "website", "is_customer", "is_supplier", "is_carrier",
            "bitrix_created_at", "bitrix_updated_at", "bitrix_requisite_id"]
    vals = [e.get(c) for c in cols]
    r = conn.execute(
        f"insert into public.companies ({', '.join(cols)}, importacao_bitrix) "
        f"values ({', '.join(['%s'] * len(cols))}, jsonb_build_object('cadastro', %s::jsonb)) "
        "on conflict (bitrix_company_id) do nothing returning id::text", (*vals, Jsonb(rastro))).fetchone()
    if not r:
        return None
    _emails(conn, "company_emails", "company_id", r[0], e.get("emails", []), True)
    _fones(conn, "company_phones", "company_id", r[0], e.get("fones", []), True)
    if vendedor:
        conn.execute("insert into public.customers (company_id, vendedor_id, vendedor_nome, data_entrada_carteira, "
                     "origem_cadastro) values (%s, %s, %s, current_date, 'IMPORTACAO_BITRIX') "
                     "on conflict (company_id) do nothing", (r[0], vendedor[0], vendedor[1]))
    return r[0]


def vincular_empresa(conn, cid: str, bid: int, rastro: dict) -> bool:
    cur = conn.execute(
        f"update public.companies set bitrix_company_id = %s, {RASTRO_EMPRESA} "
        "where id = %s and bitrix_company_id is null "
        "and not exists (select 1 from public.companies o where o.bitrix_company_id = %s)",
        (bid, "vinculo", Jsonb(rastro), cid, bid))
    return cur.rowcount == 1


def preencher_empresa(conn, cid: str, campos: dict, rastro: dict) -> bool:
    """Campos de texto e bitrix_requisite_id/datas: só onde está vazio."""
    sets, vals = [], []
    for col, v in campos.items():
        if col in ("bitrix_requisite_id", "bitrix_created_at", "bitrix_updated_at"):
            sets.append(f"{col} = coalesce({col}, %s)")
        else:
            sets.append(_so_vazio(col))
        vals.append(v)
    chave = "requisitos" if any(c not in ("bitrix_created_at", "bitrix_updated_at") for c in campos) else "datas"
    sets.append(RASTRO_EMPRESA)
    cur = conn.execute(f"update public.companies set {', '.join(sets)} where id = %s",
                       (*vals, chave, Jsonb(rastro), cid))
    return cur.rowcount == 1


def criar_contato(conn, c: dict, user_id: str, rastro: dict) -> str | None:
    r = conn.execute(
        "insert into public.contacts (user_id, bitrix_contact_id, first_name, last_name, company_id, assigned_by_id, "
        "bitrix_created_at, extra_data) "
        "select %s, %s, nullif(%s, ''), nullif(%s, ''), "
        "(select id from public.companies where bitrix_company_id = %s and deleted_at is null), %s, %s, "
        "jsonb_build_object(%s::text, %s::jsonb) "
        "where not exists (select 1 from public.contacts o where o.bitrix_contact_id = %s) returning id::text",
        (user_id, c["bitrix_id"], c["first_name"], c["last_name"], c.get("company_bitrix_id"),
         c.get("assigned_by_id"), c.get("bitrix_created_at"), CHAVE_RASTRO_CONTATO, Jsonb(rastro),
         c["bitrix_id"])).fetchone()
    if not r:
        return None
    _emails(conn, "contact_emails", "contact_id", r[0], c.get("emails", []), True)
    _fones(conn, "contact_phones", "contact_id", r[0], c.get("fones", []), True)
    return r[0]


def vincular_contato(conn, cid: str, c: dict, rastro: dict) -> bool:
    cur = conn.execute(
        f"update public.contacts set bitrix_contact_id = %s, bitrix_created_at = coalesce(bitrix_created_at, %s), "
        f"{RASTRO_CONTATO} where id = %s and bitrix_contact_id is null and deleted_at is null "
        "and not exists (select 1 from public.contacts o where o.bitrix_contact_id = %s)",
        (c["bitrix_id"], c.get("bitrix_created_at"), CHAVE_RASTRO_CONTATO, Jsonb(rastro), cid, c["bitrix_id"]))
    if cur.rowcount != 1:
        return False
    _emails(conn, "contact_emails", "contact_id", cid, c.get("emails", []), False)
    _fones(conn, "contact_phones", "contact_id", cid, c.get("fones", []), False)
    return True


def data_contato(conn, cid: str, criado_em: str) -> bool:
    cur = conn.execute("update public.contacts set bitrix_created_at = %s where id = %s and bitrix_created_at is null",
                       (criado_em, cid))
    return cur.rowcount == 1
