#!/usr/bin/env python3
"""Arquivo COMPLETO do WhaTicket (somente leitura): todos os atendimentos, o histórico inteiro de cada um,
todos os contatos, os anexos e uma timeline por contato para agentes de IA. Nada é excluído nem alterado
no WhaTicket: o cliente HTTP só aceita GET (whaticket_api.requisitar).

Destino (fora de qualquer repositório, pasta 700): ~/projetos/_arquivos/whaticket/
  bruto/atendimentos.jsonl.gz   atendimentos como vieram de GET /tickets (uma linha por listagem)
  bruto/mensagens/<id>.jsonl.gz mensagens de cada atendimento, como vieram da API
  bruto/contatos.jsonl.gz, bruto/usuarios.json, bruto/tags.json
  midia/<telefone>/<id-da-mensagem>.<ext>   anexos (SHA-256 e tamanho no estado)
  estado/estado.sqlite          retomada e modo incremental (rodar de novo só busca o que é novo)
  timeline/<telefone>-<nome>.md|.jsonl, timeline/grupos/..., timeline/INDICE.md, timeline/indice.csv

Uso:
  baixar_conversas_whaticket.py --estimar 60      amostra: baixa 60 atendimentos inteiros e estima totais
  baixar_conversas_whaticket.py                   download completo/incremental (texto + anexos) e timelines
  baixar_conversas_whaticket.py --sem-midia       só texto
  baixar_conversas_whaticket.py --so-midia        só anexos do que já está em bruto/ (sem API; limite 200 GB)
  baixar_conversas_whaticket.py --so-timeline     só regera timelines/índice do que já está no disco
  baixar_conversas_whaticket.py --midia-completa --pasta-midia /mnt/d/Arquivos/WhaTicket/midia --enquanto-pid <pid do texto>
                                                  anexos "nada para trás" (midia_whaticket.py), paralelo ao texto
  baixar_conversas_whaticket.py --exportar-extrator <arq.jsonl.gz>   entrada do scripts/conversas/extrair_conversas.py
Token: WHATICKET_API_TOKEN (ou WHATICKET_MCP_TOKEN) no ambiente; nunca impresso nem gravado.
"""
from __future__ import annotations

import argparse
import gzip
import json
import os
import random
import shutil
import sqlite3
import sys
import threading
import time
from collections import Counter, defaultdict
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
from whaticket_api import Api, baixar_arquivo, requisitar  # noqa: E402
from whaticket_timeline import TIPOS_TEXTO, conferir, escrever_contato, escrever_indice, pasta_contato  # noqa: E402

RAIZ = Path.home() / "projetos/_arquivos/whaticket"
GB = 1024 ** 3


class Estado:
    def __init__(self, arq: Path):
        arq.parent.mkdir(parents=True, exist_ok=True)
        self.db = sqlite3.connect(arq, check_same_thread=False, isolation_level=None)
        self.trava = threading.Lock()
        self.db.executescript("""
          pragma journal_mode=wal;
          create table if not exists tickets (id text primary key, contato_id text, numero text, grupo int, updated_at text,
            sincronizado_em text, completo int default 0, antigo_id text, antigo_at text, novo_id text, novo_at text,
            n int default 0, erro text);
          create table if not exists midia (msg_id text primary key, ticket_id text, tipo text, relativo text, bytes int,
            sha256 text, content_type text, erro text, tentativas int default 0);
          create table if not exists kv (k text primary key, v text);""")

    def sql(self, q: str, a=()):
        with self.trava:
            return self.db.execute(q, a).fetchall()

    def ticket(self, tid: str) -> dict | None:
        r = self.sql("select * from tickets where id = ?", (tid,))
        cols = [c[1] for c in self.sql("pragma table_info(tickets)")]
        return dict(zip(cols, r[0])) if r else None

    def salvar_ticket(self, tid: str, **campos) -> None:
        sets = ", ".join(f"{k} = ?" for k in campos)
        self.sql(f"update tickets set {sets} where id = ?", (*campos.values(), tid))


def _ids_gravados(arq: Path) -> set:
    ids = set()
    if arq.exists():
        try:
            with gzip.open(arq, "rt", encoding="utf-8") as f:
                for linha in f:
                    ids.add(json.loads(linha)["id"])
        except (EOFError, json.JSONDecodeError):
            pass  # página cortada por queda: o que faltou volta na retomada
    return ids


class Arquivo:
    def __init__(self, raiz: Path, api: Api | None, midia: bool = True, limite_midia_gb: float = 200, livre_min_gb: float = 50):
        self.raiz, self.api, self.com_midia = raiz, api, midia
        self.abrir_midia = requisitar
        for p in ("bruto/mensagens", "midia", "estado", "timeline"):
            (raiz / p).mkdir(parents=True, exist_ok=True)
        os.chmod(raiz, 0o700)
        self.est = Estado(raiz / "estado/estado.sqlite")
        self.limite = limite_midia_gb * GB
        self.livre_min = livre_min_gb * GB
        self.midia_parada = ""
        self.cont = Counter()
        self.trava = threading.Lock()

    # ---- listagens ----
    def listar(self) -> list[dict]:
        tickets = []
        with gzip.open(self.raiz / "bruto/atendimentos.jsonl.gz", "at", encoding="utf-8") as f:
            for t in self.api.tickets():
                f.write(json.dumps(t, ensure_ascii=False) + "\n")
                tickets.append(t)
        vistos = {}
        for t in tickets:
            vistos.setdefault(t["id"], t)  # primeira ocorrência = mais atualizada
        for t in vistos.values():
            c = t.get("contact") or {}
            self.est.sql("""insert into tickets (id, contato_id, numero, grupo, updated_at) values (?, ?, ?, ?, ?)
                            on conflict(id) do update set updated_at = excluded.updated_at, contato_id = excluded.contato_id,
                            numero = excluded.numero, grupo = excluded.grupo""",
                         (t["id"], c.get("id"), c.get("number"), int(bool(t.get("isGroup"))), t.get("updatedAt")))
        return list(vistos.values())

    def listar_auxiliares(self) -> dict:
        n = 0
        tmp = self.raiz / "bruto/contatos.jsonl.gz.tmp"
        with gzip.open(tmp, "wt", encoding="utf-8") as f:
            for c in self.api.contatos():
                f.write(json.dumps(c, ensure_ascii=False) + "\n")
                n += 1
        tmp.replace(self.raiz / "bruto/contatos.jsonl.gz")
        sem_permissao = []
        for rota, nome in (("/users", "usuarios"), ("/tags", "tags")):
            try:  # o token pode não ter users:view/tags:view (em 08/12/2026: /users devolve 401)
                (self.raiz / f"bruto/{nome}.json").write_text(json.dumps(self.api.get(rota), ensure_ascii=False), encoding="utf-8")
            except RuntimeError as e:
                sem_permissao.append(f"{rota}: {e}")
        return {"contatos": n, "sem_permissao": sem_permissao}

    # ---- mensagens ----
    def baixar_ticket(self, tid: str) -> int:
        row = self.est.ticket(tid)
        arq = self.raiz / f"bruto/mensagens/{tid}.jsonl.gz"
        ja = _ids_gravados(arq) if (row["n"] or not row["completo"]) else set()
        novas = 0

        def gravar(lote: list[dict]) -> None:
            nonlocal novas
            frescas = [m for m in lote if m["id"] not in ja]
            if not frescas:
                return
            with gzip.open(arq, "at", encoding="utf-8") as f:
                for m in frescas:
                    f.write(json.dumps(m, ensure_ascii=False) + "\n")
            ja.update(m["id"] for m in frescas)
            novas += len(frescas)
            if self.com_midia:
                for m in frescas:
                    if m.get("mediaUrl") and m.get("mediaType") not in TIPOS_TEXTO:
                        self.pool_midia.submit(self.baixar_midia, tid, row, m)

        if not row["novo_id"]:
            d = self.api.mensagens(tid)
            lote = d.get("messages") or []
            gravar(lote)
            if lote:
                self.est.salvar_ticket(tid, novo_id=lote[-1]["id"], novo_at=lote[-1]["createdAt"],
                                       antigo_id=lote[0]["id"], antigo_at=lote[0]["createdAt"])
            if not lote or not d.get("hasMoreBefore"):
                self.est.salvar_ticket(tid, completo=1)
            row = self.est.ticket(tid)
        while not row["completo"]:
            d = self.api.mensagens(tid, {"id": row["antigo_id"], "createdAt": row["antigo_at"]}, "before")
            lote = d.get("messages") or []
            gravar(lote)
            campos = {"antigo_id": lote[0]["id"], "antigo_at": lote[0]["createdAt"]} if lote else {}
            if not lote or not d.get("hasMoreBefore"):
                campos["completo"] = 1
            self.est.salvar_ticket(tid, **campos)
            row = self.est.ticket(tid)
        if row["sincronizado_em"] and row["sincronizado_em"] != row["updated_at"]:  # incremental: só o que é novo
            while True:
                d = self.api.mensagens(tid, {"id": row["novo_id"], "createdAt": row["novo_at"]}, "after")
                lote = d.get("messages") or []
                gravar(lote)
                if lote:
                    self.est.salvar_ticket(tid, novo_id=lote[-1]["id"], novo_at=lote[-1]["createdAt"])
                    row = self.est.ticket(tid)
                if not lote or not d.get("hasMoreAfter"):
                    break
        self.est.salvar_ticket(tid, sincronizado_em=row["updated_at"], n=len(ja), erro=None)
        return novas

    def baixar_midia(self, tid: str, row: dict, m: dict) -> None:
        if self.midia_parada:
            return
        r = self.est.sql("select relativo from midia where msg_id = ?", (m["id"],))
        if r and r[0][0]:
            return
        rel = f"midia/{pasta_contato({'number': row['numero'], 'id': row['contato_id']}, bool(row['grupo']))}/{m['id']}"
        try:
            info = baixar_arquivo(m["mediaUrl"], str(self.raiz / rel), abrir=self.abrir_midia)
            self.est.sql("""insert into midia (msg_id, ticket_id, tipo, relativo, bytes, sha256, content_type, tentativas)
                            values (?, ?, ?, ?, ?, ?, ?, 1) on conflict(msg_id) do update set relativo = excluded.relativo,
                            bytes = excluded.bytes, sha256 = excluded.sha256, content_type = excluded.content_type, erro = null,
                            tentativas = midia.tentativas + 1""",
                         (m["id"], tid, m.get("mediaType"), os.path.relpath(info["caminho"], self.raiz), info["bytes"],
                          info["sha256"], info["content_type"]))
            with self.trava:
                self.cont["midia_ok"] += 1
                self.cont["midia_bytes"] += info["bytes"]
            self._conferir_limite()
        except Exception as e:  # noqa: BLE001 — URL expirada/negada: registra e segue
            self.est.sql("""insert into midia (msg_id, ticket_id, tipo, erro, tentativas) values (?, ?, ?, ?, 1)
                            on conflict(msg_id) do update set erro = excluded.erro, tentativas = midia.tentativas + 1""",
                         (m["id"], tid, m.get("mediaType"), f"{type(e).__name__}: {getattr(e, 'code', '')}"[:120]))
            with self.trava:
                self.cont["midia_falha"] += 1

    def _conferir_limite(self) -> None:
        total = self.est.sql("select coalesce(sum(bytes), 0) from midia")[0][0]
        if total > self.limite:
            self.midia_parada = f"limite de {self.limite / GB:.0f} GB atingido"
        elif shutil.disk_usage(self.raiz).free < self.livre_min:
            self.midia_parada = f"menos de {self.livre_min / GB:.0f} GB livres no disco"
        if self.midia_parada:
            print(f"MÍDIA PARADA: {self.midia_parada}", file=sys.stderr, flush=True)

    def rodar(self, ids: list[str], paralelo: int = 6, rotulo: str = "") -> dict:
        t0, feitos, msgs, ch0 = time.time(), 0, 0, self.api.chamadas
        self.pool_midia = ThreadPoolExecutor(4)

        def um(tid):
            try:
                return self.baixar_ticket(tid)
            except Exception as e:  # noqa: BLE001 — um atendimento com erro não para o lote (retomado na próxima rodada)
                self.est.salvar_ticket(tid, erro=str(e)[:200])
                return 0

        with ThreadPoolExecutor(paralelo) as ex:
            for n in ex.map(um, ids):
                feitos += 1
                msgs += n
                if feitos % 200 == 0:
                    el = time.time() - t0
                    print(f"{rotulo}{feitos}/{len(ids)} atendimentos · {msgs} msgs novas · {self.api.chamadas} chamadas "
                          f"({(self.api.chamadas - ch0) / el * 60:.0f}/min) · mídia {self.cont['midia_ok']} ok / {self.cont['midia_falha']} falha "
                          f"{self.cont['midia_bytes'] / GB:.2f} GB · {el / 60:.0f} min", file=sys.stderr, flush=True)
        self.pool_midia.shutdown(wait=True)
        return {"atendimentos": feitos, "mensagens_novas": msgs, "chamadas": self.api.chamadas, "esperas_429_5xx": self.api.esperas,
                "minutos": round((time.time() - t0) / 60, 1), "midia_ok": self.cont["midia_ok"], "midia_falha": self.cont["midia_falha"],
                "midia_gb": round(self.cont["midia_bytes"] / GB, 3), "midia_parada": self.midia_parada}

    def so_midia(self) -> dict:
        """Baixa os anexos das mensagens já gravadas em bruto/, sem chamar a API (as URLs assinadas valem
        ~44 h a partir da leitura; depois disso a URL nova exige reler as páginas do atendimento)."""
        t0 = time.time()
        self.pool_midia = ThreadPoolExecutor(4)
        feitos = {m for (m,) in self.est.sql("select msg_id from midia where relativo is not null")}
        pendentes = 0
        for tid, numero, contato_id, grupo in self.est.sql("select id, numero, contato_id, grupo from tickets where n > 0"):
            row = {"numero": numero, "contato_id": contato_id, "grupo": grupo}
            for m in self._ler(tid):
                if m.get("mediaUrl") and m.get("mediaType") not in TIPOS_TEXTO and m["id"] not in feitos:
                    pendentes += 1
                    self.pool_midia.submit(self.baixar_midia, tid, row, m)
            if self.midia_parada:
                break
        self.pool_midia.shutdown(wait=True)
        return {"anexos_tentados": pendentes, "ok": self.cont["midia_ok"], "falha": self.cont["midia_falha"],
                "gb": round(self.cont["midia_bytes"] / GB, 3), "midia_parada": self.midia_parada,
                "minutos": round((time.time() - t0) / 60, 1)}

    # ---- timeline e exportação (offline) ----
    def _ler(self, tid: str) -> list[dict]:
        arq = self.raiz / f"bruto/mensagens/{tid}.jsonl.gz"
        out, vistos = [], set()
        try:
            with gzip.open(arq, "rt", encoding="utf-8") as f:
                for linha in f:
                    m = json.loads(linha)
                    if m["id"] not in vistos:
                        vistos.add(m["id"])
                        out.append(m)
        except (FileNotFoundError, EOFError, json.JSONDecodeError):
            pass
        return out

    def _contatos_e_tickets(self):
        contatos = {}
        arq_c = self.raiz / "bruto/contatos.jsonl.gz"
        if arq_c.exists():
            with gzip.open(arq_c, "rt", encoding="utf-8") as f:
                for linha in f:
                    c = json.loads(linha)
                    contatos[c["id"]] = c
        ultimo = {}
        arq_t = self.raiz / "bruto/atendimentos.jsonl.gz"
        if arq_t.exists():
            with gzip.open(arq_t, "rt", encoding="utf-8") as f:
                for linha in f:
                    t = json.loads(linha)
                    ultimo[t["id"]] = t  # a última listagem vale
        return contatos, ultimo

    def gerar_timelines(self) -> dict:
        """Gera tudo em pasta nova, confere contra a atual e só então troca; a anterior fica guardada ao lado."""
        contatos, tickets = self._contatos_e_tickets()
        bruto_u = json.loads((self.raiz / "bruto/usuarios.json").read_text()) if (self.raiz / "bruto/usuarios.json").exists() else {}
        lista_u = bruto_u.get("users", bruto_u) if isinstance(bruto_u, dict) else bruto_u
        usuarios = {u["id"]: u.get("name") for u in lista_u or [] if isinstance(u, dict)}
        arq_n = self.raiz / "usuarios.json"  # nomes lidos uma vez com token de administrador: {"usuarios": [{"id", "nome"}]}
        nomes = {u["id"]: u["nome"].strip() for u in json.loads(arq_n.read_text(encoding="utf-8"))["usuarios"]
                 if (u.get("nome") or "").strip()} if arq_n.exists() else {}
        anexos = {m: {"relativo": r, "erro": e} for m, r, e in self.est.sql("select msg_id, relativo, erro from midia")}
        if (self.raiz / "estado/midia.sqlite").exists():  # anexos do processo de mídia: caminho final (pode ser outro disco)
            ro = sqlite3.connect(f"file:{self.raiz / 'estado/midia.sqlite'}?mode=ro", uri=True)
            for m, cam, st, mot in ro.execute("select msg_id, caminho, status, motivo from anexos"):
                anexos[m] = {"relativo": cam if st == "ok" else None, "erro": None if st == "ok" else f"{st}: {mot or '-'}"}
            ro.close()
        por_contato = defaultdict(list)
        for t in tickets.values():
            por_contato[((t.get("contact") or {}).get("id") or f"t-{t['id']}", bool(t.get("isGroup")))].append(t)
        atual, marca = self.raiz / "timeline", time.strftime("%Y%m%d-%H%M%S")
        destino, indice = self.raiz / f"timeline-nova-{marca}", []
        destino.mkdir()
        for (cid, grupo), ts in por_contato.items():
            contato = {**(ts[0].get("contact") or {}), **contatos.get(cid, {})}
            indice.append(escrever_contato(destino, contato, {t["id"]: self._ler(t["id"]) for t in ts}, usuarios, anexos, grupo, nomes))
        com_ticket = {cid for cid, _ in por_contato}
        for cid, c in contatos.items():
            if cid not in com_ticket:
                indice.append({"contato_id": cid, "numero": c.get("number") or "", "nome": c.get("name") or "", "grupo": False,
                               "md": "", "jsonl": "", "atendimentos": 0, "mensagens": 0, "anexos": 0, "primeira": "", "ultima": ""})
        escrever_indice(destino, indice)
        r = conferir(destino, atual)
        if r["ok"]:
            if atual.exists():
                atual.rename(self.raiz / f"timeline-antes-{marca}")
            destino.rename(atual)
        return {"contatos_no_indice": len(indice), "timelines": len(por_contato), "trocada": r["ok"],
                "pasta": str(atual if r["ok"] else destino), "conferencia": r, "mensagens": r["mensagens"]}

    def exportar_extrator(self, destino: Path) -> int:
        """Formato lido por scripts/conversas (FonteWhaticket): um registro por atendimento, sem grupos."""
        _, tickets = self._contatos_e_tickets()
        destino.parent.mkdir(parents=True, exist_ok=True)
        n = 0
        with gzip.open(destino, "wt", encoding="utf-8") as f:
            for t in tickets.values():
                if t.get("isGroup"):
                    continue
                c, msgs = t.get("contact") or {}, self._ler(t["id"])
                f.write(json.dumps({"ticket_id": t["id"], "numero": c.get("number"), "contato_nome": c.get("name"),
                                    "contato_email": c.get("email"), "criado": t.get("createdAt"), "truncado": False,
                                    "midia": sum(m.get("mediaType") not in TIPOS_TEXTO for m in msgs),
                                    "msgs": [{"de_nos": bool(m.get("fromMe")), "nota": bool(m.get("isNote")), "data": m.get("createdAt"),
                                              "texto": "" if m.get("mediaType") not in TIPOS_TEXTO or m.get("isDeleted") else (m.get("body") or "")}
                                             for m in sorted(msgs, key=lambda x: x.get("createdAt") or "")]}, ensure_ascii=False) + "\n")
                n += 1
        return n


def estimar(arq: Arquivo, tickets: list[dict], n: int) -> dict:
    """Baixa n atendimentos sorteados por inteiro (com anexos) e projeta para o total."""
    amostra = [t["id"] for t in random.Random(42).sample(tickets, min(n, len(tickets)))]
    r = arq.rodar(amostra, rotulo="amostra ")
    msgs = sum(len(arq._ler(t)) for t in amostra)
    tipos = Counter(m.get("mediaType") for t in amostra for m in arq._ler(t) if m.get("mediaType") not in TIPOS_TEXTO)
    ok = arq.est.sql(f"select count(*), coalesce(sum(bytes), 0) from midia where ticket_id in ({','.join('?' * len(amostra))}) and relativo is not null", amostra)[0]
    fator = len(tickets) / max(1, len(amostra))
    bytes_por_anexo = ok[1] / max(1, ok[0])
    total_msgs = msgs * fator
    return {"amostra": len(amostra), "msgs_amostra": msgs, "anexos_amostra": sum(tipos.values()), "tipos": dict(tipos),
            "anexos_baixados_amostra": ok[0], "gb_amostra": round(ok[1] / GB, 3),
            "atendimentos_total": len(tickets), "msgs_total_estimado": round(total_msgs),
            "anexos_total_estimado": round(sum(tipos.values()) * fator),
            "gb_total_estimado": round(sum(tipos.values()) * fator * bytes_por_anexo / GB, 1),
            "horas_texto_estimadas": round((total_msgs / 20 + len(tickets)) / (arq.api.chamadas / max(1e-9, r['minutos'] * 60)) / 3600, 1)
            if r["minutos"] else None, "rodada_amostra": r}


def main() -> int:
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("--raiz", type=Path, default=RAIZ)
    ap.add_argument("--estimar", type=int, metavar="N", help="só a amostra de N atendimentos inteiros + estimativa")
    ap.add_argument("--ids", nargs="*", help="só estes atendimentos (teste)")
    ap.add_argument("--sem-midia", action="store_true")
    ap.add_argument("--limite-midia-gb", type=float, default=200)
    ap.add_argument("--paralelo", type=int, default=6)
    ap.add_argument("--por-segundo", type=float, default=9.0, help="teto de chamadas/s (a API aceita 600/min)")
    ap.add_argument("--so-timeline", action="store_true")
    ap.add_argument("--midia-completa", action="store_true",
                    help="processo de anexos separado (estado/midia.sqlite): ciclos sobre bruto/ sem API; no fim renova URLs (só GET)")
    ap.add_argument("--pasta-midia", type=Path, help="destino dos anexos do --midia-completa (padrão: <raiz>/midia)")
    ap.add_argument("--paralelo-midia", type=int, default=24, help="downloads simultâneos de anexos (GCS, não é a API)")
    ap.add_argument("--enquanto-pid", type=int, help="--midia-completa repete a cada 5 min enquanto este processo (o texto) viver")
    ap.add_argument("--importar-amostra", type=Path, help="pasta antiga dos anexos já baixados (confere SHA-256 e reaproveita)")
    ap.add_argument("--so-midia", action="store_true", help="só os anexos das mensagens já baixadas (sem chamar a API)")
    ap.add_argument("--exportar-extrator", type=Path)
    a = ap.parse_args()
    if a.midia_completa:
        from midia_whaticket import Midia
        md = Midia(a.raiz, a.pasta_midia or a.raiz / "midia", limite_gb=a.limite_midia_gb, paralelo=a.paralelo_midia)
        if a.importar_amostra:
            print(json.dumps({"amostra_importada": md.importar_amostra(a.raiz / "estado/estado.sqlite", a.importar_amostra)}),
                  file=sys.stderr, flush=True)
        tem_token = bool(os.environ.get("WHATICKET_API_TOKEN") or os.environ.get("WHATICKET_MCP_TOKEN"))
        r = md.ciclo(a.enquanto_pid, api=Api(por_segundo=a.por_segundo) if tem_token else None)
        r["timelines"] = Arquivo(a.raiz, None).gerar_timelines()
        print(json.dumps(r, ensure_ascii=False), flush=True)
        return 0
    offline = a.so_timeline or a.exportar_extrator or a.so_midia
    api = None if offline else Api(por_segundo=a.por_segundo, abrir=requisitar)
    arq = Arquivo(a.raiz, api, midia=not a.sem_midia, limite_midia_gb=a.limite_midia_gb)
    if a.so_midia:
        print(json.dumps(arq.so_midia(), ensure_ascii=False), flush=True)
        return 0
    if a.exportar_extrator:
        print(json.dumps({"exportados": arq.exportar_extrator(a.exportar_extrator)}), flush=True)
        return 0
    if not a.so_timeline:
        t0 = time.time()
        tickets = arq.listar()
        print(json.dumps({"atendimentos_listados": len(tickets), "grupos": sum(bool(t.get("isGroup")) for t in tickets),
                          "minutos": round((time.time() - t0) / 60, 1)}), file=sys.stderr, flush=True)
        if a.estimar:
            print(json.dumps(estimar(arq, tickets, a.estimar), ensure_ascii=False), flush=True)
            return 0
        print(json.dumps(arq.listar_auxiliares()), file=sys.stderr, flush=True)
        alvo = a.ids or [r[0] for r in arq.est.sql(
            "select id from tickets where completo = 0 or sincronizado_em is null or sincronizado_em <> updated_at order by grupo, id")]
        print(json.dumps(arq.rodar(alvo, a.paralelo), ensure_ascii=False), flush=True)
    print(json.dumps(arq.gerar_timelines(), ensure_ascii=False), flush=True)
    return 0


if __name__ == "__main__":
    sys.exit(main())
