"""Testes do importador de cadastro do Bitrix.

Funções puras: sempre. SQL de gravação: só com TEST_PG_DSN apontando para um Postgres DESCARTÁVEL
(ex.: docker run --rm -p 55432:5432 -e POSTGRES_PASSWORD=x postgres:17-alpine), nunca produção.
"""
import os
import unittest
from argparse import Namespace
from pathlib import Path

import cadastro_bitrix_plano as P
import cadastro_bitrix_regras as R

CNPJ = "11222333000181"  # válido
CNPJ2 = "11444777000161"  # válido


class Normalizacao(unittest.TestCase):
    def test_telefone_igual_ao_trigger(self):
        self.assertEqual(R.telefone("+55 (47) 98426-0000"), "47984260000")
        self.assertEqual(R.telefone("47 3333-4444"), "4733334444")
        self.assertIsNone(R.telefone("1234"))
        self.assertTrue(R.celular("47984260000"))
        self.assertFalse(R.celular("4733334444"))

    def test_cnpj_cpf(self):
        self.assertTrue(R.cnpj_valido(CNPJ))
        self.assertFalse(R.cnpj_valido("11222333000180"))
        self.assertFalse(R.cnpj_valido("00000000000000"))
        self.assertTrue(R.cpf_valido("52998224725"))
        self.assertFalse(R.cpf_valido("52998224724"))
        self.assertEqual(R.formata_cnpj(CNPJ), "11.222.333/0001-81")

    def test_email_e_generico(self):
        self.assertEqual(R.email(" Ana@Empresa.com.br; "), "ana@empresa.com.br")
        self.assertIsNone(R.email("sem-arroba"))
        self.assertTrue(R.email_generico("compras@x.com"))
        self.assertTrue(R.email_generico("contato2@x.com"))
        self.assertFalse(R.email_generico("ana.silva@x.com"))

    def test_divergencia(self):
        self.assertEqual(R.divergencia("", "X", "razao_social"), "preenche")
        self.assertEqual(R.divergencia("Ação Ltda.", "ACAO LTDA", "razao_social"), "igual")
        self.assertEqual(R.divergencia("11.222.333/0001-81", CNPJ, "cnpj"), "igual")
        self.assertEqual(R.divergencia("11.222.333/0001-81", CNPJ2, "cnpj"), "divergente")
        self.assertEqual(R.divergencia("x", "", "cnpj"), "sem_valor_no_bitrix")


class Classificacao(unittest.TestCase):
    base = {"NAME": "Ana", "LAST_NAME": "Silva", "COMPANY_ID": "10",
            "PHONE": [{"VALUE": "+55 47 98426-0000"}], "EMAIL": [{"VALUE": "ana@x.com"}]}

    def cls(self, **kw):
        flags = {k: kw.pop(k, False) for k in ("interno", "apagado", "removido")}
        return R.classifica_contato({**self.base, **kw}, **flags)

    def test_grupos_contato(self):
        self.assertEqual(self.cls(), "ok")
        self.assertEqual(self.cls(interno=True, apagado=True), "pessoa_interna")
        self.assertEqual(self.cls(apagado=True), "apagado_21_03")
        self.assertEqual(self.cls(NAME="Sem nome", LAST_NAME=""), "sem_nome")
        self.assertEqual(self.cls(PHONE=[], EMAIL=[{"VALUE": "x"}]), "sem_email_e_telefone")
        self.assertEqual(self.cls(PHONE=[], EMAIL=[{"VALUE": "compras@x.com"}]), "so_email_generico")
        self.assertEqual(self.cls(COMPANY_ID="0"), "sem_empresa")

    def test_grupos_empresa(self):
        self.assertEqual(R.classifica_empresa("ACME", CNPJ, removida=False), "ok")
        self.assertEqual(R.classifica_empresa("ACME", "123", removida=False), "cnpj_invalido")
        self.assertEqual(R.classifica_empresa("ACME", "", removida=False), "sem_cnpj")
        self.assertEqual(R.classifica_empresa("", CNPJ, removida=False), "sem_nome")
        self.assertEqual(R.classifica_empresa("ACME", CNPJ, removida=True), "removida_no_singu")

    def test_cnpj_requisito_antes_do_card(self):
        reqs = [{"ID": "2", "ACTIVE": "N", "RQ_CNPJ": CNPJ2}, {"ID": "1", "ACTIVE": "Y", "RQ_CNPJ": "123"}]
        self.assertEqual(R.requisito_principal(reqs)["ID"], "1")
        self.assertEqual(R.cnpj_da_empresa({"UF": CNPJ}, reqs, ("UF",)), (CNPJ2, "requisito"))
        self.assertEqual(R.cnpj_da_empresa({"UF": CNPJ}, [], ("UF",)), (CNPJ, "campo_uf"))

    def test_resolve_duplicata(self):
        self.assertEqual(R.resolve_duplicata(set(), {}), ("criar", None))
        self.assertEqual(R.resolve_duplicata({"a"}, {"a": None}), ("vincular", "a"))
        self.assertEqual(R.resolve_duplicata({"a"}, {"a": 7}), ("duplicata_bitrix", "a"))
        self.assertEqual(R.resolve_duplicata({"novo:9"}, {"novo:9": 9}), ("duplicata_bitrix", "novo:9"))
        self.assertEqual(R.resolve_duplicata({"a", "b"}, {}), ("ambiguo", None))


def singu(**kw):
    s = {"cols": {"importacao_bitrix", "bitrix_requisite_id"}, "emp": [], "con": [], "con_email": [],
         "con_fone": [], "users": {5: (True, "Vend")}, "removidos": {"contacts": set(), "companies": set()}}
    s.update(kw)
    return s


ARGS = Namespace(grupos_contato=["ok"], grupos_empresa=["ok"], carteira="nenhuma", data_migracao="2026-02-04")


class Planejamento(unittest.TestCase):
    def test_empresa_vincula_por_cnpj_cria_e_preenche_requisito(self):
        s = singu(emp=[("s1", None, False, "11.222.333/0001-81", None, None, None, True, True, None, None, None),
                       ("s2", 20, False, None, None, None, "Razão", False, False, None, None, "Fantasia")])
        emps = [{"ID": "10", "TITLE": "A", "DATE_CREATE": "2025-01-01T00:00:00-03:00"},
                {"ID": "11", "TITLE": "B", "COMPANY_TYPE": "SUPPLIER"},
                {"ID": "12", "TITLE": "C"},
                {"ID": "20", "TITLE": "D", "UF_CRM_1759105742247": "Outra fantasia",
                 "UF_CRM_1758761824": "999"}]
        reqs = {10: [{"ID": "100", "RQ_CNPJ": CNPJ}], 11: [{"ID": "101", "RQ_CNPJ": CNPJ2}],
                20: [{"ID": "200", "ACTIVE": "Y", "RQ_CNPJ": CNPJ2, "RQ_COMPANY_NAME": "Outra",
                      "RQ_STATE_REG": "123"}]}
        p = P.Plano()
        mapa = P.planejar_empresas(p, emps, reqs, s, ARGS)
        self.assertEqual(p.emp_vincular, [("s1", 10)])
        self.assertEqual([e["bitrix_company_id"] for e in p.emp_criar], [11])  # 12 sem CNPJ fica fora
        self.assertTrue(p.emp_criar[0]["is_supplier"] and not p.emp_criar[0]["is_customer"])
        self.assertEqual(mapa, {20: "s2", 10: "s1"})
        preench = {sid: campos for sid, _, campos in p.emp_preencher}
        self.assertNotIn("cnpj", preench["s2"])  # a empresa 11, criada agora, já tem esse CNPJ
        self.assertIn(("empresa", "s2", 20, "cnpj", "não preenche: CNPJ já em outra empresa"), p.acoes)
        self.assertEqual(preench["s2"]["inscricao_estadual"], "123")
        self.assertNotIn("razao_social", preench["s2"])  # divergente: não grava
        self.assertIn(("empresa", "s2", 20, "razao_social", "divergente"), p.acoes)
        self.assertEqual(preench["s1"]["bitrix_created_at"], "2025-01-01T00:00:00-03:00")
        self.assertNotIn("nome_fantasia", preench["s2"])  # card diverge do Singu: não grava
        self.assertIn(("empresa", "s2", 20, "nome_fantasia", "divergente"), p.acoes)

    def test_cnpj_vazio_so_e_preenchido_se_nenhuma_outra_ficha_tem(self):
        s = singu(emp=[("dona", None, False, "11.222.333/0001-81", None, None, None, False, False, None, None, None),
                       ("rep", 20, False, None, None, None, None, False, False, None, None, None),
                       ("livre", 21, False, None, None, None, None, False, False, None, None, None),
                       ("depois", 22, False, None, None, None, None, False, False, None, None, None)])
        reqs = {20: [{"ID": "1", "RQ_CNPJ": CNPJ}], 21: [{"ID": "2", "RQ_CNPJ": CNPJ2}], 22: [{"ID": "3", "RQ_CNPJ": CNPJ2}]}
        p = P.Plano()
        P.planejar_empresas(p, [{"ID": str(i)} for i in (20, 21, 22)], reqs, s, ARGS)
        self.assertEqual({sid: c["cnpj"] for sid, _, c in p.emp_preencher if "cnpj" in c}, {"livre": "11.444.777/0001-61"})
        self.assertNotIn("cnpj_base", next((c for sid, _, c in p.emp_preencher if sid == "rep"), {}))

    def test_valor_fiscal_cai_para_o_card(self):
        e = {"UF_CRM_1755645262242": "123", "UF_CRM_1755634856800": CNPJ}
        self.assertEqual(P.valor_fiscal(e, {"RQ_CNPJ": ""}, "cnpj", "RQ_CNPJ", "cnpj"),
                         ("11.222.333/0001-81", "campo_uf"))
        self.assertEqual(P.valor_fiscal({}, {"RQ_STATE_REG": "1"}, "inscricao_estadual", "RQ_STATE_REG", "ie"),
                         ("1", "requisito"))

    def test_contatos_dedupe_apagados_e_internos(self):
        s = singu(con=[("c1", None, False, None, "ana@x.com", None, None, True),
                       ("c2", 50, False, None, None, None, None, True),
                       ("c3", None, False, None, None, None, None, False)],
                  con_fone=[("c2", "4733334444")])
        mk = lambda i, **kw: {"ID": str(i), "NAME": f"N{i}", "COMPANY_ID": "20",  # noqa: E731
                              "PHONE": [{"VALUE": f"4799999{i:04d}"}], **kw}
        cons = [mk(1, EMAIL=[{"VALUE": "ana@x.com"}]),       # vincula em c1
                mk(2), mk(3, PHONE=[{"VALUE": "47 98888-0000"}]),   # cria (2) e cria (3)
                mk(4, PHONE=[{"VALUE": "47 98888-0000"}]),          # bate no novo 3: não cria
                mk(5, PHONE=[{"VALUE": "4733334444"}]),             # só fixo: ambíguo
                mk(6, UF_CRM_1759251627262="1"),                    # pessoa interna
                mk(7), mk(8), {"ID": "50", "DATE_CREATE": "2024-01-01"}]
        p = P.Plano()
        P.planejar_contatos(p, cons, {}, s, {20: "e20"}, {7, 8}, {7: "c3"}, ARGS)
        self.assertEqual([(a, b["bitrix_id"], t) for a, b, t in p.con_vincular],
                         [("c1", 1, "duplicata"), ("c3", 7, "sobrevivente")])
        self.assertEqual(p.con_vincular[0][1]["emails"], [])  # vínculo por duplicata: só o id
        self.assertEqual([c["bitrix_id"] for c in p.con_criar], [2, 3])
        self.assertIsNone(p.con_criar[0]["assigned_by_id"])
        acoes = {(b, a) for _, _, b, _, a in p.acoes}
        self.assertIn((4, "não cria: já existe com outro id do Bitrix"), acoes)
        self.assertIn((5, "não cria: só o telefone fixo bate"), acoes)
        self.assertIn((6, "fora (pessoa interna)"), acoes)
        self.assertIn((8, "não recria"), acoes)
        self.assertEqual(p.con_datas, [("c2", "2024-01-01")])

    def test_apagados_do_backup_sql_e_json(self):
        d = Path(os.environ.get("TMPDIR", "/tmp")) / "teste_apagados"
        d.mkdir(exist_ok=True)
        (d / "a.json").write_text('[{"bitrix_id": 7, "duplicate_of": "c3"}, {"bitrix_id": null}]')
        (d / "b.sql").write_text("INSERT INTO x VALUES ('11111111-1111-1111-1111-111111111111', null, 9, 'a'), "
                                 "('22222222-2222-2222-2222-222222222222', '33333333-3333-3333-3333-333333333333', "
                                 "'10', 'b');")
        self.assertEqual(P.ler_apagados([d / "a.json", d / "b.sql"]), ({7, 9, 10}, {7: "c3"}))


@unittest.skipUnless(os.environ.get("TEST_PG_DSN"), "SQL só com TEST_PG_DSN (Postgres descartável)")
class GravacaoSQL(unittest.TestCase):
    DDL = """
    drop table if exists contact_phones, contact_emails, contacts, customers, company_phones, company_emails, companies;
    create table companies (id uuid primary key default gen_random_uuid(), bitrix_company_id int unique,
      nome_crm text not null, razao_social text, nome_fantasia text, cnpj text, cnpj_base varchar,
      inscricao_estadual text, inscricao_municipal text, website text, is_customer bool default false,
      is_supplier bool default false, is_carrier bool default false, bitrix_created_at timestamptz,
      bitrix_updated_at timestamptz, deleted_at timestamptz);
    create table company_emails (id uuid primary key default gen_random_uuid(), company_id uuid not null,
      email varchar not null, is_primary bool, fonte varchar);
    create unique index on company_emails (company_id, lower(email));
    create table company_phones (id uuid primary key default gen_random_uuid(), company_id uuid not null,
      numero varchar not null, numero_normalizado varchar not null, is_primary bool, fonte varchar,
      unique (company_id, numero_normalizado));
    create table customers (id uuid primary key default gen_random_uuid(), company_id uuid unique not null,
      vendedor_id int, vendedor_nome text, data_entrada_carteira date, origem_cadastro text);
    create table contacts (id uuid primary key default gen_random_uuid(), user_id uuid not null,
      bitrix_contact_id int, first_name text, last_name text, company_id uuid references companies(id),
      assigned_by_id int, bitrix_created_at timestamptz, extra_data jsonb, deleted_at timestamptz);
    create table contact_emails (id uuid primary key default gen_random_uuid(), contact_id uuid not null,
      email varchar not null, is_primary bool, fonte varchar);
    create unique index on contact_emails (contact_id, lower(email));
    create table contact_phones (id uuid primary key default gen_random_uuid(), contact_id uuid not null,
      numero varchar not null, numero_normalizado varchar not null, is_primary bool, fonte varchar,
      unique (contact_id, numero_normalizado));
    """

    @classmethod
    def setUpClass(cls):
        import psycopg
        cls.conn = psycopg.connect(os.environ["TEST_PG_DSN"], autocommit=True)
        cls.conn.execute(cls.DDL)
        mig = Path(__file__).parents[2] / "supabase/migrations/20261208150200_companies_vinculo_bitrix_cadastro.sql"
        cls.conn.execute(mig.read_text())
        cls.conn.execute(mig.read_text())  # idempotente

    def test_fluxo_completo_idempotente(self):
        import cadastro_bitrix_gravacao as G
        c = self.conn
        e = {"bitrix_company_id": 10, "nome_crm": "ACME", "cnpj": "11.222.333/0001-81", "is_customer": True,
             "bitrix_requisite_id": 100, "emails": ["a@acme.com", "A@acme.com"], "fones": ["4733334444"]}
        for _ in range(2):
            G.criar_empresa(c, e, {"em": "t"}, (5, "Vend"))
        self.assertEqual(c.execute("select count(*) from companies").fetchone()[0], 1)
        self.assertEqual(c.execute("select count(*), max(vendedor_id) from customers").fetchone(), (1, 5))
        self.assertEqual(c.execute("select count(*) from company_emails").fetchone()[0], 1)
        old = c.execute("insert into companies (nome_crm, razao_social) values ('Velha', 'Mantida') "
                        "returning id::text").fetchone()[0]
        self.assertTrue(G.vincular_empresa(c, old, 11, {"em": "t"}))
        self.assertFalse(G.vincular_empresa(c, old, 11, {"em": "t"}))
        G.preencher_empresa(c, old, {"razao_social": "Nova", "inscricao_estadual": "123",
                                     "bitrix_created_at": "2024-01-01T00:00:00-03:00"}, {"em": "t"})
        r = c.execute("select razao_social, inscricao_estadual, bitrix_created_at is not null, "
                      "importacao_bitrix ? 'vinculo', importacao_bitrix ? 'requisitos' "
                      "from companies where id = %s", (old,)).fetchone()
        self.assertEqual(r, ("Mantida", "123", True, True, True))
        uid = "0b7c504d-b3d9-4144-b6b5-40a57b84feef"
        ct = {"bitrix_id": 7, "first_name": "Ana", "last_name": "", "company_bitrix_id": 10,
              "emails": ["ana@acme.com"], "fones": ["47984260000"], "bitrix_created_at": "2024-02-02"}
        self.assertIsNotNone(G.criar_contato(c, ct, uid, {"acao": "criado"}))
        self.assertIsNone(G.criar_contato(c, ct, uid, {"acao": "criado"}))
        r = c.execute("select count(*), max(last_name), bool_and(company_id is not null) "
                      "from contacts where bitrix_contact_id = 7").fetchone()
        self.assertEqual(r, (1, None, True))
        sob = c.execute("insert into contacts (user_id, extra_data) values (%s, '\"escalar\"') returning id::text",
                        (uid,)).fetchone()[0]
        ct2 = {**ct, "bitrix_id": 8, "emails": ["b@acme.com"], "fones": [], "bitrix_created_at": None}
        self.assertTrue(G.vincular_contato(c, sob, ct2, {"acao": "vinculo"}))
        self.assertFalse(G.vincular_contato(c, sob, ct2, {"acao": "vinculo"}))
        r = c.execute("select extra_data->>'valor_anterior', extra_data ? 'importacao_bitrix_cadastro', "
                      "(select count(*) from contact_emails where contact_id = contacts.id) "
                      "from contacts where id = %s", (sob,)).fetchone()
        self.assertEqual(r, ("escalar", True, 1))
        self.assertTrue(G.data_contato(c, sob, "2020-01-01"))
        self.assertFalse(G.data_contato(c, sob, "2021-01-01"))


if __name__ == "__main__":
    unittest.main()
