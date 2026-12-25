"""Provedor copilot da etapa de IA, com o portão simulado (nenhuma chamada real). Rodar:
python3 -m unittest discover -s scripts/conversas -p 'test_ia_copilot.py'
"""
import json
import sys
import tempfile
import unittest
from pathlib import Path
from unittest import mock

sys.path.insert(0, str(Path(__file__).resolve().parent))
import ia_copilot as IC  # noqa: E402
from ia_conversas import ESQUEMA, FLASH, EtapaIA, chave_caso, requisicao  # noqa: E402


def resposta_portao(conteudo: str, motivo: str = "stop") -> dict:
    return {"model": FLASH, "choices": [{"message": {"content": conteudo}, "finish_reason": motivo}],
            "usage": {"prompt_tokens": 100, "completion_tokens": 20}}


class FakeCliente(IC.ClienteCopilot):
    def __init__(self, responder):
        with mock.patch.dict("os.environ", {"IA_COPILOT_TOKEN": "x"}):
            super().__init__(paralelo=2)
        self.responder, self.corpos = responder, []

    def chat(self, corpo):
        self.corpos.append(corpo)
        return self.responder(corpo)


class TestCorpo(unittest.TestCase):
    def test_modelo_fixo_esquema_no_prompt_e_json(self):
        r = requisicao("id1", "claude-sonnet-5-5", "trecho X")
        c = IC.corpo_chat(r["params"])
        self.assertEqual(c["model"], FLASH)  # nunca outro modelo, mesmo pedindo Sonnet
        self.assertEqual(c["response_format"], {"type": "json_object"})
        self.assertFalse(c["enable_thinking"])
        self.assertIn('"confianca"', c["messages"][0]["content"])
        self.assertIn("trecho X", c["messages"][1]["content"])

    def test_system_em_blocos_com_cache(self):
        p = {"system": [{"type": "text", "text": "INSTR", "cache_control": {"type": "ephemeral"}}],
             "messages": [{"role": "user", "content": "oi"}], "max_tokens": 10}
        self.assertEqual(IC.corpo_chat(p)["messages"][0]["content"], "INSTR")

    def test_resultado_erro_e_corte(self):
        self.assertEqual(IC.resultado("a", None).result.type, "errored")
        r = IC.resultado("b", resposta_portao("{}", "length"))
        self.assertEqual(r.result.message.stop_reason, "max_tokens")
        self.assertEqual(r.result.message.usage.input_tokens, 100)


class TestEtapa(unittest.TestCase):
    def test_um_nivel_cache_e_modelo_real(self):
        ok = {"nome": "Carla", "empresa": "Sicoob X", "cargo": "compradora", "prova": "aqui é a Carla", "confianca": "alta"}
        cli = FakeCliente(lambda c: resposta_portao(json.dumps(ok)) if "Carla" in c["messages"][1]["content"] else None)
        with tempfile.TemporaryDirectory() as d:
            etapa = EtapaIA(cli, Path(d), teto_usd=1.0)
            casos = {("tel", "1"): "aqui é a Carla", ("tel", "2"): "sem resposta"}
            r = etapa.rodar("haiku", casos)
            self.assertEqual(list(r), [("tel", "1")])
            self.assertEqual(etapa.cache[chave_caso(("tel", "1"), "aqui é a Carla", FLASH)]["modelo"], FLASH)
            self.assertEqual(etapa.gasto["haiku"]["nao_vieram"], 1)  # erro do portão não entra no cache: vai de novo
            self.assertEqual(etapa.rodar("sonnet", casos), {})  # um modelo só: sem 2º nível
            n = len(cli.corpos)
            etapa2 = EtapaIA(cli, Path(d), teto_usd=1.0)
            etapa2.rodar("haiku", casos)
            self.assertEqual(len(cli.corpos), n + 1)  # só o que faltou vai de novo
            self.assertGreater(etapa2.total_gasto(), 0)

    def test_esquema_valido(self):
        self.assertIn("confianca", ESQUEMA["properties"])


if __name__ == "__main__":
    unittest.main()
