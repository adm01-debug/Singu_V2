"""Etapa de IA com o cliente da API simulado (nenhuma chamada real). Rodar:
python3 -m unittest discover -s scripts/conversas -p 'test_ia_conversas.py'
"""
import json
import sys
import tempfile
import unittest
from pathlib import Path
from types import SimpleNamespace as NS

sys.path.insert(0, str(Path(__file__).resolve().parent))
from conversas_consolida import ALTA, BAIXA, MEDIA, Evidencia, consolidar_campo  # noqa: E402
from ia_conversas import EtapaIA, TetoExcedido, chave_caso, custo_estimado, requisicao  # noqa: E402


class Lotes:
    def __init__(self, resposta):
        self.resposta, self.enviados, self.criados = resposta, [], 0

    def create(self, requests):
        self.enviados += list(requests)
        self.criados += 1
        return NS(id=f"lote{self.criados}", processing_status="in_progress")

    def retrieve(self, i):
        return NS(id=i, processing_status="ended")

    def results(self, i):
        for r in self.enviados:
            texto, parada = self.resposta(r)
            msg = NS(content=[NS(type="text", text=texto)], stop_reason=parada, usage=NS(input_tokens=1000, output_tokens=200))
            yield NS(custom_id=r["custom_id"], result=NS(type="succeeded", message=msg))


def cliente(resposta):
    lotes = Lotes(resposta)
    return NS(messages=NS(batches=lotes)), lotes


OK = json.dumps({"nome": "Ana Lima", "empresa": "Empresa Exemplo", "cargo": "Compras", "prova": "Ana, compras", "confianca": "alta"})


class Etapa(unittest.TestCase):
    def test_lote_parse_custo_e_cache(self):
        cli, lotes = cliente(lambda r: (OK, "end_turn"))
        with tempfile.TemporaryDirectory() as d:
            e = EtapaIA(cli, Path(d), teto_usd=15, espera_s=0)
            r = e.rodar("haiku", {("tel", "1"): "aqui é a Ana", ("tel", "2"): "oi"})
            self.assertEqual(r[("tel", "1")]["empresa"], "Empresa Exemplo")
            req = lotes.enviados[0]["params"]
            self.assertEqual((req["model"], req["output_config"]["format"]["type"]), ("claude-haiku-5-5", "json_schema"))
            self.assertAlmostEqual(e.gasto["haiku"]["usd"], (2000 * 0.10 + 400 * 0.50) / 1e6 / 2)
            e2 = EtapaIA(cli, Path(d), teto_usd=15, espera_s=0)  # outra rodada: tudo do cache, nada enviado
            e2.rodar("haiku", {("tel", "1"): "aqui é a Ana", ("tel", "2"): "oi"})
            self.assertEqual((lotes.criados, e2.gasto["haiku"]["do_cache"]), (1, 2))

    def test_recusa_e_json_invalido_nao_viram_resposta(self):
        respostas = iter([("", "refusal"), ("{quebrado", "end_turn")])
        cli, _ = cliente(lambda r: next(respostas))
        with tempfile.TemporaryDirectory() as d:
            e = EtapaIA(cli, Path(d), espera_s=0)
            self.assertEqual(e.rodar("sonnet", {("tel", "1"): "a", ("tel", "2"): "b"}), {})
            self.assertEqual(e.gasto["sonnet"]["erros"], 2)

    def test_teto_aborta_antes_de_enviar(self):
        cli, lotes = cliente(lambda r: (OK, "end_turn"))
        with tempfile.TemporaryDirectory() as d:
            e = EtapaIA(cli, Path(d), teto_usd=0.0001, espera_s=0)
            with self.assertRaises(TetoExcedido):
                e.rodar("sonnet", {("tel", str(i)): "x" * 1200 for i in range(50)})
            self.assertEqual(lotes.criados, 0)

    def test_gasto_persiste_e_lote_interrompido_e_recolhido(self):
        cli, lotes = cliente(lambda r: (OK, "end_turn"))
        todos, por_lote = lotes.results, {}

        def results(i):  # lote1: o 2º caso foi cancelado; lote2: só o reenviado
            ja = sum(por_lote.values())
            itens = list(todos(i))[ja:]
            por_lote[i] = len(itens)
            for k, r in enumerate(itens):
                yield NS(custom_id=r.custom_id, result=r.result if (i != "lote1" or k == 0) else NS(type="canceled"))
        lotes.results = results
        casos = {("tel", "1"): "aqui é a Ana", ("tel", "2"): "oi"}
        with tempfile.TemporaryDirectory() as d:
            lotes.create(requests=[requisicao(chave_caso(p, t, "claude-haiku-5-5"), "claude-haiku-5-5", t) for p, t in casos.items()])
            (Path(d) / "lote_haiku.json").write_text(json.dumps({"id": "lote1", "casos": 2}))  # rodada anterior morreu aqui
            e = EtapaIA(cli, Path(d), teto_usd=15, espera_s=0)
            r = e.rodar("haiku", casos)
            self.assertEqual(len(r), 2)  # o cancelado foi reenviado num lote novo
            self.assertEqual((lotes.criados, len(lotes.enviados)), (2, 3))
            pago = e.total_gasto()
            self.assertAlmostEqual(pago, 2 * (1000 * 0.10 + 200 * 0.50) / 1e6 / 2)
            e2 = EtapaIA(cli, Path(d), teto_usd=15, espera_s=0)
            self.assertAlmostEqual(e2.total_gasto(), pago)  # o teto conta o que já foi pago
            self.assertGreater(e2.estimar("sonnet", ["x" * 1000]), e2.estimar("haiku", ["x" * 1000]))

    def test_requisicao_minima(self):
        r = requisicao("id1", "claude-haiku-5-5", "trecho")
        self.assertNotIn("temperature", r["params"])
        self.assertEqual(r["params"]["output_config"]["effort"], "low")
        self.assertGreater(custo_estimado("claude-sonnet-5-5", ["x"]), custo_estimado("claude-haiku-5-5", ["x"]))


def ev(valor, tipo, msg):
    return Evidencia("empresa", valor, valor, tipo, "t", msg, "p")


class Confianca(unittest.TestCase):
    def test_ia_nunca_alta_sozinha(self):
        self.assertEqual(consolidar_campo([ev("e1", "ia_haiku", "ia:haiku")])["conf"], BAIXA)
        self.assertEqual(consolidar_campo([ev("e1", "ia_sonnet", "ia:sonnet")])["conf"], MEDIA)
        self.assertEqual(consolidar_campo([ev("e1", "ia_haiku", "ia:haiku"), ev("e1", "ia_sonnet", "ia:sonnet")])["conf"], MEDIA)
        self.assertEqual(consolidar_campo([ev("e1", "assinatura", "m1"), ev("e1", "ia_sonnet", "ia:sonnet")])["conf"], ALTA)
        self.assertEqual(consolidar_campo([ev("e1", "ia_sonnet", "ia:sonnet"), ev("e2", "assinatura", "m1")])["conf"], BAIXA)


if __name__ == "__main__":
    unittest.main()
