"""Testa o SQL de gravação do importador num Postgres descartável, com as triggers reais de
telefone do Singu (normalização e sincronia contacts.phone/whatsapp, copiadas da produção em 08/12/2026).

Rodar: PGHOST=localhost PGPORT=55439 PGUSER=postgres PGPASSWORD=x python3 -m unittest scripts/whaticket/test_gravar_whaticket.py
Sem PGHOST ou sem psycopg o teste é pulado.
"""
import os
import sys
import unittest
import uuid
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
from gravar_whaticket import completar_contato, criar_contato  # noqa: E402

try:
    import psycopg
except ImportError:  # pragma: no cover
    psycopg = None

FIXTURE = r"""
create type phone_type as enum ('celular_corporativo','fixo_comercial','celular_pessoal','invalido');
create type data_source as enum ('CRM','WHATSAPP','MANUAL');
create type email_type as enum ('pessoal','corporativo');
create table companies (id uuid primary key default gen_random_uuid());
create table contacts (id uuid primary key default gen_random_uuid(), user_id uuid not null,
  company_id uuid references companies(id), first_name text, last_name text, cargo text,
  phone text, whatsapp text, email text, source data_source, last_interaction_at timestamptz,
  extra_data jsonb, deleted_at timestamptz, relationship_score int default 50);
create table contact_emails (contact_id uuid, email text, is_primary bool, email_type email_type, fonte text);
create table contact_phones (id uuid primary key default gen_random_uuid(),
  contact_id uuid not null references contacts(id) on delete cascade, phone_type phone_type default 'fixo_comercial',
  numero_normalizado varchar not null, is_primary bool default false, is_whatsapp bool default false,
  is_verified bool default false, created_at timestamptz default now(), numero_e164 varchar, fonte varchar,
  contexto varchar, numero varchar not null, unique (contact_id, numero_normalizado));
create or replace function trg_normalizar_telefone_contact() returns trigger language plpgsql as $f$
declare nn text; eh_celular boolean;
begin
  if new.numero is not null and new.numero <> '' then nn := regexp_replace(new.numero, '[^0-9]', '', 'g');
  else nn := regexp_replace(coalesce(new.numero_normalizado, ''), '[^0-9]', '', 'g'); end if;
  if nn = '' then return new; end if;
  if length(nn) >= 12 and left(nn, 2) = '55' then nn := substring(nn from 3); end if;
  if length(nn) < 8 or length(nn) > 13 then raise exception 'Número de telefone inválido'; end if;
  new.numero_normalizado := nn; new.numero_e164 := '+55' || nn;
  eh_celular := (length(nn) = 11 and substring(nn from 3 for 1) = '9');
  if tg_op = 'INSERT' or (tg_op = 'UPDATE' and old.numero is distinct from new.numero) then
    if eh_celular then new.phone_type := 'celular_corporativo'; new.is_whatsapp := true;
    else new.phone_type := 'fixo_comercial'; new.is_whatsapp := coalesce(new.is_whatsapp, false); end if;
  end if;
  return new;
end $f$;
create trigger trg_contact_phones_normalizar before insert or update on contact_phones
  for each row execute function trg_normalizar_telefone_contact();
create or replace function singu_sync_contact_phone() returns trigger language plpgsql as $f$
declare v_contact_id uuid; v_primary_phone text; v_primary_whatsapp text;
begin
  v_contact_id := coalesce(new.contact_id, old.contact_id);
  select numero into v_primary_phone from contact_phones where contact_id = v_contact_id and numero is not null
   order by is_primary desc, is_verified desc, created_at desc limit 1;
  select numero into v_primary_whatsapp from contact_phones where contact_id = v_contact_id and numero is not null
   and is_whatsapp = true order by is_primary desc, created_at desc limit 1;
  update contacts set phone = v_primary_phone, whatsapp = v_primary_whatsapp where id = v_contact_id
   and (coalesce(phone,'') is distinct from coalesce(v_primary_phone,'')
        or coalesce(whatsapp,'') is distinct from coalesce(v_primary_whatsapp,''));
  return coalesce(new, old);
end $f$;
create trigger trg_singu_sync_contact_phone after insert or delete or update on contact_phones
  for each row execute function singu_sync_contact_phone();
"""
DONO = "0b7c504d-b3d9-4144-b6b5-40a57b84feef"


@unittest.skipUnless(psycopg and os.environ.get("PGHOST"), "sem Postgres de teste (PGHOST) ou psycopg")
class GravacaoNoBanco(unittest.TestCase):
    def setUp(self):
        self.banco = f"g3_whaticket_{uuid.uuid4().hex[:8]}"
        with psycopg.connect(dbname="postgres", autocommit=True) as c:
            c.execute(f"create database {self.banco}")
        self.conn = psycopg.connect(dbname=self.banco, autocommit=True)
        self.conn.execute(FIXTURE)
        self.emp = str(self.conn.execute("insert into companies default values returning id").fetchone()[0])

    def tearDown(self):
        self.conn.close()
        with psycopg.connect(dbname="postgres", autocommit=True) as c:
            c.execute(f"drop database {self.banco}")

    def rastro(self, k):
        return {"ids": ["w1"], "chave": k, "grupo": "t", "em": "2026-12-08T13:00:00+00:00"}

    def contato(self, **campos):
        cols = ["user_id", *campos]
        sql = f"insert into contacts ({', '.join(cols)}) values ({', '.join(['%s'] * len(cols))}) returning id"
        return str(self.conn.execute(sql, [DONO, *campos.values()]).fetchone()[0])

    def test_contato_com_telefone_nao_troca_phone_nem_whatsapp(self):
        cid = self.contato(cargo="Gerente")
        self.conn.execute("insert into contact_phones (contact_id, numero) values (%s, '62988887777')", (cid,))
        antes = self.conn.execute("select phone, whatsapp from contacts where id=%s", (cid,)).fetchone()
        r = completar_contato(self.conn, cid, "62991234567", "6291234567", "2025-01-01T00:00:00Z",
                              cargo="Compras", nome="Ana Souza", ultima=None, rastro=self.rastro("6291234567"))
        self.assertTrue(r["telefone"])
        depois = self.conn.execute("select phone, whatsapp, cargo, first_name, extra_data->'importacao_whaticket'->>'chave'"
                                   " from contacts where id=%s", (cid,)).fetchone()
        self.assertEqual(depois[:2], antes)  # telefone novo entra mais antigo: não vira o principal
        self.assertEqual(depois[2:], ("Gerente", "Ana", "6291234567"))  # cargo mantido; nome vazio preenchido

    def test_empresa_so_entra_onde_esta_vazia(self):
        outra = str(self.conn.execute("insert into companies default values returning id").fetchone()[0])
        sem, com = self.contato(), self.contato(company_id=outra)
        for cid in (sem, com):
            completar_contato(self.conn, cid, "62991234567", "6291234567", "2025-01-01T00:00:00Z", cargo=None,
                              nome=None, ultima=None, rastro=self.rastro("6291234567"), company_id=self.emp)
        emp = dict(self.conn.execute("select id::text, company_id::text from contacts").fetchall())
        self.assertEqual((emp[sem], emp[com]), (self.emp, outra))

    def test_contato_sem_telefone_ganha_whatsapp_e_nao_duplica(self):
        cid = self.contato()
        for _ in range(2):
            completar_contato(self.conn, cid, "62991234567", "6291234567", "2025-01-01T00:00:00Z",
                              cargo=None, nome=None, ultima="2026-01-10T00:00:00Z", rastro=self.rastro("6291234567"))
        n, wa, ult = self.conn.execute("""select (select count(*) from contact_phones where contact_id=c.id), whatsapp,
            last_interaction_at::date::text from contacts c where id=%s""", (cid,)).fetchone()
        self.assertEqual((n, wa, ult), (1, "62991234567", "2026-01-10"))

    def test_numero_sem_9_ja_existente_nao_entra_de_novo(self):
        cid = self.contato()
        self.conn.execute("insert into contact_phones (contact_id, numero) values (%s, '556291234567')", (cid,))
        r = completar_contato(self.conn, cid, "62991234567", "6291234567", "2025-01-01T00:00:00Z",
                              cargo=None, nome=None, ultima=None, rastro=self.rastro("6291234567"))
        self.assertFalse(r["telefone"])

    def test_criar_contato_idempotente(self):
        k = "6291234567"
        a = criar_contato(self.conn, DONO, self.emp, "62991234567", k, nome="Ana Paula Souza", cargo=None,
                          ultima=None, rastro=self.rastro(k))
        b = criar_contato(self.conn, DONO, self.emp, "62991234567", k, nome="Ana Paula Souza", cargo=None,
                          ultima=None, rastro=self.rastro(k))
        self.assertIsNotNone(a)
        self.assertIsNone(b)
        linha = self.conn.execute("""select company_id::text, first_name, last_name, source::text, whatsapp,
            (select fonte from contact_phones where contact_id=c.id) from contacts c where id=%s""", (a,)).fetchone()
        self.assertEqual(linha, (self.emp, "Ana", "Paula Souza", "WHATSAPP", "62991234567", "whaticket_2026-02-08"))

    def test_nao_cria_se_numero_ja_e_de_outro_contato(self):
        outro = self.contato()
        self.conn.execute("insert into contact_phones (contact_id, numero) values (%s, '6291234567')", (outro,))
        self.assertIsNone(criar_contato(self.conn, DONO, self.emp, "62991234567", "6291234567", nome="Ana",
                                        cargo=None, ultima=None, rastro=self.rastro("6291234567")))


if __name__ == "__main__":
    unittest.main()
