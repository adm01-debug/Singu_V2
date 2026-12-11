"""Testes das regras puras da etapa de IA do ligar-leads (sem banco, sem rede, sem IA).
Rodar: python3 -m unittest scripts/bitrix/test_ia_leads.py
"""
import sys
import unittest
from collections import defaultdict
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
import ia_leads_regras as IR  # noqa: E402
import ligar_leads_regras as R  # noqa: E402

EMP = [{"id": "e1", "nome_crm": "Acme Brindes", "razao_social": "ACME COMERCIO LTDA", "cnpj": "11.222.333/0001-81",
        "cnpj_base": "11222333", "website": "www.acme.com.br"},
       {"id": "e2", "nome_crm": "Metalúrgica Boa Vista", "razao_social": "METALURGICA BOA VISTA LTDA", "cnpj": None, "cnpj_base": None},
       {"id": "e3", "nome_crm": "Gama", "razao_social": "GAMA LTDA", "cnpj": None, "cnpj_base": None},
       {"id": "e4", "nome_crm": "Gama", "razao_social": "GAMA SERVICOS LTDA", "cnpj": None, "cnpj_base": None},
       {"id": "e5", "nome_crm": "Untitled Servicos", "razao_social": "UNTITLED SERVICOS LTDA", "cnpj": None, "cnpj_base": None},
       {"id": "e6", "nome_crm": "Delta Engenharia", "razao_social": "DELTA ENGENHARIA LTDA", "cnpj": None, "cnpj_base": None,
        "website": "deltaeng.com.br"}]
CNPJ_NOVO = "11444777000161"  # válido, fora do Singu


def ctx(proprios=frozenset()):
    s = {"empresas": [dict(e) for e in EMP], "emails_empresa": [], "cidades": [], "contatos": {}, "contato_por_bitrix": {},
         "contato_por_email": defaultdict(set), "contato_por_tel": defaultdict(set)}
    ref = R.Referencia.de_singu(s, [("e2", "1133334444")])
    return IR.Ctx(ref, {"e2": ("campinas", "SP"), "e6": ("curitiba", "PR")},
                  {"11222333000181": [("e1", True)], "99888777000100": [("x", False)]}, {"11222333": ["e1"]}, set(proprios))


def lead(**kw):
    return R.Lead(id="L", bitrix_id=1, status="novo", **kw)


def resp(**kw):
    base = {"empresa": "", "cnpj": "", "dominio": "", "cidade": "", "uf": "", "pessoa_nome": "", "pessoa_cargo": "",
            "pessoa_fisica": False, "categoria": "cliente", "prova": "", "confianca": "alta"}
    return {**base, **kw}


class Texto(unittest.TestCase):
    def test_email_recebido_sem_citacao_e_enviado_so_assunto(self):
        rec = {"TYPE_ID": "4", "PROVIDER_ID": "CRM_EMAIL", "DIRECTION": "1", "SUBJECT": "Orçamento", "DESCRIPTION_TYPE": "1",
               "CREATED": "2024-03-01T10:00:00", "DESCRIPTION": "Bom dia, quero 100 canecas.\nAna\nAcme Comércio\n\n"
                                                                 "Em 28/02/2024 Vendedor <v@promobrindes.com.br> escreveu:\n> texto antigo"}
        env = {**rec, "DIRECTION": "2", "SUBJECT": "Proposta Acme", "DESCRIPTION": "assinatura do vendedor CNPJ 36.835.552/0001-67"}
        t, sinal = IR.texto_lead({"TITLE": "Lead #12"}, {"contato_nome": "Ana"}, [env, rec])
        self.assertTrue(sinal)
        self.assertIn("Acme Comércio", t)
        self.assertNotIn("texto antigo", t)
        self.assertIn("assunto: Proposta Acme", t)
        self.assertNotIn("36.835.552", t)  # corpo do e-mail enviado (assinatura da Promo) não vai
        self.assertLess(t.index("e-mail recebido"), t.index("e-mail enviado"))  # recebido vem antes

    def test_sem_sinal_e_corte(self):
        _, sinal = IR.texto_lead({"TITLE": "Lead #12", "NAME": "Ana"}, {"contato_telefone": "62999998888"}, [])
        self.assertFalse(sinal)
        self.assertLessEqual(len(IR._corta("a" * 2000, 600)), 600)


class Conferencia(unittest.TestCase):
    def test_cnpj_precisa_estar_escrito_e_nao_ser_da_promo(self):
        t = f"assinatura: CNPJ {CNPJ_NOVO[:2]}.{CNPJ_NOVO[2:5]}.{CNPJ_NOVO[5:8]}/{CNPJ_NOVO[8:12]}-{CNPJ_NOVO[12:]}"
        self.assertEqual(IR.cnpj_citado(resp(cnpj=CNPJ_NOVO), t, set()), CNPJ_NOVO)
        self.assertIsNone(IR.cnpj_citado(resp(cnpj=CNPJ_NOVO), "sem cnpj no texto", set()))  # IA inventou
        self.assertIsNone(IR.cnpj_citado(resp(cnpj=CNPJ_NOVO), t, {CNPJ_NOVO[:8] + "000299"}))  # mesma raiz da Promo

    def test_dominio_gratis_robo_ou_nao_citado(self):
        self.assertEqual(IR.dominio_citado(resp(dominio="acme.com.br"), "ana@acme.com.br"), "acme.com.br")
        for d, t in (("gmail.com", "x@gmail.com"), ("mailtrack.io", "x@mailtrack.io"), ("acme.com.br", "nada")):
            self.assertIsNone(IR.dominio_citado(resp(dominio=d), t), d)

    def test_nome_placeholder_generico_ou_nao_escrito(self):
        tn = IR.norm_txt("Untitled line #34 Teste Particular Metalúrgica Boa Vista")
        for n in ("Untitled", "line #34", "Teste", "Particular", "Promo Brindes", "Empresa 2"):
            self.assertIsNone(IR.nome_valido(n, tn, None), n)
        self.assertEqual(IR.nome_valido("Metalúrgica Boa Vista", tn, None), "metalurgica boa vista")
        self.assertIsNone(IR.nome_valido("Arax", tn, None))  # não está no texto


class Decidir(unittest.TestCase):
    def test_cnpj_no_singu_liga_alta(self):
        d = IR.decidir(resp(cnpj="11222333000181"), lead(), {}, "CNPJ 11.222.333/0001-81", ctx())
        self.assertEqual((d.company_id, d.conf, d.revisao), ("e1", "alta", None))

    def test_cnpj_fora_do_singu_vira_receita_e_excluida_revisa(self):
        t = f"cnpj {CNPJ_NOVO}"
        d = IR.decidir(resp(cnpj=CNPJ_NOVO, empresa="Nova Ltda"), lead(), {}, t, ctx())
        self.assertEqual((d.cnpj_novo, d.fonte), (CNPJ_NOVO, "ia_cnpj_receita"))
        self.assertIn("excluída", IR.decidir(resp(cnpj="99888777000100"), lead(), {}, "99.888.777/0001-00", ctx()).revisao or "x")

    def test_nome_unico_sem_segunda_pista_vai_para_revisao(self):
        t = "empresa: Metalúrgica Boa Vista"
        d = IR.decidir(resp(empresa="Metalúrgica Boa Vista"), lead(), {}, t, ctx())
        self.assertIsNone(d.company_id)
        self.assertIn("sem 2ª pista", d.revisao)

    def test_nome_unico_com_cidade_ddd_ou_telefone_liga(self):
        t = "empresa: Metalúrgica Boa Vista, Campinas"
        self.assertEqual(IR.decidir(resp(empresa="Metalúrgica Boa Vista", cidade="Campinas"), lead(), {}, t, ctx()).company_id, "e2")
        d = IR.decidir(resp(empresa="Metalúrgica Boa Vista"), lead(fones=["11987654321"]), {}, "Metalúrgica Boa Vista", ctx())
        self.assertEqual((d.company_id, d.fonte, d.conf), ("e2", "ia_nome+ddd", "média"))
        d = IR.decidir(resp(empresa="Metalúrgica Boa Vista"), lead(fones=["1133334444"]), {}, "Metalúrgica Boa Vista", ctx())
        self.assertEqual((d.company_id, d.conf), ("e2", "alta"))  # telefone da empresa no Singu concorda

    def test_nome_placeholder_nunca_casa_mesmo_existindo(self):
        d = IR.decidir(resp(empresa="Untitled"), lead(), {"ADDRESS_CITY": "x"}, "Untitled", ctx())
        self.assertEqual((d.company_id, d.revisao), (None, None))

    def test_nome_ambiguo_e_dominio(self):
        self.assertIn("várias", IR.decidir(resp(empresa="Gama"), lead(), {}, "Gama", ctx()).revisao)
        d = IR.decidir(resp(empresa="Delta Engenharia", dominio="deltaeng.com.br"), lead(), {}, "joao@deltaeng.com.br Delta Engenharia", ctx())
        self.assertEqual((d.company_id, d.conf), ("e6", "alta"))  # domínio + nome (domínio é a 2ª pista)

    def test_conflito_spam_e_papel(self):
        t = "cnpj 11.222.333/0001-81 joao@deltaeng.com.br"
        self.assertIn("diferentes", IR.decidir(resp(cnpj="11222333000181", dominio="deltaeng.com.br"), lead(), {}, t, ctx()).revisao)
        d = IR.decidir(resp(categoria="spam", cnpj="11222333000181"), lead(), {}, t, ctx())
        self.assertEqual((d.company_id, d.revisao, d.fonte), (None, None, "ia_spam"))
        self.assertIn("fornecedor", IR.decidir(resp(categoria="fornecedor", cnpj="11222333000181"), lead(), {}, t, ctx()).revisao)

    def test_cnpj_repetido_e_receita(self):
        self.assertEqual(IR.repetidos({str(i): "1" for i in range(IR.CNPJ_REPETIDO)} | {"x": "2"}), {"1"})
        self.assertEqual(IR.nome_confere_receita("Nova Comércio", {"razao_social": "NOVA COMERCIO LTDA"}), "exato")
        self.assertIsNone(IR.nome_confere_receita("Codam", {"razao_social": "SOCIEDADE BENEFICENTE X"}))

    def test_contato_so_com_telefone_ou_email_corporativo_pessoal(self):
        self.assertTrue(IR.pode_criar_contato(lead(nome="Bruna Otoni", fones=["62999998888"])))
        self.assertTrue(IR.pode_criar_contato(lead(nome="Bruna Otoni", emails=["bruna.otoni@acme.com.br"])))
        for e in ("bruna@gmail.com", "vendas@acme.com.br", "noreply@acme.com.br", "carlos@acme.com.br"):
            self.assertFalse(IR.pode_criar_contato(lead(nome="Bruna Otoni", emails=[e])), e)


class Lote(unittest.TestCase):
    def test_prefixo_em_cache_so_durante_o_lote(self):
        import ia_conversas as IAC
        import ia_leads_bitrix as IB
        with IB.prefixo_em_cache(IAC):
            p = IAC.requisicao("x", IB.MODELO, "texto", IR.INSTRUCAO, IR.ESQUEMA)["params"]
        self.assertEqual(p["system"][0]["cache_control"], {"type": "ephemeral"})
        self.assertEqual(p["system"][0]["text"], IR.INSTRUCAO)
        self.assertIsInstance(IAC.requisicao("x", IB.MODELO, "t", IR.INSTRUCAO, IR.ESQUEMA)["params"]["system"], str)


if __name__ == "__main__":
    unittest.main()
