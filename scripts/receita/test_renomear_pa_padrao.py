"""Testes das regras puras de renomear_pa_padrao.py (sem banco).

Rodar: python3 -m unittest scripts/receita/test_renomear_pa_padrao.py
"""
import sys
import unittest
from collections import Counter, defaultdict
from pathlib import Path

sys.path.insert(0, str(Path(__file__).parent))
import renomear_pa_padrao as r  # noqa: E402


class BaseFalsa:
    """Só o que grupo_a usa: cidades por código IBGE."""
    def __init__(self):
        self.cid = {3115508: ("Caxambu", "MG"), 4204202: ("Chapecó", "SC"), 4215679: ("Santa Terezinha", "SC"),
                    4317202: ("Santa Terezinha", "RS"), 3509502: ("Campinas", "SP")}
        self.por_nome, self.prefixos = defaultdict(set), defaultdict(Counter)
        for i, (n, _) in self.cid.items():
            self.por_nome[r.norm(n)].add(i)


def pa(nome):
    return ("id", nome, "", None, None, None, None, None, None, None, None, None, None)


class TestRegras(unittest.TestCase):
    def setUp(self):
        self.b = BaseFalsa()

    def test_norm(self):
        self.assertEqual(r.norm("  São João D'Oeste "), "sao joao d oeste")

    def test_limpar_singular(self):
        self.assertEqual(r.limpar_singular("Sicoob Credivar - 3180"), "Sicoob Credivar")
        self.assertEqual(r.limpar_singular("Ailos Civia - São Bento do Sul/sc"), "Ailos Civia")
        self.assertEqual(r.limpar_singular("Unicred - Florianópolis/sc - 1709-0"), "Unicred Florianópolis")
        self.assertEqual(r.limpar_singular("Cooperativa de Crédito da Foz do Rio Itajaí Açu - Credifoz"), "Credifoz")
        self.assertEqual(r.limpar_singular("Sicoob Sicoob Imob.vc - 4027"), "Sicoob Imob.vc")
        self.assertEqual(r.limpar_singular("Ailos - Evolua"), "Ailos Evolua")

    def test_a_acrescenta_uf(self):
        novo, ibge = r.grupo_a(self.b, pa("Sicoob Credivar | PA Caxambu - 13"), {3115508: {"endereco"}})
        self.assertEqual(novo, "Sicoob Credivar | PA Caxambu/MG - 13")
        novo, _ = r.grupo_a(self.b, pa("Sicredi Soma | PA Chapeco SC - 6"), {4204202: {"endereco"}})
        self.assertEqual(novo, "Sicredi Soma | PA Chapecó/SC - 06")

    def test_a_excecoes(self):
        self.assertIsNone(r.grupo_a(self.b, pa("Sicoob X | PA Caxambu - 13"), {3509502: {"endereco"}})[0])
        self.assertIsNone(r.grupo_a(self.b, pa("Sicoob X | PA Caxambu - S/N"), {3115508: {"endereco"}})[0])
        self.assertIsNone(r.grupo_a(self.b, pa("Sicoob X | PA Caxambu - 13"), {})[0])
        _, motivo = r.grupo_a(self.b, pa("Sicoob X | PA Santa Terezinha - 03"),
                              {4215679: {"endereco"}, 4317202: {"receita"}})
        self.assertTrue(motivo.startswith("UF ambígua"))
        _, motivo = r.grupo_a(self.b, pa("Sicoob X | PA Caxambu - 13"), {3115508: {"planilha"}})
        self.assertTrue(motivo.startswith("cidade só na planilha"))

    def test_fora_de_credito(self):
        self.assertTrue(r.fora_de_credito(pa("Unimed do Estado de São Paulo | PA 4221 - S/N"), None))
        self.assertIsNone(r.fora_de_credito(pa("Sicoob Credicom | PA Credicom Hospital Unimed - 01"), None))
        self.assertTrue(r.fora_de_credito(pa("Banco do Nordeste - Jequié/ba"), None))

    def test_extra_preserva_forma(self):
        reg = {"anterior": "a", "novo": "b"}
        self.assertEqual(r.extra_com_registro(None, reg), {r.CHAVE: reg})
        self.assertEqual(r.extra_com_registro({"uf": "PR"}, reg), {"uf": "PR", r.CHAVE: reg})
        texto = r.extra_com_registro('{"uf": "PR"}', reg)
        self.assertIsInstance(texto, str)
        self.assertIn(r.CHAVE, texto)
        with self.assertRaises(ValueError):
            r.extra_com_registro("texto livre", reg)

    def test_extra_em_lista(self):
        reg = {"anterior": "a", "novo": "b"}
        lido = ['{"source": "BigQuery_RFB"}', {"rf_bigquery": {"data_base": "2026-01-11"}}]
        novo = r.extra_com_registro(lido, reg)
        self.assertEqual(novo, [*lido, {r.CHAVE: reg}])
        self.assertEqual(len(lido), 2)  # o valor lido fica intacto para a trava otimista
        self.assertEqual(r.como_dict(novo)[r.CHAVE], reg)
        self.assertEqual(r.como_dict(novo)["source"], "BigQuery_RFB")
        de_novo = r.extra_com_registro(novo, {"anterior": "b", "novo": "c"})
        self.assertEqual(len(de_novo), 3)
        self.assertEqual(de_novo[2][r.CHAVE]["registro_anterior"], reg)


if __name__ == "__main__":
    unittest.main()
