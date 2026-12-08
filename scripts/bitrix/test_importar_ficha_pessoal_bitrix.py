import unittest

import importar_ficha_pessoal_bitrix as m

ROT = {
    "UF_CRM_1633540810438": {"74": "Corinthians"},
    "UF_CRM_1633550463747": {"148": "♊Gêmeos"},
    "UF_CRM_1758982277837": {"40172": "GÊMEOS"},
    "UF_CRM_1633550689839": {"166": "Sim", "168": "Não"},
    "UF_CRM_1633626176": {"330": "Estilo Musical -\xad Funk", "402": "Viajar"},
    "UF_CRM_1633542112237": {"136": "Católica"},
    "UF_CRM_1758982463413": {"40174": "NÃO INFORMADO", "40176": "FEMININO"},
}


class Propor(unittest.TestCase):
    def test_enumeracoes_viram_rotulo_limpo(self):
        p, _, _ = m.propor({"UF_CRM_1633540810438": "74", "UF_CRM_1633626176": ["330", "402"],
                            "UF_CRM_1633550463747": "148"}, ROT)
        self.assertEqual(p["time_futebol"], "Corinthians")
        self.assertEqual(p["hobbies"], ["Estilo Musical - Funk", "Viajar"])
        self.assertEqual(p["signo"], "Gêmeos")

    def test_signo_maiusculo_e_aquario(self):
        self.assertEqual(m.signo_canonico("GÊMEOS"), "Gêmeos")
        self.assertEqual(m.signo_canonico("♒Aquario"), "Aquário")
        self.assertIsNone(m.signo_canonico("Serpentário"))

    def test_religiao_vai_em_extra_e_documentos_nao_viram_campo(self):
        p, extra, rel = m.propor({"UF_CRM_1633542112237": "136", "UF_CRM_1761321611242": "MG-123",
                                  "UF_CRM_1761321632373": "999", "COMMENTS": "x"}, ROT)
        self.assertEqual(p, {})
        self.assertEqual(extra, {"religiao": "Católica"})  # religião vai marcada sem consentimento
        self.assertEqual(rel, {"rg": 1, "cnh": 1, "comentarios": 1})

    def test_sexo_nao_informado_fica_de_fora(self):
        self.assertNotIn("sexo", m.propor({"UF_CRM_1758982463413": "40174"}, ROT)[0])
        self.assertEqual(m.propor({"UF_CRM_1758982463413": "40176"}, ROT)[0]["sexo"], "Feminino")

    def test_filhos_mae_pai_e_redes(self):
        p, extra, _ = m.propor({"UF_CRM_1633550689839": "168", "UF_CRM_1758904068465": ["Ana"],
                                "UF_CRM_1761322493192": "Maria", "UF_CRM_1641815626": "https://fb.com/x",
                                "UF_CRM_1761326493366": " mg ", "BIRTHDATE": "1980-05-02T03:00:00+03:00"}, ROT)
        self.assertTrue(p["tem_filhos"])  # nome de filho vence o "Não"
        self.assertEqual(extra["mae"], "Maria")
        self.assertEqual(extra["facebook"], "https://fb.com/x")
        self.assertEqual(p["naturalidade_uf"], "MG")
        self.assertEqual(p["birthday"], "1980-05-02")

    def test_vazios_do_bitrix_sao_ignorados(self):
        p, extra, rel = m.propor({"UF_CRM_1633540810438": "", "UF_CRM_1633626176": [False],
                                  "POST": " ", "BIRTHDATE": ""}, ROT)
        self.assertEqual((p, extra, sum(rel.values())), ({}, {}, 0))

    def test_pessoa_interna_fica_de_fora(self):
        p, extra, rel = m.propor({"UF_CRM_1759251627262": "54470", "UF_CRM_1761322493192": "Maria",
                                  "UF_CRM_1633540810438": "74"}, ROT)
        self.assertEqual((p, extra, dict(rel)), ({}, {}, {"pessoa_interna": 1}))

    def test_vazio_no_singu(self):
        self.assertTrue(m.vazio_no_singu("lista", []))
        self.assertTrue(m.vazio_no_singu("texto", "  "))
        self.assertFalse(m.vazio_no_singu("bool", False))


if __name__ == "__main__":
    unittest.main()
