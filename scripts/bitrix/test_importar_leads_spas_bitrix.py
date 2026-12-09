import sys
import unittest
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
import bitrix_spas_ficha as f  # noqa: E402
import importar_leads_bitrix as L  # noqa: E402

ROT_S = {"NEW": "Não designado", "CONVERTED": "Convertido"}
ROT_O = {"CALL": "Marketing | Whatsapp"}


class Leads(unittest.TestCase):
    def test_texto_tira_html_e_bbcode(self):
        self.assertEqual(L.texto("<p>Olá&nbsp;[b]mundo[/b]</p>"), "Olá mundo")
        self.assertIsNone(L.texto("  "))
        self.assertEqual(L.texto("abcdef", 3), "abc")

    def test_primeiro_multi(self):
        self.assertEqual(L.primeiro_multi([{"VALUE": ""}, {"VALUE": "a@b.com"}]), "a@b.com")
        self.assertIsNone(L.primeiro_multi(None))

    def test_status_e_semantica(self):
        self.assertEqual(L.status_singu({"STATUS_ID": "CONVERTED"}), "convertido")
        self.assertEqual(L.status_singu({"STATUS_ID": "UC_HOWMXI"}), "novo")
        self.assertEqual(L.status_singu({"STATUS_ID": "UC_X", "STATUS_SEMANTIC_ID": "F"}), "desqualificado")

    def test_origem_whatcrm_vira_whatsapp(self):
        self.assertEqual(L.origem_singu("46|BITRIX_WHATCRM_NET_70680444"), "WhatsApp")
        self.assertEqual(L.origem_singu("RC_GENERATOR"), "Instagram")
        self.assertIsNone(L.origem_singu("DESCONHECIDA"))

    def test_fornecedor_e_vazio_ficam_fora(self):
        self.assertIn("FORNECEDORES", L.propor({"ID": "1", "STATUS_ID": "UC_F3YXWF", "NAME": "X"}, ROT_S, ROT_O))
        self.assertIn("vazio", L.propor({"ID": "2", "STATUS_ID": "NEW", "CONTACT_ID": "0"}, ROT_S, ROT_O))

    def test_proposta_convertida(self):
        p = L.propor({"ID": "7", "STATUS_ID": "CONVERTED", "NAME": "Ana", "LAST_NAME": "Lima", "SOURCE_ID": "CALL",
                      "PHONE": [{"VALUE": "+55 11 99999-0000"}], "OPPORTUNITY": "1500.5", "CONTACT_ID": "33",
                      "DATE_CLOSED": "2021-05-01T10:00:00+03:00", "ASSIGNED_BY_ID": "14"}, ROT_S, ROT_O)
        self.assertEqual((p["codigo"], p["status"], p["contato_nome"], p["origem"]), ("B24-7", "convertido", "Ana Lima", "WhatsApp"))
        self.assertEqual((p["valor_estimado"], p["bitrix_contact_id"], p["responsavel_bitrix"]), (1500.5, 33, 14))
        self.assertEqual(p["data_conversao"], "2021-05-01T10:00:00+03:00")
        self.assertEqual(p["bitrix"]["status_nome"], "Convertido")

    def test_so_preenche_vazio(self):
        atual = {"contact_id": None, "company_id": "c1", "contato_email": ""}
        novo = {"contact_id": "k1", "company_id": "c2", "contato_email": "x@y.z"}
        self.assertEqual(L.a_preencher(atual, novo), {"contact_id": "k1", "contato_email": "x@y.z"})

    def test_unico_descarta_ambiguo(self):
        self.assertEqual(L.unico([(1, "a"), (2, "b"), (2, "c"), (1, "a")]), {1: "a"})


class Spas(unittest.TestCase):
    def test_cnpj(self):
        self.assertEqual(f.cnpj("12.345.678/0001-90"), "12345678000190")
        self.assertIsNone(f.cnpj("00.000.000/0000-00"))
        self.assertIsNone(f.cnpj("123"))

    def test_data_e_dinheiro(self):
        self.assertEqual(f.data_br("31/12/1999"), "1999-12-31")
        self.assertIsNone(f.data_br("31/02/1999"))
        self.assertEqual(f.dinheiro("R$\xa01.234.567,89"), 1234567.89)
        self.assertIsNone(f.dinheiro("abc"))

    def test_rotulos_e_endereco(self):
        self.assertEqual(f.rotulo_sem_codigo("2 - ATIVA"), "ATIVA")
        self.assertEqual(f.rotulo_sem_codigo("MICROEMPRESA - 1"), "MICROEMPRESA")
        self.assertEqual(f.rotulo_sem_codigo("38440 - FORNECEDOR - REVENDA"), "FORNECEDOR - REVENDA")
        self.assertEqual(f.endereco("Rua A, 10 - Centro"), {"logradouro": "Rua A", "numero": "10", "bairro": "Centro"})
        self.assertEqual(f.endereco("Rodovia sem número"), {"logradouro": "Rodovia sem número"})

    def test_fone_igual_ao_trigger(self):
        self.assertEqual(f.fone_normalizado("55 3222-1111"), "5532221111")  # DDD 55 (RS) não é o país
        self.assertEqual(f.fone_normalizado("+55 (11) 98888-7777"), "11988887777")

    def test_ficha_fornecedor(self):
        p = f.PREFIXO[1320]
        rot = {p + f.UF[1320]["categoria"]: {"53648": "38440 - FORNECEDOR - REVENDA"},
               p + f.UF[1320]["tipo"]: {"43986": "True - MATRIZ"}}
        item = {p + f.UF[1320]["cnpj"]: "12.345.678/0001-90", p + f.UF[1320]["categoria"]: "53648",
                p + f.UF[1320]["tipo"]: "43986", p + f.UF[1320]["capital"]: "R$ 10.000,00",
                p + f.UF[1320]["email"]: "Contato@Empresa.com.br", p + f.UF[1320]["tel"]: "11 3333-4444",
                p + f.UF[1320]["ibge"]: "3550308", p + f.UF[1320]["uf"]: "sp"}
        r = f.ficha(1320, item, rot)
        self.assertEqual((r["cnpj"], r["categoria"], r["matriz"], r["capital"]), ("12345678000190", "Revenda", True, 10000.0))
        self.assertEqual((r["email"], r["telefones"]), ("contato@empresa.com.br", ["11 3333-4444"]))
        self.assertEqual((r["endereco"]["cidade_ibge"], r["endereco"]["estado"]), (3550308, "SP"))

    def test_bitrix_id_e_falha(self):
        self.assertEqual(f.bitrix_id("CO_76458"), 76458)
        self.assertEqual(f.bitrix_id(["195010"]), 195010)
        self.assertIsNone(f.bitrix_id(None))
        self.assertTrue(f.falhou({"stageId": "DT1328_284:FAIL"}))

    def test_empresa_so_vazio_e_papel(self):
        atual = {"razao_social": "Já tem", "nome_fantasia": None, "is_supplier": False}
        ficha = {"razao_social": "Outra", "fantasia": "Nova", "capital": None}
        self.assertEqual(f.a_preencher_empresa(atual, ficha, "is_supplier"), {"nome_fantasia": "Nova", "is_supplier": True})
        self.assertEqual(f.a_preencher_empresa({"is_carrier": True}, {}, "is_carrier"), {})


if __name__ == "__main__":
    unittest.main()
