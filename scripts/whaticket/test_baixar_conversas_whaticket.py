"""Testes do arquivo do WhaTicket (servidor simulado; nada real). Rodar:
python3 -m unittest scripts/whaticket/test_baixar_conversas_whaticket.py
Teste com a API real (3 atendimentos pequenos, só leitura): WHATICKET_TESTE_REAL=1 e o token no ambiente.
"""
import gzip
import hashlib
import io
import json
import os
import sys
import tempfile
import unittest
import urllib.error
import urllib.parse
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
import whaticket_api as W  # noqa: E402
from baixar_conversas_whaticket import Arquivo  # noqa: E402
from whaticket_timeline import hora_local, linha_md, normalizar, relativo_midia, sanitizar  # noqa: E402


class Resp(io.BytesIO):
    def __init__(self, dados: bytes, ctype="application/json"):
        super().__init__(dados)
        self.headers = {"Content-Type": ctype}


class Servidor:
    """Simula GET /tickets, /contacts, /users, /tags e /tickets/{id}/messages (20 por página)."""

    def __init__(self, n_msgs=45, falhar_na_chamada=None):
        self.msgs = [{"id": f"m{i:03d}", "body": f"texto {i}", "fromMe": i % 2 == 0, "isNote": False, "isDeleted": False,
                      "mediaType": "image" if i == 7 else None, "mediaUrl": "https://gcs/x.png?Signature=1" if i == 7 else None,
                      "ack": 3, "userId": "u1" if i % 2 == 0 else None, "createdAt": f"2026-01-01T{10 + i // 60:02d}:{i % 60:02d}:00.000Z"}
                     for i in range(n_msgs)]
        self.updated = "2026-01-02T00:00:00.000Z"
        self.metodos, self.chamadas, self.falhar = [], 0, falhar_na_chamada

    def __call__(self, metodo, url, headers=None, timeout=120):
        self.metodos.append(metodo)
        if url.startswith("https://gcs/"):
            return Resp(b"\xff\xd8imagem", "image/jpeg")
        self.chamadas += 1
        if self.falhar and self.chamadas == self.falhar:
            raise urllib.error.HTTPError(url, 400, "queda simulada", {}, None)
        u = urllib.parse.urlparse(url)
        q = {k: v[0] for k, v in urllib.parse.parse_qs(u.query).items()}
        caminho = u.path.replace("/api/v1", "")
        if caminho == "/tickets":
            t = [{"id": "t1", "isGroup": False, "updatedAt": self.updated, "createdAt": "2026-01-01T00:00:00Z",
                  "contact": {"id": "c1", "name": "Ana Teste", "number": "5562999990000", "email": None, "tags": []}},
                 {"id": "t2", "isGroup": False, "updatedAt": "2025-01-01T00:00:00Z", "createdAt": "2025-01-01T00:00:00Z",
                  "contact": {"id": "c2", "name": "Bruno", "number": "5562988880000"}}]
            return Resp(json.dumps({"tickets": t[:1] if "cursorId" not in q else t[1:], "hasMore": "cursorId" not in q}).encode())
        if caminho == "/contacts":
            pg = int(q.get("pageNumber", 1))
            return Resp(json.dumps({"contacts": [{"id": f"k{pg}", "name": "x"}], "hasMore": pg < 3}).encode())
        if caminho in ("/users", "/tags"):
            return Resp(json.dumps({"users": [{"id": "u1", "name": "Joana"}]} if caminho == "/users" else {"tags": []}).encode())
        tid = caminho.split("/")[2]
        lista = self.msgs if tid == "t1" else self.msgs[:3]
        if "cursorId" not in q:
            pag = lista[-20:]
            return Resp(json.dumps({"messages": pag, "hasMoreBefore": len(lista) > 20, "hasMoreAfter": False}).encode())
        i = next(k for k, m in enumerate(lista) if m["id"] == q["cursorId"])
        pag = lista[max(0, i - 20):i] if q.get("direction", "before") == "before" else lista[i + 1:i + 21]
        return Resp(json.dumps({"messages": pag, "hasMoreBefore": i - 20 > 0, "hasMoreAfter": i + 21 < len(lista)}).encode())


def novo_arquivo(raiz, srv):
    arq = Arquivo(Path(raiz), W.Api("tok", por_segundo=1000, abrir=srv))
    arq.abrir_midia = srv
    return arq


def linhas(raiz, tid):
    with gzip.open(Path(raiz) / f"bruto/mensagens/{tid}.jsonl.gz", "rt") as f:
        return [json.loads(x)["id"] for x in f]


class SoGet(unittest.TestCase):
    def test_recusa_metodo_que_nao_e_get(self):
        for metodo in ("POST", "PUT", "PATCH", "DELETE", "HEAD"):
            with self.assertRaises(W.SoLeitura):
                W.requisitar(metodo, "https://api.whaticket.com/api/v1/tickets")

    def test_tudo_sai_como_get(self):
        srv = Servidor()
        with tempfile.TemporaryDirectory() as d:
            arq = novo_arquivo(d, srv)
            arq.listar()
            arq.listar_auxiliares()
            arq.rodar(["t1", "t2"])
        self.assertTrue(srv.metodos)
        self.assertEqual(set(srv.metodos), {"GET"})


class Download(unittest.TestCase):
    def test_paginacao_completa_e_midia(self):
        srv = Servidor(45)
        with tempfile.TemporaryDirectory() as d:
            arq = novo_arquivo(d, srv)
            self.assertEqual(len(arq.listar()), 2)  # 2 páginas de /tickets
            self.assertEqual(arq.listar_auxiliares(), {"contatos": 3, "sem_permissao": []})  # 3 páginas de /contacts
            r = arq.rodar(["t1", "t2"])
            self.assertEqual(sorted(linhas(d, "t1")), [m["id"] for m in srv.msgs])
            self.assertEqual(len(linhas(d, "t2")), 3)
            self.assertEqual(arq.est.ticket("t1")["completo"], 1)
            rel, sha, n = arq.est.sql("select relativo, sha256, bytes from midia where msg_id = 'm007'")[0]
            self.assertEqual(rel, "midia/5562999990000/m007.jpg")
            self.assertEqual((sha, n), (hashlib.sha256(b"\xff\xd8imagem").hexdigest(), 8))
            self.assertEqual(r["midia_ok"], 1)
            t = arq.gerar_timelines()
            self.assertEqual(t["mensagens"], 48)
            md = (Path(d) / "timeline/5562999990000-ana-teste.md").read_text()
            self.assertIn("Atendente Joana", md)
            self.assertIn("[anexo: image, midia/5562999990000/m007.jpg]", md)
            self.assertTrue((Path(d) / "timeline/INDICE.md").exists())
            self.assertEqual(oct(os.stat(d).st_mode)[-3:], "700")

    def test_retomada_sem_duplicar_e_incremental(self):
        srv = Servidor(45, falhar_na_chamada=5)  # cai no meio do t1
        with tempfile.TemporaryDirectory() as d:
            arq = novo_arquivo(d, srv)
            arq.listar()
            arq.rodar(["t1"])
            self.assertEqual(arq.est.ticket("t1")["completo"], 0)
            antes = srv.chamadas
            arq.rodar(["t1"])  # retoma de onde parou
            self.assertEqual(sorted(linhas(d, "t1")), [m["id"] for m in srv.msgs])  # sem duplicar
            self.assertLessEqual(srv.chamadas - antes, 2)
            srv.msgs += [{**srv.msgs[1], "id": f"n{i}", "createdAt": f"2026-01-03T00:0{i}:00.000Z"} for i in range(3)]
            srv.updated = "2026-01-03T00:05:00.000Z"
            arq.listar()
            antes = srv.chamadas
            self.assertEqual(arq.rodar(["t1"])["mensagens_novas"], 3)  # só o que é novo
            self.assertEqual(srv.chamadas - antes, 1)
            self.assertEqual(len(linhas(d, "t1")), 48)


    def test_so_midia_depois_do_texto(self):
        srv = Servidor(45)
        with tempfile.TemporaryDirectory() as d:
            arq = novo_arquivo(d, srv)
            arq.com_midia = False
            arq.listar()
            arq.rodar(["t1"])
            self.assertEqual(arq.est.sql("select count(*) from midia")[0][0], 0)
            antes = srv.chamadas
            arq2 = Arquivo(Path(d), None)
            arq2.abrir_midia = srv
            self.assertEqual(arq2.so_midia()["ok"], 1)
            self.assertEqual(srv.chamadas, antes)  # nenhuma chamada à API
            self.assertEqual(arq2.so_midia()["anexos_tentados"], 0)  # já baixado não repete


class Timeline(unittest.TestCase):
    def test_campos_novos_sem_mexer_nos_antigos(self):
        m = {"id": "1", "createdAt": "2026-01-01T15:00:00Z", "fromMe": True, "userId": "1a2b3c4d-5e6f", "mediaType": "image"}
        n = normalizar(m, "t", {}, {"1": {"relativo": "/mnt/d/Arquivos/WhaTicket/midia/5562/1.jpg"}}, {"1a2b3c4d-5e6f": "Joana"})
        self.assertEqual((n["atendente"], n["atendente_id"], n["atendente_nome"]), ("usuário 1a2b3c4d", "1a2b3c4d-5e6f", "Joana"))
        self.assertEqual((n["anexo"], n["anexo_relativo"]), ("/mnt/d/Arquivos/WhaTicket/midia/5562/1.jpg", "5562/1.jpg"))
        self.assertIn("Atendente Joana (1a2b3c4d)", linha_md(n))
        sem = normalizar({**m, "fromMe": False}, "t", {}, {}, {})
        self.assertEqual((sem["atendente"], sem["atendente_id"], sem["atendente_nome"], sem["anexo_relativo"]), (None,) * 4)
        self.assertEqual(relativo_midia("midia/5562/1.jpg"), "5562/1.jpg")

    def test_troca_so_depois_de_conferir(self):
        srv = Servidor(45)
        with tempfile.TemporaryDirectory() as d:
            arq = novo_arquivo(d, srv)
            arq.listar()
            arq.rodar(["t1", "t2"])
            self.assertTrue(arq.gerar_timelines()["trocada"])
            srv.msgs += [{**srv.msgs[1], "id": "n0", "createdAt": "2026-01-03T00:00:00.000Z"}]
            srv.updated = "2026-01-03T00:05:00.000Z"
            arq.listar()
            arq.rodar(["t1"])
            r = arq.gerar_timelines()
            c = r["conferencia"]
            self.assertEqual((r["trocada"], c["mensagens"], c["fora_de_ordem"], c["repetidas"], c["conversas_novas_ou_maiores"]),
                             (True, 49, 0, 0, 1))
            self.assertEqual(len(list(Path(d).glob("timeline-antes-*"))), 1)  # a anterior fica guardada
            atual = (Path(d) / "timeline/indice.csv").read_text()
            (Path(d) / "bruto/mensagens/t2.jsonl.gz").rename(Path(d) / "t2.fora")  # conversa que sumiria
            r = arq.gerar_timelines()
            self.assertFalse(r["trocada"])
            self.assertEqual(len(r["conferencia"]["conversas_que_perderam_mensagem"]), 1)
            self.assertEqual((Path(d) / "timeline/indice.csv").read_text(), atual)

    def test_formatacao(self):
        self.assertEqual(hora_local("2026-01-01T15:00:00.000Z"), "2026-01-01 12:00")
        self.assertEqual(sanitizar("Ana Lúcia / Compras"), "ana-lucia-compras")
        m = {"id": "1", "createdAt": "2026-01-01T15:00:00Z", "fromMe": True, "userId": "u1", "isNote": True,
             "isDeleted": False, "body": "linha 1\nlinha 2", "mediaType": None}
        self.assertEqual(linha_md(normalizar(m, "t", {"u1": "Joana"}, {})),
                         "2026-01-01 12:00 — Atendente Joana — [nota interna] linha 1 ⏎ linha 2")
        m2 = {**m, "fromMe": False, "isNote": False, "isDeleted": True, "body": "", "mediaType": "audio"}
        self.assertEqual(linha_md(normalizar(m2, "t", {}, {"1": {"erro": "HTTPError: 403"}})),
                         "2026-01-01 12:00 — Cliente — [apagada] [anexo: audio, não baixado: HTTPError: 403]")


@unittest.skipUnless(os.environ.get("WHATICKET_TESTE_REAL") and (os.environ.get("WHATICKET_API_TOKEN") or os.environ.get("WHATICKET_MCP_TOKEN")),
                     "teste real desligado (WHATICKET_TESTE_REAL=1 + token)")
class Real(unittest.TestCase):
    def test_tres_atendimentos_pequenos_batem_com_a_api(self):
        api = W.Api(por_segundo=5)
        pequenos = []
        for t in api.tickets("closed"):
            d = api.mensagens(t["id"])
            if not d.get("hasMoreBefore") and 0 < len(d.get("messages") or []) < 20 and not t.get("isGroup"):
                pequenos.append((t["id"], len(d["messages"])))
            if len(pequenos) == 3:
                break
        with tempfile.TemporaryDirectory() as dd:
            arq = Arquivo(Path(dd), api, midia=False)
            arq.listar()
            arq.rodar([t for t, _ in pequenos])
            for tid, n in pequenos:
                self.assertEqual(len(set(linhas(dd, tid))), n)


if __name__ == "__main__":
    unittest.main()


class MidiaCompleta(unittest.TestCase):
    """Processo de anexos separado: estado próprio, fila de nova tentativa, URL expirada renovada pela API."""

    def montar(self, d):
        import midia_whaticket as M
        from baixar_conversas_whaticket import Estado
        M.ESPERAS = (0, 0, 0)
        est = Estado(Path(d) / "estado/estado.sqlite")
        est.sql("insert into tickets (id, contato_id, numero, grupo, completo, n) values ('t1', 'c1', '5562999990000', 0, 1, 4)")
        (Path(d) / "bruto/mensagens").mkdir(parents=True)
        msgs = [{"id": "ok1", "mediaType": "image", "mediaUrl": "https://gcs/ok1?Expires=9999999999"},
                {"id": "inst", "mediaType": "audio", "mediaUrl": "https://gcs/inst?Expires=9999999999"},
                {"id": "venc", "mediaType": "document", "mediaUrl": "https://gcs/venc?Expires=1"},
                {"id": "txt", "mediaType": None, "body": "oi"}]
        with gzip.open(Path(d) / "bruto/mensagens/t1.jsonl.gz", "wt") as f:
            for m in msgs:
                f.write(json.dumps(m) + "\n")
        falhas = {"inst": 2}

        def abrir(metodo, url, headers=None, timeout=120):
            self.assertEqual(metodo, "GET")
            self.assertNotIn("Authorization", headers or {})  # o token da API nunca vai para o GCS
            msg = urllib.parse.urlparse(url).path.strip("/")
            if "Expires=1" in url:
                raise urllib.error.HTTPError(url, 400, "expirada", {}, None)
            if falhas.get(msg):
                falhas[msg] -= 1
                raise urllib.error.HTTPError(url, 503, "instável", {}, None)
            return Resp(b"conteudo-" + msg.encode(), "application/pdf" if msg.startswith("venc") else "image/jpeg")
        return M, abrir

    def test_ciclo_completo_nada_para_tras(self):
        with tempfile.TemporaryDirectory() as d, tempfile.TemporaryDirectory() as destino:
            M, abrir = self.montar(d)
            md = M.Midia(Path(d), Path(destino), abrir=abrir, paralelo=2)

            class ApiFalsa:
                def get(self, caminho, params):
                    return {"messages": [{"id": params["aroundMessageId"], "mediaUrl": "https://gcs/venc-novo?Expires=9999999999"}]}
            r = md.ciclo(None, intervalo=0, api=ApiFalsa())
            self.assertEqual((r["esperados"], r["baixados"]), (3, 3))  # a mensagem de texto não conta
            cam = md.sql("select caminho, sha256 from anexos where msg_id = 'venc'")[0]
            self.assertTrue(cam[0].startswith(destino) and cam[0].endswith("/5562999990000/venc.pdf"))
            self.assertEqual(cam[1], hashlib.sha256(b"conteudo-venc-novo").hexdigest())
            self.assertEqual(md.sql("select tentativas from anexos where msg_id = 'inst'")[0][0], 3)
            self.assertTrue((Path(d) / "relatorio_midia.md").exists())
            self.assertEqual(md.descobrir(), 0)  # rodar de novo não duplica

    def test_expirada_sem_rede_e_vizinhas_numa_chamada(self):
        with tempfile.TemporaryDirectory() as d, tempfile.TemporaryDirectory() as destino:
            M, abrir = self.montar(d)
            pedidos = []

            def abrir_contando(metodo, url, headers=None, timeout=120):
                pedidos.append(url)
                return abrir(metodo, url, headers, timeout)
            md = M.Midia(Path(d), Path(destino), abrir=abrir_contando, paralelo=1)
            md.descobrir()
            md.sql("update anexos set status = 'expirada', url = 'https://gcs/ok1?Expires=1' where msg_id = 'ok1'")
            md.baixar_pendentes()
            self.assertFalse([u for u in pedidos if "Expires=1" in u])  # URL vencida não vai para a rede
            chamadas = []

            class ApiFalsa:
                def get(self, caminho, params):
                    chamadas.append(params["aroundMessageId"])
                    return {"messages": [{"id": "ok1", "mediaUrl": "https://gcs/ok1?Expires=9999999999"},
                                         {"id": "venc", "mediaUrl": "https://gcs/venc-novo?Expires=9999999999"}]}
            self.assertEqual(md.renovar(ApiFalsa()), 2)
            self.assertEqual(len(chamadas), 1)  # as duas renovadas pela mesma resposta
            md.baixar_pendentes()
            self.assertEqual(md.sql("select msg_id from anexos where status = 'ok' order by 1"), [('ok1',), ('venc',)])

    def test_para_sem_espaco(self):
        with tempfile.TemporaryDirectory() as d, tempfile.TemporaryDirectory() as destino:
            M, abrir = self.montar(d)
            md = M.Midia(Path(d), Path(destino), abrir=abrir, livre_destino_gb=10 ** 6)
            r = md.ciclo(None, intervalo=0)
            self.assertEqual(r["baixados"], 0)
            self.assertIn("disco da mídia", r["parada"])
