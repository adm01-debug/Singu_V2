"""Provedor "copilot" da etapa de IA: o portão local do app Copilot (só DeepSeek-V4.1-Flash), no lugar da Anthropic.

Imita a parte do cliente `anthropic` que a EtapaIA usa (messages.batches.create/retrieve/results e
messages.count_tokens), mas executa cada pedido na hora, em paralelo, pela API compatível com OpenAI do portão
(`/v1/chat/completions`). O modelo é fixo: o portão recusa qualquer outro, e este cliente nunca pede outro.

Um modelo só: não há 2º nível ("sonnet"); a EtapaIA pula esse nível quando `um_nivel` é verdadeiro, e as respostas
entram como evidência fraca (peso do nível 1), nunca como Sonnet.
Variáveis: IA_COPILOT_URL (padrão http://127.0.0.1:8787/v1); IA_COPILOT_TOKEN ou o arquivo ~/.config/sf-gateway/token
(nunca impresso). IA_COPILOT_PARALELO (padrão 48 pedidos simultâneos).
"""
from __future__ import annotations

import itertools
import json
import os
import sys
import time
import urllib.error
import urllib.request
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path
from types import SimpleNamespace

MODELO_COPILOT = "deepseek-ai/DeepSeek-V4.1-Flash"
CHARS_POR_TOKEN = 3.0
_REPETIR = {429, 500, 502, 503, 504}


def _token() -> str:
    tok = os.environ.get("IA_COPILOT_TOKEN", "").strip()
    if not tok:
        arq = Path.home() / ".config/sf-gateway/token"
        tok = arq.read_text(encoding="utf-8").strip() if arq.exists() else ""
    if not tok:
        raise SystemExit("--ia-provedor copilot exige IA_COPILOT_TOKEN ou ~/.config/sf-gateway/token")
    return tok


def corpo_chat(params: dict) -> dict:
    """Pedido no formato da Batch API da Anthropic -> corpo de /chat/completions (JSON garantido pelo prompt)."""
    esquema = (params.get("output_config") or {}).get("format", {}).get("schema")
    system = params.get("system") or ""
    if isinstance(system, list):  # blocos com cache_control (ia_leads_bitrix): o portão não usa, só o texto
        system = "".join(b.get("text", "") for b in system)
    if esquema:
        system += ("\n\nResponda SOMENTE com um objeto JSON válido que siga este esquema (sem texto fora do JSON):\n"
                   + json.dumps(esquema, ensure_ascii=False))
    msgs = [{"role": "system", "content": system}] + [
        {"role": m["role"], "content": m["content"] if isinstance(m["content"], str) else
         "".join(b.get("text", "") for b in m["content"])} for m in params["messages"]]
    corpo = {"model": MODELO_COPILOT, "messages": msgs, "max_tokens": params.get("max_tokens", 2048), "enable_thinking": False}
    if esquema:
        corpo["response_format"] = {"type": "json_object"}
    return corpo


def resultado(custom_id: str, resp: dict | None) -> SimpleNamespace:
    """Resposta do portão -> objeto com a forma de um item de messages.batches.results."""
    if not resp or not resp.get("choices"):
        return SimpleNamespace(custom_id=custom_id, result=SimpleNamespace(type="errored"))
    ch, uso = resp["choices"][0], resp.get("usage") or {}
    texto = (ch.get("message") or {}).get("content") or ""
    stop = {"length": "max_tokens", "content_filter": "refusal"}.get(ch.get("finish_reason"), "end_turn")
    msg = SimpleNamespace(model=resp.get("model") or MODELO_COPILOT, stop_reason=stop,
                          content=[SimpleNamespace(type="text", text=texto)],
                          usage=SimpleNamespace(input_tokens=int(uso.get("prompt_tokens") or 0),
                                                output_tokens=int(uso.get("completion_tokens") or 0)))
    return SimpleNamespace(custom_id=custom_id, result=SimpleNamespace(type="succeeded", message=msg))


class _Lotes:
    def __init__(self, cli: ClienteCopilot):
        self.cli, self.feitos, self.seq = cli, {}, itertools.count(1)

    def create(self, requests: list[dict]):
        lote_id = f"copilot-{int(time.time())}-{next(self.seq)}"
        total, ini = len(requests), time.time()
        res, feitos = [], 0
        with ThreadPoolExecutor(self.cli.paralelo) as ex:
            for r in ex.map(lambda q: resultado(q["custom_id"], self.cli.chat(corpo_chat(q["params"]))), requests):
                res.append(r)
                feitos += 1
                if feitos % 200 == 0 or feitos == total:
                    print(f"IA copilot: {feitos}/{total} ({time.time() - ini:.0f} s)", file=sys.stderr, flush=True)
        self.feitos[lote_id] = res
        return SimpleNamespace(id=lote_id)

    def retrieve(self, lote_id: str):
        return SimpleNamespace(id=lote_id, processing_status="ended")

    def results(self, lote_id: str):
        # lote de outro processo (rodada interrompida) não existe aqui: volta vazio e os casos vão de novo
        return iter(self.feitos.pop(lote_id, []))


class _Mensagens:
    def __init__(self, cli: ClienteCopilot):
        self.batches = _Lotes(cli)

    def count_tokens(self, model: str, system: str = "", messages: list | None = None, **_):
        texto = (system or "") + "".join(m["content"] if isinstance(m["content"], str) else "" for m in messages or [])
        return SimpleNamespace(input_tokens=int(len(texto) / CHARS_POR_TOKEN) + 8)


class ClienteCopilot:
    """Cliente com a forma do `anthropic.Anthropic()` que a EtapaIA usa, apontando para o portão local."""
    um_nivel = True
    modelo_real = MODELO_COPILOT

    def __init__(self, url: str | None = None, paralelo: int | None = None, tentativas: int = 5, timeout_s: int = 300):
        self.url = (url or os.environ.get("IA_COPILOT_URL") or "http://127.0.0.1:8787/v1").rstrip("/")
        self.paralelo = paralelo or int(os.environ.get("IA_COPILOT_PARALELO", "48"))
        self.tentativas, self.timeout = tentativas, timeout_s
        self._tok = _token()
        self.messages = _Mensagens(self)

    def chat(self, corpo: dict) -> dict | None:
        dados = json.dumps(corpo).encode()
        for n in range(self.tentativas):
            req = urllib.request.Request(f"{self.url}/chat/completions", data=dados, method="POST",
                                         headers={"Authorization": f"Bearer {self._tok}", "Content-Type": "application/json",
                                                  "Connection": "close"})  # sem isto a leitura espera o keep-alive
            try:
                with urllib.request.urlopen(req, timeout=self.timeout) as r:
                    return json.load(r)
            except urllib.error.HTTPError as e:
                if e.code not in _REPETIR:
                    print(f"IA copilot: HTTP {e.code} (não repete)", file=sys.stderr, flush=True)
                    return None
            except (urllib.error.URLError, TimeoutError, json.JSONDecodeError, OSError):
                pass
            time.sleep(min(60, 3 * 2 ** n))
        return None


def cliente_ia(provedor: str):
    """'anthropic' (Batch API, exige ANTHROPIC_API_KEY) ou 'copilot' (portão local, só DeepSeek-V4.1-Flash)."""
    if provedor == "copilot":
        return ClienteCopilot()
    if not os.environ.get("ANTHROPIC_API_KEY"):
        raise SystemExit("--ia-executar com --ia-provedor anthropic exige ANTHROPIC_API_KEY no ambiente")
    import anthropic  # noqa: PLC0415
    return anthropic.Anthropic()
