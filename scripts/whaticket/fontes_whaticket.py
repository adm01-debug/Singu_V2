"""Fontes externas da descoberta (só leitura): Bitrix ao vivo (com cache) e backup antigo do staging.

O cliente do Bitrix é o mesmo de scripts/bitrix/importar_ficha_pessoal_bitrix.py (webhook de
entrada ou servidor MCP com a ferramenta b24_call). O cache fica fora do repositório.
"""
from __future__ import annotations

import json
import re
import sys
import time
import urllib.error
import urllib.request
from pathlib import Path

from whaticket_lib import chave, normalizar_br

UF_CARGO = ("UF_CRM_1633371431219", "UF_CRM_1758981953172")


def b24(url: str, metodo: str, params: dict) -> dict:
    if url.rstrip("/").endswith("/mcp"):
        return _b24_mcp(url, metodo, params)
    corpo = json.dumps(params).encode()
    for tentativa in range(6):
        req = urllib.request.Request(f"{url.rstrip('/')}/{metodo}.json", data=corpo,
                                     headers={"Content-Type": "application/json"})
        try:
            with urllib.request.urlopen(req, timeout=60) as r:
                return json.load(r)
        except urllib.error.HTTPError as e:
            if e.code in (429, 503) and tentativa < 5:
                time.sleep(2 ** tentativa)
                continue
            raise
    raise RuntimeError(f"Bitrix não respondeu: {metodo}")


def _b24_mcp(url: str, metodo: str, params: dict) -> dict:
    corpo = json.dumps({"jsonrpc": "2.0", "id": 1, "method": "tools/call", "params": {
        "name": "b24_call", "arguments": {"method": metodo, "params": params,
                                          "compact": True, "max_chars": 5_000_000}}}).encode()
    for tentativa in range(6):
        req = urllib.request.Request(url, data=corpo, headers={
            "Content-Type": "application/json", "Accept": "application/json, text/event-stream",
            "User-Agent": "singu-importador/1.0"})  # o padrão Python-urllib leva 403 da Cloudflare
        try:
            with urllib.request.urlopen(req, timeout=120) as r:
                bruto = r.read().decode()
            if bruto.startswith(("event:", "data:")):
                bruto = next(linha[5:] for linha in bruto.splitlines() if linha.startswith("data:"))
            resp = json.loads(bruto)
            if "error" in resp:
                raise RuntimeError(f"MCP: {resp['error']}")
            dados = json.loads(resp["result"]["content"][0]["text"])
            if "error" in dados and "result" not in dados:
                raise RuntimeError(f"Bitrix: {dados['error']}")
            return dados
        except (urllib.error.URLError, json.JSONDecodeError, RuntimeError):
            if tentativa == 5:
                raise
            time.sleep(2 ** tentativa)
    raise RuntimeError(f"Bitrix não respondeu: {metodo}")


def _listar(url: str, metodo: str, select: list[str]) -> list[dict]:
    """Paginação por ID (start:-1), a forma rápida da API do Bitrix."""
    itens, ultimo = [], 0
    while True:
        r = b24(url, metodo, {"select": select, "order": {"ID": "ASC"},
                              "filter": {">ID": ultimo}, "start": -1})["result"]
        if not r:
            return itens
        itens += r
        ultimo = int(r[-1]["ID"])
        if len(itens) % 2000 < 50:
            print(f"bitrix {metodo}: {len(itens)} lidos", file=sys.stderr)


def carregar_bitrix(url: str | None, cache: Path, atualizar: bool = False) -> dict | None:
    """{'contatos': [...], 'empresas': [...]} do cache; baixa do Bitrix se faltar ou --atualizar."""
    arq = cache / "bitrix_telefones.json"
    if arq.exists() and not atualizar:
        return json.loads(arq.read_text(encoding="utf-8"))
    if not url:
        return None
    dados = {
        "contatos": _listar(url, "crm.contact.list", ["ID", "NAME", "LAST_NAME", "POST", "COMPANY_ID",
                                                      "PHONE", "EMAIL", *UF_CARGO]),
        "empresas": _listar(url, "crm.company.list", ["ID", "PHONE"]),
    }
    cache.mkdir(parents=True, exist_ok=True)
    arq.write_text(json.dumps(dados, ensure_ascii=False), encoding="utf-8")
    return dados


def indexar_bitrix(dados: dict | None) -> tuple[dict[str, list[dict]], dict[str, set[int]]]:
    """Chave do telefone -> contatos do Bitrix; chave -> ids de empresa do Bitrix."""
    por_contato: dict[str, list[dict]] = {}
    por_empresa: dict[str, set[int]] = {}
    if not dados:
        return por_contato, por_empresa
    for c in dados["contatos"]:
        for f in c.get("PHONE") or []:
            if k := chave(normalizar_br(f.get("VALUE"))):
                por_contato.setdefault(k, []).append(c)
    for e in dados["empresas"]:
        for f in e.get("PHONE") or []:
            if k := chave(normalizar_br(f.get("VALUE"))):
                por_empresa.setdefault(k, set()).add(int(e["ID"]))
    return por_contato, por_empresa


def cargo_bitrix(c: dict) -> str | None:
    for uf in UF_CARGO:
        v = c.get(uf)
        if isinstance(v, str) and v.strip():
            return v.strip()
    post = c.get("POST")
    return post.strip() if isinstance(post, str) and post.strip() else None


def carregar_backup_staging(pasta: Path) -> dict[str, dict]:
    """Backup de 18/03/2026 (staging_whaticket_contacts_rows.sql): chave -> o que o
    enriquecimento antigo achou (ids de contato/empresa e a forma do casamento)."""
    arq = pasta / "staging_whaticket_contacts_rows.sql"
    if not arq.exists():
        return {}
    texto = arq.read_text(encoding="utf-8")
    cab = re.search(r'INSERT INTO "public"\."staging_whaticket_contacts" \(([^)]*)\)', texto)
    if not cab:
        return {}
    cols = [c.strip().strip('"') for c in cab.group(1).split(",")]
    i_tel, i_ct, i_emp, i_fonte = (cols.index(c) for c in
                                   ("phone_normalized", "matched_contact_id", "matched_company_id", "match_source"))
    saida: dict[str, dict] = {}
    for tupla in _tuplas(texto[cab.end():]):
        if len(tupla) != len(cols):
            continue
        k = chave(normalizar_br(tupla[i_tel]))
        if k and (tupla[i_ct] or tupla[i_emp]):
            saida[k] = {"contact_id": tupla[i_ct], "company_id": tupla[i_emp], "fonte": tupla[i_fonte]}
    return saida


def _tuplas(s: str):
    """Lê as tuplas do VALUES (...), (...) de um dump do Supabase (strings com '' escapado)."""
    i, n = 0, len(s)
    while i < n:
        if s[i] != "(":
            i += 1
            continue
        i += 1
        campos, atual, em_str, literal = [], [], False, False
        while i < n:
            ch = s[i]
            if em_str:
                if ch == "'" and i + 1 < n and s[i + 1] == "'":
                    atual.append("'")
                    i += 2
                    continue
                if ch == "'":
                    em_str = False
                else:
                    atual.append(ch)
            elif ch == "'":
                em_str, literal = True, True
            elif ch in ",)":
                v = "".join(atual).strip()
                campos.append(None if (not literal and v.upper() == "NULL") else v)
                atual, literal = [], False
                if ch == ")":
                    i += 1
                    break
            else:
                atual.append(ch)
            i += 1
        yield campos
