"""Modo --ia-alvo whaticket-sem-empresa: alvo, montagem do trecho, fila do Sonnet e consolidação, com o cliente da
API simulado (nenhuma chamada real). Rodar: python3 -m unittest discover -s scripts/conversas -p 'test_ia_whaticket.py'
"""
import json
import sys
import tempfile
import unittest
from argparse import Namespace
from pathlib import Path
from types import SimpleNamespace as NS

sys.path.insert(0, str(Path(__file__).resolve().parent))
from candidatos_whaticket import amostra, montar_candidatos  # noqa: E402
from conversas_empresas import IndiceEmpresas  # noqa: E402
from extrair_conversas import Extrator  # noqa: E402
from ia_whaticket import ArquivoWhaticket, carregar_alvos, cnpjs_cliente, dificeis, etapa_whaticket, montar_trecho  # noqa: E402
from test_ia_conversas import cliente  # noqa: E402


def msg(i, autor, texto, **kw):
    return {"id": f"m{i:04d}", "autor": autor, "texto": texto, "data_utc": f"2026-01-01T00:{i // 60:02d}:{i % 60:02d}Z", **kw}


class Trecho(unittest.TestCase):
    def test_inicio_fim_e_marcas(self):
        msgs = [msg(i, "cliente" if i % 2 else "atendente", f"texto {i}") for i in range(100)]
        t, st = montar_trecho(msgs, "Ana - Empresa X", "ana@x.com.br")
        linhas = t.splitlines()
        self.assertEqual(linhas[:2], ["Nome salvo no WhaTicket: Ana - Empresa X", "E-mail: ana@x.com.br"])
        self.assertIn("A: texto 0", linhas)
        self.assertIn("C: texto 39", linhas)
        self.assertNotIn("C: texto 41", linhas)  # miolo fora
        self.assertIn("C: texto 99", linhas)
        self.assertEqual(linhas.count("[...]"), 1)
        self.assertEqual((st["n_msgs"], st["n_cliente"]), (100, 30))

    def test_cliente_tem_prioridade_no_corte(self):
        msgs = [msg(i, "atendente" if i < 5 else "cliente", ("a" if i < 5 else "c") * 250) for i in range(10)]
        t, st = montar_trecho(msgs, max_chars=1400)
        self.assertEqual(st["n_cliente"], 5)
        self.assertNotIn("A: ", t)
        self.assertTrue(t.splitlines()[2] == "[...]")  # as do atendente no começo ficaram de fora

    def test_apagada_nota_e_vazia(self):
        msgs = [msg(0, "cliente", "  "), msg(1, "cliente", "x", apagada=True), msg(2, "atendente", "obs", nota_interna=True)]
        t, st = montar_trecho(msgs)
        self.assertIn("A[nota]: obs", t)
        self.assertEqual(st["n_cliente"], 0)

    def test_cnpj_so_do_cliente(self):
        t = "Nome salvo no WhaTicket: -\nE-mail: -\nA: nosso CNPJ 11.222.333/0001-81\nC: o meu é 11444777000161"
        self.assertEqual(cnpjs_cliente(t), ["11444777000161"])


class Alvo(unittest.TestCase):
    def test_sem_empresa_ou_nome_invalido(self):
        rastro = {"chave": "6299990000", "ids": [7]}
        linhas = [("c1", "Ana", "Lima", None, "e1", rastro),  # completo: fora
                  ("c2", "Ana", "Lima", "", None, rastro),  # sem empresa
                  ("c3", "Sem nome", "", "", "e1", rastro),  # nome inválido
                  ("c4", "5562999", "", "", "e1", rastro),  # nome é número
                  ("c5", "Ana", "", "", None, {})]  # sem chave
        conn = NS(execute=lambda sql: linhas)
        alvos = carregar_alvos(conn)
        self.assertEqual([x["contact_id"] for x in alvos], ["c2", "c3", "c4"])
        self.assertEqual(alvos[0]["ids"], ["7"])


EMPRESAS = [{"id": "e1", "nome_crm": "Metalurgica Exemplo", "cnpj": "11444777000161"},
            {"id": "e2", "nome_crm": "Padaria Sol", "cnpj_base": "1"}, {"id": "e3", "nome_crm": "Padaria Sol Filial", "cnpj_base": "1"},
            {"id": "e4", "nome_crm": "Grupo Alfa"}, {"id": "e5", "nome_crm": "Grupo Alfa"}]


def arquivo(d: Path, conversas: dict) -> ArquivoWhaticket:
    (d / "timeline").mkdir()
    ind = ["contato_id,numero,nome,grupo,md,jsonl,atendimentos,mensagens,anexos,primeira,ultima"]
    for wid, msgs in conversas.items():
        (d / "timeline" / f"{wid}.jsonl").write_text("".join(json.dumps(m) + "\n" for m in msgs))
        ind.append(f"{wid},55,Contato {wid},False,{wid}.md,{wid}.jsonl,1,{len(msgs)},0,,")
    (d / "timeline/indice.csv").write_text("\n".join(ind) + "\n")
    return ArquivoWhaticket(d)


class Etapa(unittest.TestCase):
    def test_haiku_sonnet_consolidacao(self):
        conversas = {"1": [msg(0, "cliente", "Sou a Ana, compradora da Metalurgica Exemplo")],
                     "2": [msg(0, "cliente", "quero 10 canecas pra mim")],
                     "3": [msg(0, "cliente", "aqui é da Padaria Bolo Bom")],
                     "4": [msg(i, "cliente", "y" * 290) for i in range(6)],
                     "5": [msg(0, "atendente", "Olá, tudo bem?")],
                     "6": [msg(0, "cliente", "CNPJ 11.444.777/0001-61")]}
        resp_h = {"1": {"empresa": "Metalurgica Exemplo", "nome": "Ana", "cargo": "Compradora", "confianca": "alta"},
                  "2": {"pessoa_fisica": True, "confianca": "media"},
                  "3": {"empresa": "Padaria Bolo Bom", "confianca": "media"},
                  "4": {"confianca": "nenhuma"},
                  "6": {"confianca": "nenhuma"}}
        resp_s = {"3": {"empresa": "Padaria Bolo Bom", "confianca": "alta"}, "4": {"empresa": "Metalurgica Exemplo", "confianca": "media"}}

        def resposta(r):
            txt = r["params"]["messages"][0]["content"]
            wid = next(k for k, v in conversas.items() if v[0]["texto"] in txt)
            base = {"empresa": "", "cnpj": "", "pessoa_fisica": False, "nome": "", "cargo": "", "prova_empresa": "p",
                    "prova_nome": "p", "prova_cargo": "p", "confianca": "nenhuma"}
            fonte = resp_s if r["params"]["model"] == "claude-sonnet-5-5" else resp_h
            return json.dumps({**base, **fonte.get(wid, {})}), "end_turn"

        cli, lotes = cliente(resposta)
        ind = IndiceEmpresas(EMPRESAS)
        ex = Extrator(ind)
        alvos = [{"contact_id": f"c{i}", "nome": "Sem nome", "nome_valido": False, "cargo": "", "company_id": None,
                  "chave": f"62999900{i:02d}", "ids": [str(i)]} for i in range(1, 7)]
        alvos.append({**alvos[0], "contact_id": "c1b"})  # mesmo número em dois contatos: não é único
        with tempfile.TemporaryDirectory() as d:
            arq = arquivo(Path(d), conversas)
            a = Namespace(ia_max_chars=4000, ia_executar=True, ia_teto_usd=15.0, pasta_ia=Path(d) / "ia")
            r = etapa_whaticket(ex, ind, alvos, arq, a, cliente=cli)
            self.assertEqual(r["info"]["casos_ia"], 5)  # o 5 nunca escreveu
            self.assertEqual(r["info"]["cnpj_no_trecho_casado"], 1)
            self.assertEqual(r["info"]["casos_sonnet_enviados"], 2)  # 3 (fora do Singu) e 4 (longa sem resposta)
            enviados = [x["params"] for x in lotes.enviados]
            self.assertTrue(all(p["output_config"]["format"]["schema"]["properties"]["pessoa_fisica"] for p in enviados))
            singu = {"contato_por_tel": {"6299990001": {"c1", "c1b"}}}
            linhas, cont = montar_candidatos(alvos, ex.finalizar(), r["extra"], singu, ind)
            am = amostra(linhas, alvos, arq)
        por = {(x["contact_id"], x["campo"]): x for x in linhas}
        self.assertEqual((por["c1", "empresa"]["confianca"], por["c1", "empresa"]["aplicavel_media"]), ("baixa", "nao"))  # só Haiku
        self.assertEqual(por["c1", "nome"]["contato_unico"], "nao")
        self.assertEqual((por["c2", "empresa"]["situacao"], por["c2", "empresa"]["confianca"]), ("pessoa_fisica", "baixa"))
        self.assertEqual((por["c3", "empresa"]["situacao"], por["c3", "empresa"]["confianca"]), ("fora_do_singu", "média"))
        self.assertEqual((por["c4", "empresa"]["company_id"], por["c4", "empresa"]["confianca"],
                          por["c4", "empresa"]["aplicavel_media"]), ("e1", "média", "sim"))  # Sonnet sozinho = média
        self.assertEqual((por["c6", "empresa"]["company_id"], por["c6", "empresa"]["fontes"]), ("e1", "cnpj"))
        self.assertEqual(cont["empresa|sem_resposta"], 1)  # c5
        self.assertEqual(sorted(x["contact_id"] for x in am), ["c4", "c6"])

    def test_fila_do_sonnet(self):
        ind = IndiceEmpresas(EMPRESAS)
        st = {p: {"chars_cliente": c} for p, c in (("a", 100), ("b", 2000), ("c", 100), ("d", 100), ("e", 100), ("f", 3000))}
        haiku = {"a": {"empresa": "Grupo Alfa", "confianca": "alta"}, "c": {"empresa": "Loja Nova", "confianca": "media"},
                 "d": {"nome": "Ana", "confianca": "baixa"}, "e": {"empresa": "Metalurgica Exemplo", "confianca": "alta"}}
        self.assertEqual(dificeis(dict.fromkeys(st, "t"), haiku, ind, st), ["a", "d", "f", "b", "c"])


if __name__ == "__main__":
    unittest.main()
