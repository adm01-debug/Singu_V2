"""Testes das regras puras do importador do WhaTicket. Rodar: python3 -m unittest scripts/whaticket/test_whaticket.py"""
import sys
import unittest
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
from fontes_whaticket import _tuplas  # noqa: E402
from whaticket_lib import (ALTA, BAIXA, MEDIA, casar_empresa, chave, confianca_nome, consolidar,  # noqa: E402
                           dominio_email, dominio_site, melhor, nome_indexavel, nome_invalido, normalizar_br, separar_nome)


class Numero(unittest.TestCase):
    def test_celular_com_e_sem_9_viram_a_mesma_chave(self):
        self.assertEqual(normalizar_br("5562991234567"), "62991234567")
        self.assertEqual(normalizar_br("556291234567"), "62991234567")  # WhatsApp antigo, sem o 9
        self.assertEqual(chave("62991234567"), chave("6291234567"))
        self.assertEqual(chave("5562991234567"), "6291234567")

    def test_fixo_fica_com_10_digitos(self):
        self.assertEqual(normalizar_br("556232345678"), "6232345678")

    def test_invalidos(self):
        for n in ("", None, "120363042123456789", "5500991234567", "14155552671", "556211234567"):
            self.assertIsNone(normalizar_br(n), n)

    def test_mascara_e_simbolos(self):
        self.assertEqual(normalizar_br("+55 (62) 99123-4567"), "62991234567")


class Nome(unittest.TestCase):
    INDICE = {"sicoob credicom": {"e1"}, "sicredi alfa": {"e2"}, "unimed": {"e3"}}

    def test_nome_invalido(self):
        self.assertTrue(nome_invalido("+55 62 99123-4567"))
        self.assertTrue(nome_invalido("5562991234567", "5562991234567"))
        self.assertTrue(nome_invalido("."))
        self.assertFalse(nome_invalido("Ana"))

    def test_hifen_empresa(self):
        r = separar_nome("Fulana - Sicoob Credicom", self.INDICE)
        self.assertEqual((r["pessoa"], r["empresas"], r["cargo"]), ("Fulana", ["Sicoob Credicom"], None))

    def test_barra_vertical_com_cargo(self):
        r = separar_nome("Fulano | Marketing | Sicredi Alfa", self.INDICE)
        self.assertEqual((r["pessoa"], r["empresas"], r["cargo"]), ("Fulano", ["Sicredi Alfa"], "Marketing"))

    def test_parenteses_e_ordem_invertida(self):
        r = separar_nome("Ana (Unimed)", self.INDICE)
        self.assertEqual((r["pessoa"], r["empresas"]), ("Ana", ["Unimed"]))
        r = separar_nome("Sicoob Credicom - Ana Paula", self.INDICE)
        self.assertEqual((r["pessoa"], r["empresas"]), ("Ana Paula", ["Sicoob Credicom"]))

    def test_nome_simples_nunca_vira_empresa(self):
        r = separar_nome("Daniela", {"daniela": {"e9"}})
        self.assertEqual((r["pessoa"], r["empresas"]), ("Daniela", []))
        self.assertEqual(separar_nome("Ana - Comercial", {"comercial": {"e9"}})["cargo"], "Comercial")

    def test_nome_indexavel(self):
        self.assertIsNone(nome_indexavel("Campo Bom/RS"))
        self.assertIsNone(nome_indexavel("Comercial"))
        self.assertIsNone(nome_indexavel("Aparecida do Taboado - MS"))
        self.assertIsNone(nome_indexavel("Diadema (sp)"))
        self.assertEqual(nome_indexavel("Sicoob Norte MT"), "sicoob norte mt")
        r = separar_nome("Ana - Colombo/PR", {"colombo pr": {"e1"}})
        self.assertEqual((r["empresas"], r["soltos"]), ([], 0))
        self.assertEqual(nome_indexavel("Sicoob Credicom Ltda"), "sicoob credicom")

    def test_empresa_sem_casamento_nao_vira_pessoa(self):
        r = separar_nome("Brindes Xyz Ltda", {})
        self.assertIsNone(r["pessoa"] if r["partes"] > 1 else None)
        self.assertEqual(confianca_nome("Brindes Xyz Ltda"), BAIXA)

    def test_confianca_do_nome(self):
        self.assertEqual(confianca_nome("Ana Souza"), ALTA)
        r = separar_nome("ANA 🌸 - Xyz Festas Ltda", {})
        self.assertEqual((r["pessoa"], confianca_nome(r["pessoa"], r["soltos"])), ("Ana", MEDIA))
        r = separar_nome("Ana - Sicoob Credicom", self.INDICE)
        self.assertEqual(confianca_nome(r["pessoa"], r["soltos"]), ALTA)
        self.assertIsNone(confianca_nome(None))


class Empresa(unittest.TestCase):
    def test_casamento_unico_e_ambiguo(self):
        indice = {"sicoob credicom": {"e1"}, "unimed": {"e3"}, "sicoob centro": {"p1", "p2"}, "sicoob x": {"a", "b"}}
        self.assertEqual(casar_empresa("SICOOB CREDICOM LTDA.", indice), ("e1", ALTA))
        self.assertEqual(casar_empresa("Unimed", indice), ("e3", MEDIA))  # uma palavra só: média
        self.assertEqual(casar_empresa("Sicoob Centro", indice, {"p1": "s1", "p2": "s1"}), ("s1", MEDIA))
        self.assertEqual(casar_empresa("Sicoob X", indice, {}), (None, BAIXA))
        self.assertEqual(casar_empresa("Nada", indice), (None, None))

    def test_dominios(self):
        self.assertIsNone(dominio_email("a@gmail.com"))
        self.assertEqual(dominio_email("ana@sicoobcredicom.com.br"), "sicoobcredicom.com.br")
        self.assertEqual(dominio_site("https://www.sicoobcredicom.com.br/contato"), "sicoobcredicom.com.br")

    def test_melhor_fonte(self):
        cands = [{"fonte": "singu_tel_empresa", "valor": None, "conf": None},
                 {"fonte": "bitrix_contato", "valor": "e1", "conf": ALTA},
                 {"fonte": "nome_whaticket", "valor": "e1", "conf": MEDIA}]
        self.assertEqual(melhor(cands)["valor"], "e1")
        dois_medios = [{"fonte": "a", "valor": "e1", "conf": MEDIA}, {"fonte": "b", "valor": "e1", "conf": MEDIA}]
        self.assertEqual(melhor(dois_medios)["conf"], ALTA)  # duas fontes concordam
        conflito = [{"fonte": "bitrix_contato", "valor": "e1", "conf": ALTA},
                    {"fonte": "nome_whaticket", "valor": "e2", "conf": MEDIA}]
        r = melhor(conflito)
        self.assertTrue(r["conflito"])
        self.assertEqual(r["conf"], MEDIA)  # discordância derruba a alta (fora do Singu)


class Consolidacao(unittest.TestCase):
    def test_duplicados_viram_um_e_grupo_fica_fora(self):
        regs = [
            {"id": "a", "name": "5562991234567", "number": "5562991234567", "tickets": []},
            {"id": "b", "name": "Ana", "number": "556291234567",
             "tickets": [{"lastReceivedMessageAt": "2026-01-10T00:00:00Z"}]},
            {"id": "c", "name": "Grupo", "number": "120363042123456789", "isGroup": True},
            {"id": "d", "name": "X", "number": "14155552671"},
        ]
        grupos, descarte = consolidar(regs)
        self.assertEqual(list(grupos), ["6291234567"])
        g = grupos["6291234567"]
        self.assertEqual((g["ids"], g["nome"], g["numero"], g["tickets"]), (["a", "b"], "Ana", "62991234567", 1))
        self.assertEqual(descarte["grupo_whatsapp"], 1)
        self.assertEqual(descarte["numero_invalido_ou_estrangeiro"], 1)
        self.assertEqual(descarte["duplicado_consolidado"], 1)


class Backup(unittest.TestCase):
    def test_tuplas_com_aspas_e_null(self):
        t = list(_tuplas("('a', NULL, 'O''Brien (x)', true), ('b', 'c', NULL, false);"))
        self.assertEqual(t, [["a", None, "O'Brien (x)", "true"], ["b", "c", None, "false"]])


if __name__ == "__main__":
    unittest.main()
