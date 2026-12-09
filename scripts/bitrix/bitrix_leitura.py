"""Leitura paginada do Bitrix24 com cache local em JSONL (usada pelos importadores de leads e SPAs).

Reaproveita b24()/b24_mcp() de importar_ficha_pessoal_bitrix (webhook de entrada ou servidor MCP).
Paginação por ID crescente com "start": -1 (sem contagem), como recomenda a documentação do Bitrix.
Com cache: se o arquivo já existe, lê dele e não chama o Bitrix (apague o arquivo para reler).
"""
from __future__ import annotations

import json
import sys
from pathlib import Path

from importar_ficha_pessoal_bitrix import b24

__all__ = ["b24", "listar", "listar_itens"]


def _com_cache(cache: Path | None, nome: str, ler) -> list[dict]:
    arq = cache / f"{nome}.jsonl" if cache else None
    if arq and arq.exists():
        with arq.open(encoding="utf-8") as f:
            return [json.loads(ln) for ln in f if ln.strip()]
    linhas = ler()
    if arq:
        arq.parent.mkdir(parents=True, exist_ok=True)
        tmp = arq.with_suffix(".tmp")
        with tmp.open("w", encoding="utf-8") as f:
            for ln in linhas:
                f.write(json.dumps(ln, ensure_ascii=False) + "\n")
        tmp.replace(arq)
    return linhas


def listar(url: str, metodo: str, select: list[str], cache: Path | None, nome: str) -> list[dict]:
    """crm.lead.list / crm.contact.list etc.: todas as linhas, em ordem de ID."""
    def ler():
        saida, ultimo = [], 0
        while True:
            r = b24(url, metodo, {"select": select, "order": {"ID": "ASC"},
                                  "filter": {">ID": ultimo}, "start": -1})["result"]
            if not r:
                return saida
            saida += r
            ultimo = int(r[-1]["ID"])
            print(f"bitrix {metodo}: {len(saida)} lidos", file=sys.stderr)
    return _com_cache(cache, nome, ler)


def listar_itens(url: str, entity_type_id: int, cache: Path | None) -> list[dict]:
    """crm.item.list de um smart process (SPA): todos os itens, todos os campos."""
    def ler():
        saida, ultimo = [], 0
        while True:
            r = b24(url, "crm.item.list", {"entityTypeId": entity_type_id, "order": {"id": "ASC"},
                                           "filter": {">id": ultimo}, "start": -1})["result"]["items"]
            if not r:
                return saida
            saida += r
            ultimo = int(r[-1]["id"])
            print(f"bitrix spa {entity_type_id}: {len(saida)} lidos", file=sys.stderr)
    return _com_cache(cache, f"spa_{entity_type_id}", ler)
