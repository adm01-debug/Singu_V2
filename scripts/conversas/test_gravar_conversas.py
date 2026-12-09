"""Testa num Postgres descartável o UPDATE do --aplicar (com as triggers reais de contacts que ele aciona,
copiadas da produção em 08/12/2026) e a consulta do conector do Zapp (schema do Zapp_Web_V2).

Rodar: PGHOST=localhost PGPORT=55440 PGUSER=postgres PGPASSWORD=x python3 -m unittest scripts/conversas/test_gravar_conversas.py
Sem PGHOST ou sem psycopg o teste é pulado.
"""
import os
import sys
import unittest
import uuid
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
from fontes_conversas import FonteZapp  # noqa: E402
from gravar_conversas import aplicar, aplicar_candidatos  # noqa: E402

try:
    import psycopg
except ImportError:  # pragma: no cover
    psycopg = None

FIXTURE_SINGU = r"""
create table companies (id uuid primary key default gen_random_uuid(), deleted_at timestamptz);
create table contacts (id uuid primary key default gen_random_uuid(), user_id uuid, company_id uuid references companies(id),
  first_name text, last_name text, cargo text, role_title text, nome_tratamento varchar, assinatura_contato varchar,
  extra_data jsonb, deleted_at timestamptz);
create table people_intelligence_events (user_id uuid, contact_id uuid, event_type text, field_name text, old_value text,
  new_value text, source text, metadata jsonb);
create or replace function detect_contact_intel_changes() returns trigger language plpgsql as $f$
begin
  if new.role_title is distinct from old.role_title and coalesce(trim(new.role_title), '') <> '' then
    insert into people_intelligence_events (user_id, contact_id, event_type, field_name, old_value, new_value, source, metadata)
    values (new.user_id, new.id, case when old.company_id is not distinct from new.company_id then 'promotion' else 'title_change' end,
            'role_title', old.role_title, new.role_title, 'contacts_trigger', jsonb_build_object('company_id', new.company_id));
  end if;
  if new.company_id is distinct from old.company_id then
    insert into people_intelligence_events (user_id, contact_id, event_type, field_name, old_value, new_value, source, metadata)
    values (new.user_id, new.id, 'company_change', 'company_id', old.company_id::text, new.company_id::text, 'contacts_trigger',
            jsonb_build_object('role_title', new.role_title));
  end if;
  return new;
end $f$;
create trigger trg_detect_contact_intel after update on contacts for each row execute function detect_contact_intel_changes();
create or replace function auto_atualizar_nomes_contato() returns trigger language plpgsql as $f$
declare v_old text; v_new text;
begin
  v_old := nullif(btrim(concat_ws(' ', nullif(btrim(old.first_name), ''), nullif(btrim(old.last_name), ''))), '');
  v_new := nullif(btrim(concat_ws(' ', nullif(btrim(new.first_name), ''), nullif(btrim(new.last_name), ''))), '');
  if new.first_name is distinct from old.first_name or new.last_name is distinct from old.last_name then
    if nullif(btrim(old.nome_tratamento), '') is null or btrim(old.nome_tratamento) = v_old then new.nome_tratamento := v_new; end if;
    if nullif(btrim(old.assinatura_contato), '') is null or btrim(old.assinatura_contato) = v_old then new.assinatura_contato := v_new; end if;
  end if;
  return new;
end $f$;
create trigger tr_contacts_update_nomes before update on contacts for each row execute function auto_atualizar_nomes_contato();
"""

FIXTURE_ZAPP = r"""
create table contacts (id uuid primary key default gen_random_uuid(), phone text not null, email text, name text not null,
  nickname text, surname text, company text, job_title text, contact_type text, deleted_at timestamptz, anonymized_at timestamptz);
create table messages (id uuid primary key default gen_random_uuid(), contact_id uuid references contacts(id), content text not null,
  transcription text, sender text not null, message_type text not null, whatsapp_group_id uuid, is_deleted boolean,
  anonymized_at timestamptz, created_at timestamptz default now());
"""


@unittest.skipUnless(psycopg and os.environ.get("PGHOST"), "sem Postgres de teste (PGHOST) ou psycopg")
class Banco(unittest.TestCase):
    def setUp(self):
        self.banco = f"t_conversas_{uuid.uuid4().hex[:8]}"
        with psycopg.connect(dbname="postgres", autocommit=True) as c:
            c.execute(f"create database {self.banco}")
        self.conn = psycopg.connect(dbname=self.banco, autocommit=True)

    def tearDown(self):
        self.conn.close()
        with psycopg.connect(dbname="postgres", autocommit=True) as c:
            c.execute(f"drop database {self.banco}")

    def test_aplicar_so_vazio(self):
        c = self.conn
        c.execute(FIXTURE_SINGU)
        emp = c.execute("insert into companies default values returning id::text").fetchone()[0]
        outra = c.execute("insert into companies default values returning id::text").fetchone()[0]
        sem_nome = c.execute("""insert into contacts (first_name, last_name, nome_tratamento, cargo, extra_data)
            values ('Sem nome', '', 'Sem nome', null, '{"x": 1}') returning id::text""").fetchone()[0]
        cheio = c.execute("""insert into contacts (first_name, last_name, cargo, company_id)
            values ('Bruno', 'Reis', 'Diretor', %s) returning id::text""", (outra,)).fetchone()[0]
        apagado = c.execute("""insert into contacts (first_name, deleted_at) values ('Sem nome', now()) returning id::text""").fetchone()[0]

        def linha(cid):
            return {"contato_singu": cid, "chave_tipo": "email", "chave": "a@x.com", "aplicavel": {
                "nome": {"valor": "Ana Paula Lima", "tipo": "assinatura", "n": 3, "prova": "Ana Paula Lima"},
                "cargo": {"valor": "Analista de Compras", "tipo": "assinatura", "n": 3, "prova": "Analista de Compras"},
                "empresa": {"valor": emp, "tipo": "dominio", "n": 1, "prova": "e-mail @x.com"}}}

        r = aplicar(c, [linha(sem_nome), linha(cheio), linha(apagado), {**linha(cheio), "contato_singu": "varios"}])
        self.assertEqual(r, {"contatos_alterados": 1, "sem_mudanca": 2})
        fn, ln, cargo, comp, trat, ex = c.execute("""select first_name, last_name, cargo, company_id::text, nome_tratamento, extra_data
            from contacts where id = %s""", (sem_nome,)).fetchone()
        self.assertEqual((fn, ln, cargo, comp, trat), ("Ana", "Paula Lima", "Analista de Compras", emp, "Ana Paula Lima"))
        self.assertEqual(ex["x"], 1)
        self.assertEqual(ex["descoberta_conversas"]["campos"]["empresa"]["tipo"], "dominio")
        self.assertEqual(c.execute("select first_name, cargo, company_id::text from contacts where id = %s", (cheio,)).fetchone(),
                         ("Bruno", "Diretor", outra))  # nada preenchido é sobrescrito
        self.assertEqual(c.execute("select event_type from people_intelligence_events").fetchall(), [("company_change",)])
        r2 = aplicar(c, [linha(sem_nome)])  # 2ª rodada: idempotente
        self.assertEqual(r2, {"contatos_alterados": 0, "sem_mudanca": 1})

    def test_aplicar_media_candidatos(self):
        c = self.conn
        c.execute(FIXTURE_SINGU)
        emp, apagada, outra = (c.execute("insert into companies default values returning id::text").fetchone()[0] for _ in range(3))
        c.execute("update companies set deleted_at = now() where id = %s", (apagada,))
        alvo = c.execute("""insert into contacts (first_name, cargo, extra_data)
            values ('Sem nome', '', '{"descoberta_conversas": {"fonte": "velha"}, "x": 1}') returning id::text""").fetchone()[0]
        cheio = c.execute("insert into contacts (first_name, cargo, company_id) values ('Bruno', 'Diretor', %s) returning id::text",
                          (outra,)).fetchone()[0]
        so_apagada = c.execute("insert into contacts (first_name) values ('Carla') returning id::text").fetchone()[0]

        def ln(cid, campo, valor, conf="média", comp="", aplic="sim", sit="preenche_vazio"):
            return {"contact_id": cid, "chave": "6299990000", "campo": campo, "valor_proposto": valor, "company_id": comp,
                    "confianca": conf, "fontes": "ia_sonnet", "n": "1", "prova": "p", "situacao": sit, "aplicavel_media": aplic}

        linhas = [ln(alvo, "empresa", "Empresa X", comp=emp), ln(alvo, "nome", "Ana Paula Lima", conf="alta"),
                  ln(alvo, "cargo", "Compras", conf="baixa", aplic="nao"),  # baixa: não grava
                  ln(cheio, "empresa", "Outra", comp=emp), ln(cheio, "cargo", "Compras"),  # já preenchidos: não sobrescreve
                  ln(so_apagada, "empresa", "Apagada", comp=apagada),  # empresa apagada: pula
                  ln(so_apagada, "cargo", "", sit="pessoa_fisica", aplic="nao")]
        r = aplicar_candidatos(c, linhas)
        self.assertEqual(r, {"contatos_alterados": 1, "sem_mudanca": 1, "empresa_inexistente": 1})
        fn, ln_, cargo, comp, extra = c.execute("select first_name, last_name, cargo, company_id::text, extra_data from contacts where id = %s",
                                                (alvo,)).fetchone()
        self.assertEqual((fn, ln_, cargo, comp), ("Ana", "Paula Lima", "", emp))
        rastro = extra["descoberta_conversas"]
        self.assertEqual((rastro["campos"]["empresa"]["nivel"], rastro["campos"]["nome"]["nivel"]), ("média", "alta"))
        self.assertEqual((rastro["anterior"], rastro["fonte"], extra["x"]), ({"fonte": "velha"}, "extrator_conversas_ia_whaticket", 1))
        self.assertNotIn("cargo", rastro["campos"])
        self.assertEqual(c.execute("select first_name, cargo, company_id::text from contacts where id = %s", (cheio,)).fetchone(),
                         ("Bruno", "Diretor", outra))
        self.assertIsNone(c.execute("select company_id from contacts where id = %s", (so_apagada,)).fetchone()[0])
        self.assertEqual(c.execute("select event_type, contact_id::text from people_intelligence_events").fetchall(),
                         [("company_change", alvo)])
        self.assertEqual(aplicar_candidatos(c, linhas[:2])["contatos_alterados"], 0)  # 2ª rodada: idempotente

    def test_conector_zapp(self):
        c = self.conn
        c.execute(FIXTURE_ZAPP)
        ct = c.execute("""insert into contacts (phone, name, company, job_title) values ('5562998765432', 'Ana', 'Sicoob Teste', 'Compras')
            returning id""").fetchone()[0]
        grupo = c.execute("insert into contacts (phone, name, contact_type) values ('120363000000', 'Grupo', 'grupo') returning id").fetchone()[0]
        c.execute("insert into messages (contact_id, content, sender, message_type) values (%s, 'aqui é a Ana da Sicoob Teste', 'contact', 'text')", (ct,))
        c.execute("insert into messages (contact_id, content, sender, message_type) values (%s, 'Olá Ana', 'agent', 'text')", (ct,))
        c.execute("insert into messages (contact_id, content, sender, message_type) values (%s, 'oi grupo', 'contact', 'text')", (grupo,))
        url = f"dbname={self.banco}"
        msgs = [x for x in FonteZapp(url).mensagens() if x.pessoas]
        self.assertEqual(len(msgs), 1)  # o contato de grupo (número que não é telefone BR) fica sem chave
        m = msgs[0]
        self.assertEqual((m.pessoas, m.texto, m.nome_perfil, m.texto_atendente),
                         ([("tel", "6298765432")], "aqui é a Ana da Sicoob Teste", "Ana", ["Olá Ana"]))
        self.assertEqual(m.cadastro[0]["empresa"], "Sicoob Teste")
        self.assertEqual(list(FonteZapp("").mensagens()), [])


if __name__ == "__main__":
    unittest.main()
