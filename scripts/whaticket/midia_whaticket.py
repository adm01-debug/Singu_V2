"""Anexos do WhaTicket ("nada para trás"): processo separado do download do texto, com estado próprio.

- Lê as mensagens já gravadas em bruto/ (só atendimentos com histórico completo, pelo estado do texto aberto
  SOMENTE para leitura) e baixa cada mediaUrl para a pasta de mídia (pode ser outro disco). Não chama a API do
  WhaTicket enquanto o texto baixa: as URLs são do Google Cloud Storage, assinadas.
- Estado próprio em estado/midia.sqlite (não disputa escrita com o processo do texto).
- Falha volta para a fila: até 3 tentativas com espera. URL expirada (ou falha nas 3) -> depois que o texto
  termina, relê a mensagem na API com GET /tickets/{id}/messages?aroundMessageId=<id> (só GET) para obter URL
  nova e tenta de novo (até 2 renovações).
- Para (sem apagar nada) se o disco da mídia ficar com menos de 30 GB livres, se o disco do arquivo ficar com
  menos de 50 GB ou se passar do teto em GB.
- No fim: relatorio_midia.md (esperado x baixado x falhas definitivas por motivo, GB) e falhas_midia.csv (ids).
"""
from __future__ import annotations

import csv
import datetime as dt
import gzip
import json
import os
import shutil
import sqlite3
import sys
import threading
import time
import urllib.error
import urllib.parse
from collections import Counter
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

from whaticket_api import baixar_arquivo, requisitar
from whaticket_timeline import TIPOS_TEXTO, pasta_contato

GB = 1024 ** 3
ESPERAS = (0, 60, 300)  # espera antes da 1ª, 2ª e 3ª tentativa (por anexo)


def _expirada(url: str) -> bool:
    q = urllib.parse.parse_qs(urllib.parse.urlparse(url or "").query)
    exp = (q.get("Expires") or q.get("X-Goog-Expires") or [""])[0]
    return exp.isdigit() and int(exp) < time.time() + 60


class Midia:
    def __init__(self, raiz: Path, destino: Path, abrir=requisitar, paralelo: int = 12, limite_gb: float = 620,
                 livre_destino_gb: float = 30, livre_raiz_gb: float = 50):
        self.raiz, self.destino, self.abrir, self.paralelo = Path(raiz), Path(destino), abrir, paralelo
        self.destino.mkdir(parents=True, exist_ok=True)
        self.limite, self.livre_dest, self.livre_raiz = limite_gb * GB, livre_destino_gb * GB, livre_raiz_gb * GB
        self.db = sqlite3.connect(self.raiz / "estado/midia.sqlite", check_same_thread=False, isolation_level=None)
        self.trava = threading.Lock()
        self.db.executescript("""
          pragma journal_mode=wal;
          create table if not exists anexos (msg_id text primary key, ticket_id text, pasta text, tipo text, url text,
            caminho text, bytes int, sha256 text, content_type text, status text, motivo text,
            tentativas int default 0, renovacoes int default 0, proxima real default 0, atualizado text);
          create table if not exists varridos (ticket_id text primary key, n int);
          create index if not exists anexos_status on anexos(status);""")
        self.parada = ""
        self.cont = Counter()
        self._baixado = None  # bytes já baixados: soma lida uma vez e depois acumulada (a tabela tem centenas de milhares)
        self._disco_em = 0.0

    def sql(self, q, a=()):
        with self.trava:
            return self.db.execute(q, a).fetchall()

    # ---- descoberta (sem API) ----
    def _tickets_texto(self) -> list[tuple]:
        ro = sqlite3.connect(f"file:{self.raiz / 'estado/estado.sqlite'}?mode=ro", uri=True, timeout=30)
        try:
            return ro.execute("select id, numero, contato_id, grupo, n from tickets where completo = 1 and n > 0").fetchall()
        finally:
            ro.close()

    def _ler(self, tid: str):
        try:
            with gzip.open(self.raiz / f"bruto/mensagens/{tid}.jsonl.gz", "rt", encoding="utf-8") as f:
                for linha in f:
                    yield json.loads(linha)
        except (FileNotFoundError, EOFError, json.JSONDecodeError):
            return

    def descobrir(self) -> int:
        """Registra os anexos de atendimentos novos ou que cresceram. Devolve quantos anexos novos entraram."""
        vistos = dict(self.sql("select ticket_id, n from varridos"))
        novos = 0
        for tid, numero, contato_id, grupo, n in self._tickets_texto():
            if vistos.get(tid) == n:
                continue
            pasta = pasta_contato({"number": numero, "id": contato_id}, bool(grupo))
            for m in self._ler(tid):
                if m.get("mediaType") in TIPOS_TEXTO:
                    continue
                st = "pendente" if m.get("mediaUrl") else "sem_url"
                r = self.sql("""insert into anexos (msg_id, ticket_id, pasta, tipo, url, status, motivo)
                                values (?, ?, ?, ?, ?, ?, ?) on conflict(msg_id) do nothing returning msg_id""",
                             (m["id"], tid, pasta, m.get("mediaType"), m.get("mediaUrl"), st,
                              None if m.get("mediaUrl") else "mensagem sem mediaUrl na API"))
                novos += bool(r)
            self.sql("insert into varridos values (?, ?) on conflict(ticket_id) do update set n = excluded.n", (tid, n))
        return novos

    def importar_amostra(self, estado_texto: Path, pasta_antiga: Path) -> int:
        """Anexos já baixados pelo download integrado (amostra): confere o SHA-256 no destino e marca ok."""
        ro = sqlite3.connect(f"file:{estado_texto}?mode=ro", uri=True)
        linhas = ro.execute("select msg_id, ticket_id, tipo, relativo, bytes, sha256, content_type from midia where relativo is not null").fetchall()
        ro.close()
        n = 0
        for msg, tid, tipo, rel, tam, sha, ctype in linhas:
            caminho = self.destino / Path(rel).relative_to("midia")
            if not caminho.exists() or _sha(caminho) != sha:
                continue
            self.sql("""insert into anexos (msg_id, ticket_id, pasta, tipo, caminho, bytes, sha256, content_type, status, tentativas, atualizado)
                        values (?, ?, ?, ?, ?, ?, ?, ?, 'ok', 1, ?) on conflict(msg_id) do update set caminho = excluded.caminho,
                        bytes = excluded.bytes, sha256 = excluded.sha256, status = 'ok', motivo = null""",
                     (msg, tid, caminho.parent.name, tipo, str(caminho), tam, sha, ctype, _agora()))
            n += 1
        return n

    # ---- download (sem API) ----
    def _espaco_ok(self) -> bool:
        if self.parada:
            return False
        if self._baixado is None:
            self._baixado = self.sql("select coalesce(sum(bytes), 0) from anexos where status = 'ok'")[0][0]
        agora, olhar_disco = time.time(), False
        with self.trava:
            if agora - self._disco_em >= 5:  # espaço em disco: no máximo a cada 5 s, não a cada arquivo
                self._disco_em, olhar_disco = agora, True
        if self._baixado > self.limite:
            self.parada = f"teto de {self.limite / GB:.0f} GB atingido"
        elif olhar_disco and shutil.disk_usage(self.destino).free < self.livre_dest:
            self.parada = f"disco da mídia com menos de {self.livre_dest / GB:.0f} GB livres"
        elif olhar_disco and shutil.disk_usage(self.raiz).free < self.livre_raiz:
            self.parada = f"disco do arquivo com menos de {self.livre_raiz / GB:.0f} GB livres"
        if self.parada:
            print(f"MÍDIA PARADA: {self.parada}", file=sys.stderr, flush=True)
        return not self.parada

    def _um(self, msg, tid, pasta, url, tentativas):
        if not self._espaco_ok():
            return
        if _expirada(url):  # a própria URL diz que venceu: não gasta rede, vai direto para a renovação
            self.sql("update anexos set status = 'expirada', motivo = 'URL assinada expirada', atualizado = ? where msg_id = ?",
                     (_agora(), msg))
            return
        try:
            info = baixar_arquivo(url, str(self.destino / pasta / msg), abrir=self.abrir)
            self.sql("""update anexos set caminho = ?, bytes = ?, sha256 = ?, content_type = ?, status = 'ok', motivo = null,
                        tentativas = ?, atualizado = ? where msg_id = ?""",
                     (info["caminho"], info["bytes"], info["sha256"], info["content_type"], tentativas + 1, _agora(), msg))
            with self.trava:
                self.cont["ok"] += 1
                self.cont["bytes"] += info["bytes"]
                self._baixado = (self._baixado or 0) + info["bytes"]
        except Exception as e:  # noqa: BLE001 — registra e segue; volta na fila
            codigo = getattr(e, "code", "")
            motivo = f"{type(e).__name__} {codigo}".strip()
            if _expirada(url) or codigo in (400, 403) and _expirada(url):
                st, motivo = "expirada", "URL assinada expirada"
            else:
                st = "pendente" if tentativas + 1 < len(ESPERAS) else "falha"
            prox = time.time() + (ESPERAS[tentativas + 1] if tentativas + 1 < len(ESPERAS) else 0)
            self.sql("update anexos set status = ?, motivo = ?, tentativas = ?, proxima = ?, atualizado = ? where msg_id = ?",
                     (st, motivo[:120], tentativas + 1, prox, _agora(), msg))
            with self.trava:
                self.cont["falha_tentativa"] += 1

    def baixar_pendentes(self) -> int:
        fila = self.sql("select msg_id, ticket_id, pasta, url, tentativas from anexos where status = 'pendente' and proxima <= ?",
                        (time.time(),))
        t0, n0, b0 = time.time(), self.cont["ok"], self.cont["bytes"]
        with ThreadPoolExecutor(self.paralelo) as ex:
            for i, _ in enumerate(ex.map(lambda r: self._um(*r), fila), 1):
                if i % 2000 == 0:
                    el = time.time() - t0
                    print(f"mídia: {i}/{len(fila)} nesta rodada · {(self.cont['ok'] - n0) / el * 60:.0f} arquivos/min · "
                          f"{(self.cont['bytes'] - b0) / el / 1e6:.1f} MB/s · total {self.cont['bytes'] / GB:.1f} GB", file=sys.stderr, flush=True)
        return len(fila)

    # ---- URL nova pela API (só GET; só depois que o texto terminou) ----
    def renovar(self, api) -> int:
        alvo = self.sql("select msg_id, ticket_id from anexos where status in ('expirada', 'falha') and renovacoes < 2")
        faltam = {m for m, _ in alvo}
        n = 0
        for msg, tid in alvo:
            if msg not in faltam:  # já renovado pela resposta de uma mensagem vizinha do mesmo atendimento
                continue
            try:
                d = api.get(f"/tickets/{tid}/messages", {"aroundMessageId": msg})
                vizinhas = {m.get("id"): m.get("mediaUrl") for m in d.get("messages") or [] if m.get("mediaUrl")}
                nova = vizinhas.pop(msg, None)
                for vid, vurl in vizinhas.items():  # a mesma resposta traz URL nova de outras mensagens que faltam
                    if vid in faltam and not _expirada(vurl):
                        self.sql("""update anexos set url = ?, status = 'pendente', tentativas = 0, proxima = 0,
                                    renovacoes = renovacoes + 1 where msg_id = ?""", (vurl, vid))
                        faltam.discard(vid)
                        n += 1
            except Exception as e:  # noqa: BLE001
                nova = None
                self.sql("update anexos set motivo = ? where msg_id = ?", (f"renovação: {e}"[:120], msg))
            faltam.discard(msg)
            if nova:
                self.sql("""update anexos set url = ?, status = 'pendente', tentativas = 0, proxima = 0,
                            renovacoes = renovacoes + 1 where msg_id = ?""", (nova, msg))
                n += 1
            else:
                self.sql("update anexos set renovacoes = renovacoes + 1, status = 'falha' where msg_id = ?", (msg,))
        return n

    def ciclo(self, enquanto_pid: int | None, intervalo: int = 300, api=None) -> dict:
        t0 = time.time()
        while True:
            vivo = bool(enquanto_pid) and _vivo(enquanto_pid)
            novos = self.descobrir()
            feitos = self.baixar_pendentes()
            print(f"{_agora()} ciclo: +{novos} anexos descobertos, {feitos} tentados · {self.resumo_curto()}", file=sys.stderr, flush=True)
            if self.parada:
                break
            espera = self.sql("select count(*) from anexos where status = 'pendente'")[0][0]
            if not vivo and not espera:
                break
            time.sleep(intervalo if vivo else min(30, intervalo))
        if api and not self.parada:
            for _ in range(2):
                if not self.renovar(api):
                    break
                while self.sql("select count(*) from anexos where status = 'pendente'")[0][0] and not self.parada:
                    self.baixar_pendentes()
                    time.sleep(5)
        r = self.relatorio()
        r["horas"] = round((time.time() - t0) / 3600, 2)
        return r

    def resumo_curto(self) -> str:
        c = dict(self.sql("select status, count(*) from anexos group by 1"))
        gb = self.sql("select coalesce(sum(bytes), 0) from anexos where status = 'ok'")[0][0] / GB
        return f"ok {c.get('ok', 0)} · pendente {c.get('pendente', 0)} · expirada {c.get('expirada', 0)} · falha {c.get('falha', 0)} · sem_url {c.get('sem_url', 0)} · {gb:.1f} GB"

    def relatorio(self) -> dict:
        st = dict(self.sql("select status, count(*) from anexos group by 1"))
        gb = self.sql("select coalesce(sum(bytes), 0) from anexos where status = 'ok'")[0][0] / GB
        motivos = self.sql("select status, coalesce(motivo, '-'), count(*) from anexos where status <> 'ok' group by 1, 2 order by 3 desc")
        with (self.raiz / "falhas_midia.csv").open("w", newline="", encoding="utf-8") as f:
            w = csv.writer(f)
            w.writerow(["msg_id", "ticket_id", "tipo", "status", "motivo", "tentativas", "renovacoes"])
            w.writerows(self.sql("select msg_id, ticket_id, tipo, status, motivo, tentativas, renovacoes from anexos where status <> 'ok'"))
        total = sum(st.values())
        md = ["# Anexos do WhaTicket", "", f"- Gerado em {_agora()}; destino: {self.destino}",
              f"- Esperados (mensagens com anexo nas conversas baixadas): **{total}**",
              f"- Baixados: **{st.get('ok', 0)}** ({gb:.1f} GB)",
              f"- Não baixados: {total - st.get('ok', 0)} — lista em falhas_midia.csv (só ids)",
              f"- Parada: {self.parada or 'não'}", "", "| status | motivo | anexos |", "|---|---|---:|"]
        md += [f"| {a} | {b} | {c} |" for a, b, c in motivos]
        (self.raiz / "relatorio_midia.md").write_text("\n".join(md) + "\n", encoding="utf-8")
        return {"esperados": total, "baixados": st.get("ok", 0), "gb": round(gb, 2), "por_status": st, "parada": self.parada}


def _sha(p: Path) -> str:
    import hashlib
    h = hashlib.sha256()
    with p.open("rb") as f:
        while b := f.read(1 << 20):
            h.update(b)
    return h.hexdigest()


def _vivo(pid: int) -> bool:
    try:
        os.kill(pid, 0)
        return True
    except OSError:
        return False


def _agora() -> str:
    return dt.datetime.now(dt.timezone.utc).isoformat(timespec="seconds")
