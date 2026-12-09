"""Cliente SOMENTE LEITURA da API REST do WhaTicket (https://api.whaticket.com/api/v1).

Garantia em código: toda requisição passa por `requisitar`, que recusa qualquer método que não seja GET
(teste em test_baixar_conversas_whaticket.py). Nada é criado, alterado, marcado ou excluído no WhaTicket.

Conferido no openapi.json da própria API (08/12/2026) e na prática:
- GET /tickets: 100 por página, do mais atualizado; próxima página com cursorUpdatedAt + cursorId do último.
- GET /tickets/{id}/messages: 20 por página em ordem cronológica; sem cursor = as 20 mais novas; para
  trás: cursor/cursorId da PRIMEIRA + direction=before (hasMoreBefore); para frente: cursor/cursorId da
  ÚLTIMA + direction=after (hasMoreAfter). Ler NÃO marca como lido: unreadMessages e updatedAt de 3
  atendimentos com mensagem não lida ficaram iguais depois do GET (marcar exige POST /tickets/{id}/unread).
- GET /contacts?pageNumber=N (100 por página, hasMore); GET /users; GET /tags.
- Limite: 600 requisições/minuto. Aqui: no máximo 9/s (540/min), espera em 429 e 5xx.
- mediaUrl é URL assinada do Google Cloud Storage (expira): baixada sem o token da API, logo após a página.
O token vem de WHATICKET_API_TOKEN (ou WHATICKET_MCP_TOKEN) e nunca é impresso nem gravado.
"""
from __future__ import annotations

import hashlib
import json
import os
import threading
import time
import urllib.error
import urllib.parse
import urllib.request

BASE = "https://api.whaticket.com/api/v1"
UA = "singu-arquivo-whaticket/1.0"


class SoLeitura(RuntimeError):
    """Tentativa de requisição que não é GET."""


def requisitar(metodo: str, url: str, headers: dict | None = None, timeout: int = 120):
    """Único ponto de saída HTTP do arquivo do WhaTicket: só GET passa."""
    if metodo != "GET":
        raise SoLeitura(f"método {metodo!r} recusado: o arquivo do WhaTicket é somente leitura")
    return urllib.request.urlopen(urllib.request.Request(url, headers=headers or {}, method="GET"), timeout=timeout)


class Limitador:
    def __init__(self, por_segundo: float):
        self.intervalo = 1.0 / por_segundo
        self._trava = threading.Lock()
        self._proxima = 0.0

    def esperar(self) -> None:
        with self._trava:
            agora = time.monotonic()
            espera = max(0.0, self._proxima - agora)
            self._proxima = max(agora, self._proxima) + self.intervalo
        if espera:
            time.sleep(espera)


class Api:
    def __init__(self, token: str | None = None, por_segundo: float = 9.0, abrir=requisitar):
        self._token = token or os.environ.get("WHATICKET_API_TOKEN") or os.environ.get("WHATICKET_MCP_TOKEN")
        if not self._token:
            raise SystemExit("WHATICKET_API_TOKEN ausente")
        self._lim = Limitador(por_segundo)
        self._abrir = abrir
        self.chamadas = self.esperas = 0

    def get(self, caminho: str, params: dict | None = None) -> dict:
        url = f"{BASE}{caminho}" + (f"?{urllib.parse.urlencode(params)}" if params else "")
        for tentativa in range(10):
            self._lim.esperar()
            self.chamadas += 1
            try:
                with self._abrir("GET", url, {"Authorization": f"Bearer {self._token}", "Accept": "application/json",
                                              "User-Agent": UA}) as r:
                    return json.load(r)
            except urllib.error.HTTPError as e:
                if e.code == 429 or e.code >= 500:
                    self.esperas += 1
                    ra = (e.headers or {}).get("Retry-After") or ""
                    time.sleep(min(60, int(ra)) if ra.isdigit() else min(60, 2 ** tentativa))
                    continue
                raise RuntimeError(f"WhaTicket HTTP {e.code} em /{caminho.split('/')[1]}") from None
            except (urllib.error.URLError, TimeoutError, ConnectionError):
                time.sleep(min(60, 2 ** tentativa))
        raise RuntimeError("WhaTicket não respondeu depois de 10 tentativas")

    # ---- paginação ----
    def tickets(self, status: str = "open,pending,closed"):
        params = {"status": status}
        while True:
            d = self.get("/tickets", params)
            lote = d.get("tickets") or []
            yield from lote
            if not d.get("hasMore") or not lote:
                return
            params = {"status": status, "cursorUpdatedAt": lote[-1]["updatedAt"], "cursorId": lote[-1]["id"]}

    def contatos(self):
        pagina = 1
        while True:
            d = self.get("/contacts", {"pageNumber": pagina})
            lote = d.get("contacts") or []
            yield from lote
            if not d.get("hasMore") or not lote:
                return
            pagina += 1

    def mensagens(self, ticket_id: str, cursor: dict | None = None, direcao: str = "before") -> dict:
        """Uma página (20). cursor = mensagem de referência {'id', 'createdAt'}; None = as 20 mais novas."""
        params = {"cursor": cursor["createdAt"], "cursorId": cursor["id"], "direction": direcao} if cursor else None
        return self.get(f"/tickets/{ticket_id}/messages", params)


def baixar_arquivo(url: str, destino_sem_ext: str, abrir=requisitar, limite_bytes: int | None = None) -> dict:
    """Baixa um anexo (GET, SEM o token da API). Devolve {caminho, bytes, sha256, content_type}."""
    with abrir("GET", url, {"User-Agent": UA}) as r:
        ctype = (r.headers.get("Content-Type") or "application/octet-stream").split(";")[0].strip().lower()
        caminho = destino_sem_ext + extensao(ctype, url)
        h, total = hashlib.sha256(), 0
        os.makedirs(os.path.dirname(caminho), exist_ok=True)
        with open(caminho + ".part", "wb") as f:
            while bloco := r.read(1 << 16):
                total += len(bloco)
                if limite_bytes and total > limite_bytes:
                    raise RuntimeError("anexo maior que o limite")
                h.update(bloco)
                f.write(bloco)
    os.replace(caminho + ".part", caminho)
    return {"caminho": caminho, "bytes": total, "sha256": h.hexdigest(), "content_type": ctype}


EXTENSOES = {"image/jpeg": ".jpg", "image/png": ".png", "image/webp": ".webp", "image/gif": ".gif", "audio/ogg": ".ogg",
             "audio/mpeg": ".mp3", "audio/mp4": ".m4a", "audio/aac": ".aac", "video/mp4": ".mp4", "video/3gpp": ".3gp",
             "application/pdf": ".pdf", "text/plain": ".txt", "text/csv": ".csv", "application/zip": ".zip",
             "application/vnd.openxmlformats-officedocument.wordprocessingml.document": ".docx",
             "application/vnd.openxmlformats-officedocument.spreadsheetml.sheet": ".xlsx",
             "application/vnd.openxmlformats-officedocument.presentationml.presentation": ".pptx",
             "application/msword": ".doc", "application/vnd.ms-excel": ".xls"}


def extensao(content_type: str, url: str = "") -> str:
    if content_type in EXTENSOES:
        return EXTENSOES[content_type]
    caminho = urllib.parse.urlparse(url).path
    ext = os.path.splitext(caminho)[1].lower()
    return ext if 1 < len(ext) <= 6 and ext[1:].isalnum() else ".bin"
