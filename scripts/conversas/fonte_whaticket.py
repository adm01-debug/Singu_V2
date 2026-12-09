"""WhaTicket (API REST pública, só GET): baixa os atendimentos e o histórico de mensagens para cache local.

Contrato (openapi.json da própria API, conferido em 08/12/2026):
  GET /tickets?status=open,pending,closed  100 por página, do mais atualizado; próxima página com
      cursorUpdatedAt + cursorId do ÚLTIMO da página (os dois juntos)
  GET /tickets/{id}/messages               20 por página em ordem cronológica; sem cursor = as 20 mais
      novas; para trás: cursor (createdAt) + cursorId do PRIMEIRO da página, direction=before; hasMoreBefore
  Limite: 600 requisições por minuto (cabeçalhos X-RateLimit-*). Aqui: no máximo 9/s, espera em 429.
  Medido em 08/12/2026: 25.383 atendimentos (um por contato, histórico inteiro; 42 grupos); nos 40 mais
  movimentados a mediana é ~490 mensagens (25 páginas). Histórico completo de todos passa de 1 milhão de
  chamadas (> 1 dia); o padrão é paginas_inicio=2 (as 40 primeiras mensagens + as 20 mais novas: 3 chamadas).
Token: WHATICKET_API_TOKEN (ou WHATICKET_MCP_TOKEN) do ambiente — nunca impresso nem gravado.
Cache (pasta 700, fora do repositório): tickets.jsonl.gz (metadados + contato) e mensagens.jsonl.gz
(um registro por atendimento: mensagens sem mídia; mídia só contada). Retoma de onde parou.
"""
from __future__ import annotations

import gzip
import json
import os
import re
import sys
import threading
import time
import urllib.error
import urllib.parse
import urllib.request
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

BASE = "https://api.whaticket.com/api/v1"
TIPOS_TEXTO = {None, "", "chat", "text", "conversation", "extendedText", "extendedTextMessage"}


class Cliente:
    def __init__(self, token: str, por_segundo: float = 8.0):
        self._token = token
        self._intervalo = 1.0 / por_segundo
        self._trava = threading.Lock()
        self._proxima = 0.0
        self.chamadas = 0
        self.esperas_429 = 0

    def get(self, caminho: str, params: dict | None = None) -> dict:
        url = f"{BASE}{caminho}" + (f"?{urllib.parse.urlencode(params)}" if params else "")
        for tentativa in range(8):
            with self._trava:
                agora = time.monotonic()
                espera = max(0.0, self._proxima - agora)
                self._proxima = max(agora, self._proxima) + self._intervalo
            time.sleep(espera)
            req = urllib.request.Request(url, headers={"Authorization": f"Bearer {self._token}", "Accept": "application/json",
                                                       "User-Agent": "singu-extrator/1.0"})
            try:
                self.chamadas += 1
                with urllib.request.urlopen(req, timeout=60) as r:
                    return json.load(r)
            except urllib.error.HTTPError as e:
                if e.code == 429 or e.code >= 500:
                    self.esperas_429 += e.code == 429
                    reset = e.headers.get("Retry-After") or ""
                    time.sleep(min(60, int(reset)) if reset.isdigit() else 2 ** min(tentativa, 5))
                    continue
                raise RuntimeError(f"WhaTicket HTTP {e.code} em {caminho.split('/')[1]}") from None
            except (urllib.error.URLError, TimeoutError):
                time.sleep(2 ** min(tentativa, 5))
        raise RuntimeError("WhaTicket não respondeu")


def _ler(arq: Path):
    if not arq.exists():
        return
    with gzip.open(arq, "rt", encoding="utf-8") as f:
        for linha in f:
            try:
                yield json.loads(linha)
            except json.JSONDecodeError:  # última linha cortada por interrupção: ignora
                return


def listar_tickets(cli: Cliente, pasta: Path) -> int:
    arq, estado = pasta / "tickets.jsonl.gz", pasta / "tickets.estado.json"
    st = json.loads(estado.read_text()) if estado.exists() else {}
    if st.get("fim"):
        return sum(1 for _ in _ler(arq))
    params = {"status": "open,pending,closed"}
    if st.get("cursorId"):
        params.update(cursorUpdatedAt=st["cursorUpdatedAt"], cursorId=st["cursorId"])
    with gzip.open(arq, "at", encoding="utf-8") as f:
        while True:
            d = cli.get("/tickets", params)
            for t in d.get("tickets") or []:
                c = t.get("contact") or {}
                f.write(json.dumps({"id": t["id"], "status": t.get("status"), "channel": t.get("channel"),
                                    "isGroup": bool(t.get("isGroup")), "createdAt": t.get("createdAt"),
                                    "updatedAt": t.get("updatedAt"), "contato": {k: c.get(k) for k in ("id", "name", "number", "email")}},
                                   ensure_ascii=False) + "\n")
            ult = (d.get("tickets") or [None])[-1]
            if not d.get("hasMore") or not ult:
                break
            params.update(cursorUpdatedAt=ult["updatedAt"], cursorId=ult["id"])
            f.flush()
            estado.write_text(json.dumps({"cursorUpdatedAt": ult["updatedAt"], "cursorId": ult["id"]}))
    estado.write_text(json.dumps({"fim": True}))
    return sum(1 for _ in _ler(arq))


def _guardar(msgs: dict, lote: list) -> int:
    midia = 0
    for m in lote:
        if m.get("isDeleted") or m["id"] in msgs:
            continue
        eh_midia = m.get("mediaType") not in TIPOS_TEXTO
        midia += eh_midia
        msgs[m["id"]] = {"de_nos": bool(m.get("fromMe")), "nota": bool(m.get("isNote")), "data": m.get("createdAt"),
                         "texto": "" if eh_midia else (m.get("body") or "")}
    return midia


def historico(cli: Cliente, ticket_id: str, paginas_max: int, paginas_inicio: int | None = None) -> dict:
    """Histórico do atendimento. paginas_inicio=None: tudo, do mais novo para trás, até paginas_max.
    paginas_inicio=K: só as K primeiras páginas (quem é o cliente costuma aparecer no começo) + a mais
    nova — 'truncado' diz se ficou miolo sem ler. Página mais antiga: cursor no ano 1970 com direction=after."""
    msgs, midia, url = {}, 0, f"/tickets/{ticket_id}/messages"
    d = cli.get(url)
    lote = d.get("messages") or []
    midia += _guardar(msgs, lote)
    if paginas_inicio is None:
        for _ in range(paginas_max - 1):
            if not d.get("hasMoreBefore") or not lote:
                break
            d = cli.get(url, {"cursor": lote[0]["createdAt"], "cursorId": lote[0]["id"], "direction": "before"})
            lote = d.get("messages") or []
            midia += _guardar(msgs, lote)
        truncado = bool(d.get("hasMoreBefore") and lote)
    else:
        truncado = False
        if d.get("hasMoreBefore") and lote:
            mais_nova = lote
            cur = {"cursor": "1970-01-01T00:00:00.000Z", "cursorId": "00000000-0000-0000-0000-000000000000", "direction": "after"}
            for _ in range(paginas_inicio):
                d = cli.get(url, cur)
                lote = d.get("messages") or []
                novos = [m for m in lote if m["id"] not in msgs]
                midia += _guardar(msgs, lote)
                if not lote or len(novos) < len(lote) or not d.get("hasMoreAfter"):
                    break
                cur = {"cursor": lote[-1]["createdAt"], "cursorId": lote[-1]["id"], "direction": "after"}
            else:
                truncado = mais_nova[0]["id"] not in {m["id"] for m in lote}
    return {"msgs": sorted(msgs.values(), key=lambda x: x["data"] or ""), "midia": midia, "truncado": truncado,
            "modo": "completo" if paginas_inicio is None else f"inicio{paginas_inicio}+fim"}


def baixar_whaticket(pasta: Path, token: str | None = None, paralelo: int = 4, paginas_max: int = 100,
                     limite: int | None = None, paginas_inicio: int | None = 2, por_segundo: float = 9.0) -> dict:
    token = token or os.environ.get("WHATICKET_API_TOKEN") or os.environ.get("WHATICKET_MCP_TOKEN")
    if not token:
        raise SystemExit("WHATICKET_API_TOKEN ausente")
    pasta.mkdir(parents=True, exist_ok=True)
    os.chmod(pasta, 0o700)
    cli, t0 = Cliente(token, por_segundo), time.time()
    n_tickets = listar_tickets(cli, pasta)
    t_lista = time.time() - t0
    arq = pasta / "mensagens.jsonl.gz"
    feitos = {r["ticket_id"] for r in _ler(arq) if not r.get("erro")}
    tickets = {t["id"]: t for t in _ler(pasta / "tickets.jsonl.gz")}
    falta = [t for t in tickets.values() if t["id"] not in feitos and not t["isGroup"]][:limite]

    def um(t):
        try:
            h = historico(cli, t["id"], paginas_max, paginas_inicio)
        except Exception as e:  # noqa: BLE001
            h = {"msgs": [], "midia": 0, "erro": str(e)[:120]}
        return {"ticket_id": t["id"], "numero": (t["contato"] or {}).get("number"), "contato_nome": (t["contato"] or {}).get("name"),
                "contato_email": (t["contato"] or {}).get("email"), "criado": t.get("createdAt"), **h}

    n_msgs = 0
    with ThreadPoolExecutor(paralelo) as ex, gzip.open(arq, "at", encoding="utf-8") as f:
        for i, r in enumerate(ex.map(um, falta), 1):
            n_msgs += len(r["msgs"])
            f.write(json.dumps(r, ensure_ascii=False) + "\n")
            if i % 200 == 0:
                f.flush()
                print(f"whaticket: {i}/{len(falta)} atendimentos, {n_msgs} msgs, {time.time() - t0:.0f}s", file=sys.stderr)
    return {"tickets": n_tickets, "grupos": sum(t["isGroup"] for t in tickets.values()), "ja_tinha": len(feitos),
            "baixados": len(falta), "mensagens": n_msgs, "chamadas": cli.chamadas, "esperas_429": cli.esperas_429,
            "segundos_lista": round(t_lista), "segundos": round(time.time() - t0)}


SAUDACAO = re.compile(r"^\s*(?i:ol[aá]|oi|bom dia|boa tarde|boa noite|prezad[oa])[,!]?\s+(?i:sr\.?\s+|sra\.?\s+|dona\s+)?"
                      r"(?P<nome>[A-ZÀ-Ý][a-zà-ÿ]+(?:\s+[A-ZÀ-Ý][a-zà-ÿ]+)?)\s*[,!?.]", re.M)


def saudacoes_atendente(textos: list[str]) -> list[str]:
    """'Olá Fulana, tudo bem?' escrito pelo atendente -> 'Fulana' (evidência fraca do nome do cliente).
    Mensagem em que o atendente se apresenta ('aqui é', 'meu nome é') não conta: o nome seria o dele."""
    nomes = []
    for t in textos:
        if re.search(r"(?i)\b(?:aqui [eé]|meu nome [eé]|me chamo|sou [oa])\b", t or ""):
            continue
        if m := SAUDACAO.search(t or ""):
            nomes.append(m.group("nome"))
    return nomes
