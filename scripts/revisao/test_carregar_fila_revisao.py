"""Testes da carga da fila de revisão (montagem dos casos + --aplicar num Postgres DESCARTÁVEL).

Banco: aplica a migration 20261231121500 de verdade sobre um stub mínimo (papéis anon/authenticated/service_role,
auth.uid(), public.user_roles e fn_pode_ver_reprovadas_ic como em produção). Rodar:
  FILA_REVISAO_TEST_DSN=postgresql://postgres:x@localhost:55491/postgres python3 -m unittest scripts/revisao/test_carregar_fila_revisao.py
Sem FILA_REVISAO_TEST_DSN ou sem psycopg a parte de banco é pulada. Nunca aponte para a produção.
"""
import csv
import json
import os
import sys
import tempfile
import unittest
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
import carregar_fila_revisao as C  # noqa: E402

try:
    import psycopg
except ImportError:  # pragma: no cover
    psycopg = None

RAIZ = Path(__file__).resolve().parents[2]
MIGRATION = RAIZ / "supabase/migrations/20261231121500_fila_revisao_casos_duvidosos.sql"
UUID_EMP = "11111111-2222-3333-4444-555555555555"
UUID_CT = "66666666-7777-8888-9999-000000000000"


def gravar(arq: Path, linhas: list[dict]) -> None:
    cols = list(dict.fromkeys(k for ln in linhas for k in ln))
    with arq.open("w", newline="", encoding="utf-8") as f:
        w = csv.DictWriter(f, fieldnames=cols)
        w.writeheader()
        w.writerows(linhas)


def pasta_leads(base: Path) -> Path:
    p = base / "ligar-leads"
    p.mkdir()
    gravar(p / "revisao.csv", [
        {"bitrix_lead_id": "101", "lead_id": UUID_CT, "motivo": "receita: lead de UF onde a empresa não tem estabelecimento",
         "lead_nome": "Ana", "lead_empresa": "Cargill", "lead_emails": "ana@cargill.com", "lead_fones": "", "detalhe": "12345678000190"},
        {"bitrix_lead_id": "102", "lead_id": "", "motivo": "contato novo: mesmo telefone/e-mail em leads com nomes diferentes",
         "lead_nome": "Bia", "lead_empresa": "", "lead_emails": "", "lead_fones": "4499999999", "detalhe": "t:44999999"},
    ])
    base_v = {"lead_nome": "Caio", "lead_empresa": "Acme", "lead_emails": "caio@acme.com.br", "status_lead": "NEW", "prova": "p"}
    gravar(p / "vinculos_propostos.csv", [
        {**base_v, "tipo": "empresa", "bitrix_lead_id": "201", "lead_fones": "449", "proposta": "ligar empresa", "alvo": "Acme",
         "alvo_id_ou_cnpj": UUID_EMP, "fonte": "dominio", "confianca": "media"},
        {**base_v, "tipo": "empresa", "bitrix_lead_id": "202", "lead_fones": "449", "proposta": "criar empresa (Receita)",
         "alvo": "ACME LTDA", "alvo_id_ou_cnpj": "11222333000181", "fonte": "receita_nome", "confianca": "media"},
        {**base_v, "tipo": "contato", "bitrix_lead_id": "203", "lead_fones": "", "proposta": "ligar contato", "alvo": "Caio",
         "alvo_id_ou_cnpj": UUID_CT, "fonte": "email", "confianca": "alta"},
        # seguros: CNPJ e telefone ficam fora da fila
        {**base_v, "tipo": "empresa", "bitrix_lead_id": "204", "lead_fones": "449", "proposta": "ligar empresa", "alvo": "Acme",
         "alvo_id_ou_cnpj": UUID_EMP, "fonte": "cnpj", "confianca": "alta"},
        {**base_v, "tipo": "contato", "bitrix_lead_id": "205", "lead_fones": "449", "proposta": "ligar contato", "alvo": "Caio",
         "alvo_id_ou_cnpj": UUID_CT, "fonte": "telefone", "confianca": "alta"},
    ])
    return p


class Montagem(unittest.TestCase):
    def setUp(self):
        self.tmp = tempfile.TemporaryDirectory()
        self.base = Path(self.tmp.name)

    def tearDown(self):
        self.tmp.cleanup()

    def test_leads_revisao_e_fora_do_filtro(self):
        casos = C.validar(C.montar("ligar-leads", pasta_leads(self.base), None))
        motivos = sorted(c["payload"]["motivo_texto"] for c in casos)
        self.assertEqual(len(casos), 5)
        self.assertIn("Empresa ligada só pelo domínio do e-mail", motivos)
        self.assertIn("Empresa criada só pelo nome (sem CNPJ citado nem telefone)", motivos)
        self.assertIn("Contato só com e-mail (sem telefone)", motivos)
        self.assertTrue(all(c["tipo"] == "lead_bitrix_vinculo" for c in casos))
        dom = next(c for c in casos if c["chave_origem"].startswith("lead:201:"))
        self.assertEqual(dom["payload"]["referencias"], {"company_id": UUID_EMP})
        self.assertEqual(dom["payload"]["proposta"]["Alvo"], "Acme")
        self.assertNotIn("lead:204:", " ".join(c["chave_origem"] for c in casos))

    def test_chave_estavel_e_sem_repeticao(self):
        p = pasta_leads(self.base)
        a = [c["chave_origem"] for c in C.validar(C.montar("ligar-leads", p, None))]
        b = [c["chave_origem"] for c in C.validar(C.montar("ligar-leads", p, None))]
        self.assertEqual(a, b)
        dup = C.validar(C.montar("ligar-leads", p, None) * 2)
        self.assertEqual(len(dup), len(a))

    def test_conversas(self):
        p = self.base / "criar"
        p.mkdir()
        gravar(p / "revisao.csv", [{"grupo": "acme", "nome_citado": "Acme", "motivo": "sem CNPJ na Receita", "contatos": "2",
                                    "n_raizes": "0", "cnpj_candidato": "", "razao_candidata": "", "contact_ids": f"{UUID_CT} x"}])
        gravar(p / "empresas_a_criar.csv", [
            {"acao": "criar", "grupo": "beta", "nome_citado": "Beta", "cnpj": "1", "cnpj_origem": "nome", "razao_social": "BETA LTDA"},
            {"acao": "criar", "grupo": "gama", "nome_citado": "Gama", "cnpj": "2", "cnpj_origem": "telefone"},
        ])
        casos = C.validar(C.montar("criar-empresas", p, None))
        self.assertEqual([c["chave_origem"] for c in casos], ["grupo:acme:revisao:sem_cnpj_na_receita", "grupo:beta:criar:1"])
        self.assertEqual(casos[0]["payload"]["referencias"], {"contact_id": UUID_CT})
        cand = self.base / "candidatos.csv"
        gravar(cand, [
            {"contact_id": UUID_CT, "campo": "empresa", "situacao": "ambigua", "valor_proposto": "Sicoob", "chave": "44999"},
            {"contact_id": "c2", "campo": "empresa", "situacao": "preenche_vazio", "conflito": "", "contato_unico": "sim"},
            {"contact_id": "c3", "campo": "empresa", "situacao": "preenche_vazio", "conflito": "sim", "contato_unico": "sim"},
            {"contact_id": "c4", "campo": "cargo", "situacao": "preenche_vazio", "conflito": "sim"},
        ])
        casos = C.validar(C.montar("candidatos-whaticket", cand, None))
        self.assertEqual([c["chave_origem"] for c in casos], [f"contato:{UUID_CT}:empresa", "contato:c3:empresa"])

    def test_jsonl_valida_tipo(self):
        arq = self.base / "pa.jsonl"
        arq.write_text(json.dumps({"tipo": "pa_nome_padrao", "chave_origem": "co:1", "origem": "pa", "payload": {"titulo": "x"}}) + "\n")
        self.assertEqual(len(C.validar(C.montar("jsonl", arq, None))), 1)
        arq.write_text(json.dumps({"tipo": "PA Nome", "chave_origem": "co:1", "payload": {}}) + "\n")
        with self.assertRaises(ValueError):
            C.validar(C.montar("jsonl", arq, None))

    def test_simulacao_escreve_so_contagens_no_resumo(self):
        saida = self.base / "saida"
        self.assertEqual(C.main(["--fonte", "ligar-leads", "--entrada", str(pasta_leads(self.base)), "--saida", str(saida)]), 0)
        resumo = (saida / "RESUMO.md").read_text(encoding="utf-8")
        self.assertNotIn("ana@cargill.com", resumo)
        self.assertNotIn("Caio", resumo)
        self.assertEqual(oct(saida.stat().st_mode & 0o777), "0o700")
        self.assertEqual(oct((saida / "fila_revisao.sql").stat().st_mode & 0o777), "0o600")
        self.assertIn("ON CONFLICT (tipo, chave_origem) DO NOTHING", (saida / "fila_revisao.sql").read_text(encoding="utf-8"))

    def test_recusa_producao(self):
        os.environ["FILA_REVISAO_DB_URL"] = f"postgresql://u:p@db.{C.REF_PRODUCAO}.supabase.co:5432/postgres"
        try:
            r = C.main(["--fonte", "ligar-leads", "--entrada", str(pasta_leads(self.base)), "--saida", str(self.base / "s"), "--aplicar"])
        finally:
            del os.environ["FILA_REVISAO_DB_URL"]
        self.assertEqual(r, 3)


STUB = """
DO $$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'anon') THEN CREATE ROLE anon NOLOGIN; END IF;
  IF NOT EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'authenticated') THEN CREATE ROLE authenticated NOLOGIN; END IF;
  IF NOT EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'service_role') THEN CREATE ROLE service_role NOLOGIN BYPASSRLS; END IF;
END $$;
CREATE SCHEMA IF NOT EXISTS auth;
CREATE OR REPLACE FUNCTION auth.uid() RETURNS uuid LANGUAGE sql STABLE
  AS $f$ SELECT nullif(current_setting('request.jwt.claim.sub', true), '')::uuid $f$;
GRANT USAGE ON SCHEMA auth TO anon, authenticated, service_role;
GRANT EXECUTE ON FUNCTION auth.uid() TO anon, authenticated, service_role;
GRANT USAGE ON SCHEMA public TO anon, authenticated, service_role;
CREATE TABLE IF NOT EXISTS public.user_roles (user_id uuid, role text);
CREATE OR REPLACE FUNCTION public.fn_pode_ver_reprovadas_ic() RETURNS boolean LANGUAGE sql STABLE SECURITY DEFINER
  SET search_path TO 'public', 'pg_catalog'
  AS $f$ SELECT auth.uid() IS NOT NULL AND EXISTS (SELECT 1 FROM public.user_roles ur WHERE ur.user_id = auth.uid()
         AND ur.role IN ('admin', 'manager', 'inteligencia_comercial')) $f$;
GRANT EXECUTE ON FUNCTION public.fn_pode_ver_reprovadas_ic() TO authenticated;
"""


@unittest.skipUnless(psycopg and os.environ.get("FILA_REVISAO_TEST_DSN"), "sem Postgres descartável (FILA_REVISAO_TEST_DSN)")
class Banco(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.dsn = os.environ["FILA_REVISAO_TEST_DSN"]
        assert C.REF_PRODUCAO not in cls.dsn
        with psycopg.connect(cls.dsn, autocommit=True) as conn:
            if conn.execute("select to_regclass('public.fila_revisao')").fetchone()[0] is None:
                conn.execute(STUB)
                conn.execute(MIGRATION.read_text(encoding="utf-8"))

    def test_aplicar_idempotente_e_sem_exclusao(self):
        with tempfile.TemporaryDirectory() as t:
            base = Path(t)
            os.environ["FILA_REVISAO_DB_URL"] = self.dsn
            try:
                args = ["--fonte", "ligar-leads", "--entrada", str(pasta_leads(base)), "--saida", str(base / "s"), "--aplicar"]
                self.assertEqual(C.main(args), 0)
                with psycopg.connect(self.dsn, autocommit=True) as conn:
                    n1 = conn.execute("select count(*) from public.fila_revisao where tipo = 'lead_bitrix_vinculo'").fetchone()[0]
                    self.assertEqual(C.main(args), 0)
                    n2 = conn.execute("select count(*) from public.fila_revisao where tipo = 'lead_bitrix_vinculo'").fetchone()[0]
                    self.assertEqual(n1, n2)
                    self.assertGreaterEqual(n1, 5)
                    st = conn.execute("select distinct status from public.fila_revisao where tipo = 'lead_bitrix_vinculo'").fetchall()
                    self.assertEqual(st, [("pendente",)])
                    with self.assertRaises(psycopg.errors.InsufficientPrivilege):
                        conn.execute("delete from public.fila_revisao where tipo = 'lead_bitrix_vinculo'")
                    # o mesmo SQL que a simulação escreve também é idempotente
                    conn.execute((base / "s" / "fila_revisao.sql").read_text(encoding="utf-8"))
                    n3 = conn.execute("select count(*) from public.fila_revisao where tipo = 'lead_bitrix_vinculo'").fetchone()[0]
                    self.assertEqual(n1, n3)
            finally:
                del os.environ["FILA_REVISAO_DB_URL"]


if __name__ == "__main__":
    unittest.main()
