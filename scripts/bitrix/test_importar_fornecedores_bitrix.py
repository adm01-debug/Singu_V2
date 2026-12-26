"""Testes da carga única de fornecedores do Bitrix. Dados inventados.

A parte de gravação só roda com PG_TESTE_URL apontando para um banco descartável com as migrations do repositório
(pg-descartavel + os passos de scripts/ci/banco-descartavel.sh). Nunca aponte para produção.
"""
import json
import os
import subprocess
import sys
import tempfile
import unittest
import uuid
from collections import Counter, defaultdict
from pathlib import Path

import importar_fornecedores_bitrix as F

URL = os.environ.get("PG_TESTE_URL")
CAT = F.UF["categoria"]
ROT = {CAT: {"1": "FORNECEDOR - REVENDA", "2": "TRANSPORTADORA", "3": "FORNECEDOR - GRAVAÇÃO", "4": "CONCORRENTE", "5": "FORNECEDOR - SUPRIMENTO"}}
A, B, C, D = "11222333000181", "11444777000161", "19131243000197", "33000167000101"  # CNPJs válidos de exemplo


def item(i, nome, cat=1, cnpj="", fone="", email="", site="", **uf):
    fm = [{"typeId": t, "value": v} for t, v in (("PHONE", fone), ("EMAIL", email), ("WEB", site)) if v]
    return {"id": i, "title": nome, "fm": fm, CAT: cat, F.UF["cnpj"]: cnpj, "createdTime": "2026-01-02T10:00:00+03:00",
            "updatedTime": "2026-01-03T10:00:00+03:00", **{F.UF[k]: v for k, v in uf.items()}}


def singu(**empresas):
    s = {"emp": {}, "ix": defaultdict(lambda: defaultdict(set)), "bitrix": {}, "fone_ct": set(), "email_ct": set(), "con_bitrix": set()}
    for i, e in empresas.items():
        s["emp"][i] = {"bitrix": None, "nome": e.get("nome", ""), "cnpj": e.get("cnpj", ""), "cliente": True, "fornecedor": False, "transportadora": False}
        for tipo, v in (("cnpj", e.get("cnpj")), ("nome", F.chave_nome(e.get("nome"))), ("telefone", F.chave_fone(e.get("fone"))), ("email/site", e.get("dominio"))):
            if v:
                s["ix"][tipo][v].add(i)
    return s


def decide(x, s, na_lista=None):
    return F.decidir(F.ficha(x, ROT), s, na_lista or Counter())


class Leitura(unittest.TestCase):
    def test_nome_sem_cidade_nem_termo_generico(self):
        self.assertEqual(F.chave_nome("ACME BRINDES - SÃO PAULO/SP"), "acme")
        self.assertEqual(F.chave_nome("Transportes Ltda"), "")

    def test_telefone_com_e_sem_nono_digito_e_igual(self):
        self.assertEqual(F.chave_fone("+55 11 98765-4321"), F.chave_fone("(11) 8765-4321"))

    def test_endereco_separado_por_dois_espacos(self):
        e = F.endereco({F.UF["endereco"]: "Rua das Flores  575  Jardim Sul  São Carlos  SP  13570-460"})
        self.assertEqual(e, {"logradouro": "Rua das Flores", "numero": "575", "bairro": "Jardim Sul", "cidade": "São Carlos", "estado": "SP", "cep": "13570460"})

    def test_endereco_sem_formato_fica_inteiro(self):
        self.assertEqual(F.endereco({F.UF["endereco"]: "Rua das Flores, 575 - Centro"}), {"logradouro": "Rua das Flores, 575 - Centro"})

    def test_cnpj_que_perdeu_o_zero_da_frente(self):
        self.assertEqual(F.ficha(item(1, "X", cnpj="191"), ROT)["cnpj"], "")
        self.assertEqual(len(F.ficha(item(1, "X", cnpj="0" + A), ROT)["cnpj"]), 0)


class Decisao(unittest.TestCase):
    def test_nova_so_com_cnpj_valido(self):
        self.assertEqual(decide(item(1, "Acme", cnpj=A), singu())[0], "criar")
        self.assertEqual(decide(item(1, "Acme"), singu())[::3], ("revisar", "Fornecedor sem CNPJ"))
        self.assertEqual(decide(item(1, "Acme", cnpj="11222333000180"), singu())[::3], ("revisar", "CNPJ inválido no Bitrix"))

    def test_mesmo_cnpj_liga(self):
        self.assertEqual(decide(item(1, "Outro nome", cnpj=A), singu(e1={"nome": "Acme", "cnpj": A}))[:2], ("ligar", "e1"))

    def test_nome_e_telefone_ligam_mas_um_sinal_so_vai_para_revisao(self):
        s = singu(e1={"nome": "Acme", "fone": "11987654321"})
        self.assertEqual(decide(item(1, "ACME", fone="11987654321"), s)[:2], ("ligar", "e1"))
        self.assertEqual(decide(item(1, "ACME"), s)[0], "revisar")

    def test_email_e_site_do_mesmo_dominio_sao_um_sinal(self):
        s = singu(e1={"nome": "Nada a ver", "dominio": "acme.com.br"})
        self.assertEqual(decide(item(1, "Zeta", email="a@acme.com.br", site="https://acme.com.br"), s)[0], "revisar")

    def test_cnpj_diferente_nunca_liga(self):
        s = singu(e1={"nome": "Acme", "fone": "11987654321", "cnpj": B})
        self.assertEqual(decide(item(1, "ACME", cnpj=A, fone="11987654321"), s)[0], "revisar")

    def test_unidade_de_outra_cidade_nao_liga_pelo_nome(self):
        s = singu(e1={"nome": "Viação Acme", "fone": "11987654321"})
        self.assertEqual(decide(item(1, "VIAÇÃO ACME - UBÁ/MG", cat=2, fone="11987654321"), s)[0], "revisar")

    def test_concorrente_sem_tipo_e_repetido_vao_para_revisao(self):
        self.assertEqual(decide(item(1, "Acme", cat=4, cnpj=A), singu())[0], "revisar")
        self.assertEqual(decide(item(1, "Acme", cat=0, cnpj=A), singu(e1={"nome": "Acme", "cnpj": A}))[0], "revisar")
        self.assertEqual(decide(item(1, "Acme", cnpj=A), singu(), Counter({A: 2}))[0], "revisar")

    def test_ja_importado_nao_repete(self):
        s = singu(); s["bitrix"][1] = "e9"
        self.assertEqual(decide(item(1, "Acme", cnpj=A), s)[:2], ("feito", "e9"))


@unittest.skipUnless(URL, "defina PG_TESTE_URL (banco descartável com as migrations)")
class Gravacao(unittest.TestCase):
    def setUp(self):
        import psycopg
        self.assertNotIn(F.REF_PRODUCAO, URL)
        self.c = psycopg.connect(URL, autocommit=True)
        self.c.execute("insert into public.config_regras_negocio (chave, valor) values ('DOMINIOS_SIGNUP_PERMITIDOS', 'exemplo.invalid') "
                       "on conflict (chave) do update set valor = 'exemplo.invalid'")
        self.c.execute("insert into auth.users (id, email) values (%s, 'importacao@exemplo.invalid') on conflict (id) do nothing", (F.USER_ID_IMPORTACAO,))
        self.b = uuid.uuid4().int % 10**8 * 10 + 10**9  # ids do Bitrix só deste teste
        self.addCleanup(self.c.close)
        for cnpj in (A, B, C, D):  # a trava de CNPJ vale também entre testes
            self.c.execute("update public.companies set deleted_at = now() where regexp_replace(cnpj, '\\D', '', 'g') = %s and deleted_at is null", (cnpj,))
        self.d = Path(tempfile.mkdtemp())
        (self.d / "rotulos.json").write_text(json.dumps(ROT))

    def carga(self, itens, contatos=(), *extra):
        (self.d / "outras_categorias.empresas.jsonl").write_text("".join(json.dumps(x) + "\n" for x in itens))
        (self.d / "outras_categorias.contatos.jsonl").write_text("".join(json.dumps(x) + "\n" for x in contatos))
        r = subprocess.run([sys.executable, "-s", F.__file__, "--fonte", str(self.d), "--saida", str(self.d / "s"), *extra],
                           env={**os.environ, "SINGU_DB_URL": URL}, capture_output=True, text=True)
        self.assertEqual(r.returncode, 0, r.stderr)
        return r.stdout

    def q(self, sql, *a):
        return self.c.execute(sql, a).fetchall()

    def papeis(self, emp):
        return {(p, s) for p, s in self.q("select papel, subtipo from public.company_roles where company_id = %s and encerrado_em is null", emp)}

    def cliente(self, nome, cnpj):
        return self.q("insert into public.companies (nome_crm, cnpj, is_customer) values (%s, %s, true) returning id", nome, F.R.formata_cnpj(cnpj))[0][0]

    def test_cria_com_papel_certo_e_repetir_nao_muda_nada(self):
        itens = [item(self.b, "Acme Bolsas", 1, A, "11987650001", "vendas@acmebolsas.com.br", instagram=["https://www.instagram.com/acmebolsas/"],
                      endereco="Rua X  5  Centro  São Paulo  SP  01001-000"),
                 item(self.b + 1, "Grava Bem", 3, B), item(self.b + 2, "Leva Já", 2, C), item(self.b + 3, "Sem Documento", 1)]
        contatos = [{"id": self.b + 9, "name": "Maria", "companyIds": [self.b], "fm": [{"typeId": "PHONE", "value": f"119{self.b % 10**8:08d}"}], "createdTime": "2026-01-02T10:00:00+03:00"}]
        self.carga(itens, contatos)
        self.assertEqual(self.q("select count(*) from public.companies where bitrix_company_id between %s and %s", self.b, self.b + 9)[0][0], 0, "simulação não grava")
        self.carga(itens, contatos, "--aplicar")
        e = {b: i for b, i in self.q("select bitrix_company_id, id from public.companies where bitrix_company_id between %s and %s and deleted_at is null", self.b, self.b + 9)}
        self.assertEqual(set(e), {self.b, self.b + 1, self.b + 2})
        self.assertEqual([self.papeis(e[self.b + n]) for n in range(3)], [{("fornecedor", "revenda")}, {("prestador", None)}, {("transportadora", None)}])
        self.assertEqual(self.q("select is_customer, is_supplier, is_carrier from public.companies where id = %s", e[self.b + 1])[0], (False, True, False))
        self.assertEqual(self.q("select categoria, tipo_fornecedor from public.suppliers where company_id = %s", e[self.b + 1])[0], ("Gravação", "prestador de serviço"))
        self.assertEqual(self.q("select cidade, estado from public.company_addresses where company_id = %s", e[self.b])[0], ("São Paulo", "SP"))
        self.assertEqual(self.q("select first_name, phone from public.contacts where company_id = %s", e[self.b]), [("Maria", f"119{self.b % 10**8:08d}")])
        self.assertEqual(self.q("select count(*) from public.customers where company_id = any(%s)", list(e.values()))[0][0], 0, "fornecedor não entra em carteira")
        antes = self.q("select id, updated_at from public.companies where bitrix_company_id between %s and %s order by 1", self.b, self.b + 9)
        self.assertIn("| feito | já importado | 3 |", self.carga(itens, contatos, "--aplicar"))
        self.assertEqual(antes, self.q("select id, updated_at from public.companies where bitrix_company_id between %s and %s order by 1", self.b, self.b + 9))

    def test_cliente_ganha_papel_sem_perder_o_de_cliente_e_desfaz(self):
        emp = self.cliente("Cliente Antigo", D)
        self.carga([item(self.b, "Nome Novo", 5, D, "11987650002", razao="Razão Nova Ltda")], (), "--aplicar")
        self.assertEqual(self.papeis(emp), {("cliente", None), ("fornecedor", "suprimentos")})
        linha = self.q("select nome_crm, razao_social, is_customer, is_supplier, bitrix_company_id from public.companies where id = %s", emp)[0]
        self.assertEqual((linha[0].lower(), linha[2:]), ("cliente antigo", (True, True, self.b)))
        self.assertTrue(linha[1])
        retrato = next((self.d / "s").glob("retrato-*.jsonl"))
        r = subprocess.run([sys.executable, "-s", F.__file__, "--desfazer", str(retrato)], env={**os.environ, "SINGU_DB_URL": URL}, capture_output=True, text=True)
        self.assertEqual(r.returncode, 0, r.stderr)
        self.assertEqual(self.papeis(emp), {("cliente", None)})
        self.assertEqual(self.q("select razao_social, is_customer, coalesce(is_supplier, false), bitrix_company_id from public.companies where id = %s", emp)[0], (None, True, False, None))

    def test_carga_nao_publica_aviso_para_os_outros_sistemas(self):
        n = "select count(*) from public.evento_publicacao_falha"  # sem destino cadastrado, todo aviso publicado cai aqui
        self.cliente("Fora da Carga", D)
        antes = self.q(n)[0][0]
        self.assertGreater(antes, 0, "o contador precisa enxergar aviso publicado")
        self.carga([item(self.b, "Nova", 1, A), item(self.b + 1, "Antiga", 1, D)], (), "--aplicar")
        self.assertEqual(self.q(n)[0][0], antes)

    def test_fornecedor_antigo_ganha_subtipo_e_a_volta_tira(self):
        emp = self.q("insert into public.companies (nome_crm, cnpj, is_customer, is_supplier) values ('Já Fornece', %s, false, true) returning id", F.R.formata_cnpj(B))[0][0]
        self.assertEqual(self.papeis(emp), {("fornecedor", None)})
        self.carga([item(self.b, "Já Fornece", 1, B)], (), "--aplicar")
        self.assertEqual(self.papeis(emp), {("fornecedor", "revenda")})
        subprocess.run([sys.executable, "-s", F.__file__, "--desfazer", str(next((self.d / "s").glob("retrato-*.jsonl")))], env={**os.environ, "SINGU_DB_URL": URL}, check=True, capture_output=True)
        self.assertEqual(self.papeis(emp), {("fornecedor", None)})

    def test_so_o_aprovado_na_fila_entra(self):
        emp = self.cliente("Parecida Ltda", D)
        self.c.execute("insert into public.company_phones (company_id, numero, numero_normalizado) values (%s, %s, %s)", (emp, "11955550002", "11955550002"))
        itens = [item(self.b, "Sem Documento Um", 1), item(self.b + 1, "Sem Documento Dois", 1), item(self.b + 2, "Sem Tipo", 0), item(self.b + 3, "Rival", 4),
                 item(self.b + 4, "Parecida Filial", 2, fone="11955550002")]
        self.carga(itens)
        casos = [json.loads(ln) for ln in (self.d / "s/casos.jsonl").read_text().splitlines()]
        self.assertEqual(len(casos), 5)
        for x in casos:
            self.c.execute("insert into public.fila_revisao (tipo, chave_origem, origem, payload) values (%s, %s, %s, %s::jsonb)", (x["tipo"], x["chave_origem"], x["origem"], json.dumps(x["payload"])))
        self.assertNotIn("aprovada na fila", self.carga(itens, (), "--aplicar", "--aprovados"), "pendente não entra")
        self.c.execute("update public.fila_revisao set status = 'aprovada', decidido_em = now(), decidido_por = %s where chave_origem = any(%s)",
                       (F.USER_ID_IMPORTACAO, [f"empresa_bitrix:{self.b + n}" for n in (0, 2, 3, 4)]))
        self.assertNotIn("aprovada na fila", self.carga(itens, (), "--aplicar"), "sem --aprovados nada muda")
        self.carga(itens, (), "--aplicar", "--aprovados")
        e = {b - self.b: (i, c) for b, i, c in self.q("select bitrix_company_id, id, cnpj from public.companies where bitrix_company_id between %s and %s", self.b, self.b + 9)}
        self.assertEqual(set(e), {0, 2, 4}, "recusado, pendente e concorrente ficam fora")
        self.assertEqual((e[0][1], self.papeis(e[0][0]), self.papeis(e[2][0])), (None, {("fornecedor", "revenda")}, {("fornecedor", None)}))
        self.assertEqual((e[4][0], self.papeis(emp)), (emp, {("cliente", None), ("transportadora", None)}))
        self.assertIn("| feito | já importado | 3 |", self.carga(itens, (), "--aplicar", "--aprovados"))

    def test_caso_de_revisao_nao_impede_ligar_a_mesma_empresa(self):
        emp = self.cliente("Empresa Certa", D)
        self.c.execute("insert into public.company_phones (company_id, numero, numero_normalizado) values (%s, %s, %s)", (emp, "11955550001", "11955550001"))
        out = self.carga([item(self.b, "Parecida", 1, fone="11955550001"), item(self.b + 1, "Outra Ficha", 1, D)])
        self.assertIn("| ligar | mesmo CNPJ | 1 |", out)

    def test_mudanca_posterior_na_empresa_nao_encerra_o_papel(self):
        self.carga([item(self.b, "Grava Bem", 3, B), item(self.b + 1, "Leva Já", 2, C)], (), "--aplicar")
        self.c.execute("update public.companies set nome_crm = nome_crm || ' X', is_customer = true where bitrix_company_id between %s and %s", (self.b, self.b + 1))
        e = dict(self.q("select bitrix_company_id, id from public.companies where bitrix_company_id between %s and %s", self.b, self.b + 1))
        self.assertEqual([self.papeis(e[self.b + n]) for n in range(2)], [{("prestador", None), ("cliente", None)}, {("transportadora", None), ("cliente", None)}])

    def test_desfazer_respeita_o_que_alguem_mudou_depois(self):
        emp = self.cliente("Outro Cliente", C)
        self.carga([item(self.b, "X", 1, C, razao="Razão da Carga Ltda", fantasia="Fantasia da Carga")], (), "--aplicar")
        self.c.execute("update public.companies set razao_social = 'Corrigida na Tela' where id = %s", (emp,))
        subprocess.run([sys.executable, "-s", F.__file__, "--desfazer", str(next((self.d / "s").glob("retrato-*.jsonl")))], env={**os.environ, "SINGU_DB_URL": URL}, check=True, capture_output=True)
        razao, fantasia = self.q("select razao_social, nome_fantasia from public.companies where id = %s", emp)[0]
        self.assertEqual((razao.lower(), fantasia), ("corrigida na tela", None))

    def test_empresa_com_outro_id_do_bitrix_so_ganha_papel_uma_vez(self):
        emp = self.cliente("Já Ligada", B)
        self.c.execute("update public.companies set bitrix_company_id = %s where id = %s", (self.b + 7, emp))
        self.carga([item(self.b, "Já Ligada", 1, B)], (), "--aplicar")
        self.assertEqual(self.q("select bitrix_company_id from public.companies where id = %s", emp)[0][0], self.b + 7)
        self.assertEqual(self.papeis(emp), {("cliente", None), ("fornecedor", "revenda")})
        self.assertIn("| feito | já importado | 1 |", self.carga([item(self.b, "Já Ligada", 1, B)], (), "--aplicar"))

    def test_limite_para_no_meio_e_a_rodada_seguinte_completa(self):
        self.carga([item(self.b, "Um", 1, A), item(self.b + 1, "Dois", 1, B)], (), "--aplicar", "--limite", "1")
        self.assertEqual(self.q("select count(*) from public.companies where bitrix_company_id between %s and %s", self.b, self.b + 9)[0][0], 1)
        self.assertIn("empresas criadas: 1", self.carga([item(self.b, "Um", 1, A), item(self.b + 1, "Dois", 1, B)], (), "--aplicar"))


class Producao(unittest.TestCase):
    def test_recusa_producao_sem_confirmacao(self):
        r = subprocess.run([sys.executable, F.__file__, "--fonte", "x", "--saida", "y", "--aplicar"], capture_output=True, text=True,
                           env={**os.environ, "SINGU_DB_URL": f"postgresql://x@db.{F.REF_PRODUCAO}.supabase.co/postgres"})
        self.assertEqual(r.returncode, 3)
        self.assertIn("RECUSADO", r.stderr)


if __name__ == "__main__":
    unittest.main()
