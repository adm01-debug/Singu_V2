"""Fontes de conversa do extrator (só leitura). Cada fonte entrega `Mensagem` no mesmo formato.

Fontes:
  bitrix_email   e-mails do Bitrix (crm.activity CRM_EMAIL) do cache JSONL.gz já baixado
  bitrix_chat    WhatsApp/chat pelo Bitrix (IMOPENLINES_SESSION). O texto NÃO vem no crm.activity:
                 é baixado por sessão com imopenlines.session.history.get (cache próprio, retomável)
  bitrix_ligacao ligações (VOXIMPLANT_CALL): sem texto; só o cadastro do Bitrix da contraparte
  zapp           WhatsApp atual (banco do Zapp Web) via ZAPP_DB_URL; sem a variável a fonte é pulada
  whaticket      sem texto das conversas hoje: conector vazio, aguarda exportação (ver FonteWhaticket)

Chave da pessoa: ('email', endereço minúsculo) ou ('tel', DDD + 8 últimos dígitos).
"""
from __future__ import annotations

import glob
import gzip
import json
import os
import re
import sys
import time
from concurrent.futures import ThreadPoolExecutor
from dataclasses import dataclass, field
from pathlib import Path

from conversas_texto import chave_tel, normalizar_email

RAIZ = Path(__file__).resolve().parents[2]
sys.path.insert(0, str(RAIZ / "scripts" / "bitrix"))

TIPO_ENTIDADE = {"1": "lead", "2": "negocio", "3": "contato", "4": "empresa"}


@dataclass
class Mensagem:
    fonte: str
    msg_id: str
    pessoas: list[tuple[str, str]]
    autor_cliente: bool  # texto escrito pela pessoa: assinatura e autoapresentação valem
    texto: str = ""
    html: bool = False
    data: str | None = None
    nome_perfil: str | None = None  # nome do perfil do WhatsApp (o próprio cliente digitou)
    cadastro: list[dict] = field(default_factory=list)  # cadastro do CRM da contraparte (auxiliar)
    tipo_perfil: str = "perfil_whatsapp"  # de onde vem nome_perfil (perfil do WhatsApp ou nome salvo no WhaTicket)
    texto_atendente: list[str] = field(default_factory=list)  # falas do nosso lado ("Olá Fulana, ..."): evidência fraca


def _ler_jsonl_gz(padrao: str):
    for arq in sorted(glob.glob(padrao)):
        with gzip.open(arq, "rt", encoding="utf-8") as f:
            try:
                for linha in f:
                    if linha.strip():
                        yield json.loads(linha)
            except (EOFError, json.JSONDecodeError):  # arquivo ainda sendo gravado: lê até onde está completo
                continue


def _cadastro_bitrix(com: dict) -> dict | None:
    """ENTITY_SETTINGS da comunicação: o que o CRM do Bitrix tem da contraparte (lead/contato/empresa)."""
    es = com.get("ENTITY_SETTINGS") or {}
    tipo = TIPO_ENTIDADE.get(str(com.get("ENTITY_TYPE_ID") or ""))
    if not tipo or not es:
        return None
    nome = " ".join(x for x in (es.get("NAME"), es.get("SECOND_NAME"), es.get("LAST_NAME")) if x).strip()
    return {"tipo": tipo, "id": str(com.get("ENTITY_ID") or ""), "nome": nome if tipo != "empresa" else "",
            "empresa": (es.get("COMPANY_TITLE") or "").strip(),
            "bitrix_company_id": str(es.get("COMPANY_ID") or (com.get("ENTITY_ID") if tipo == "empresa" else "") or "")}


def _pessoa_com(com: dict) -> tuple[str, str] | None:
    tipo, valor = com.get("TYPE"), com.get("VALUE")
    if tipo == "EMAIL":
        return ("email", e) if (e := normalizar_email(valor)) else None
    if tipo == "PHONE":
        return ("tel", k) if (k := chave_tel(valor)) else None
    return chave_im(valor or "") if tipo == "IM" else None


def chave_im(valor: str) -> tuple[str, str]:
    """'imol|conector|linha|wapp.5562999999999|chat' -> ('tel', chave) ou ('im', valor)."""
    partes = (valor or "").split("|")
    if len(partes) >= 4:
        if k := chave_tel(re.sub(r"^\D+", "", partes[3])):
            return ("tel", k)
    return ("im", "|".join(partes[1:4]) if len(partes) >= 4 else valor)


class FonteBitrixAtividades:
    """E-mails e ligações do cache de crm.activity; chats com o texto baixado à parte."""

    nome = "bitrix"

    def __init__(self, cache_atividades: Path, cache_chats: Path | None):
        self.cache = Path(cache_atividades)
        self.cache_chats = cache_chats
        self.situacao = "ok" if list(self.cache.glob("atividades_*.jsonl.gz")) else "sem cache de atividades"
        self.chats: dict[str, dict] = {}
        if cache_chats and Path(cache_chats).exists():
            self.chats = {str(c["session_id"]): c for c in _ler_jsonl_gz(str(cache_chats))}

    def mensagens(self):
        for r in _ler_jsonl_gz(str(self.cache / "atividades_*.jsonl.gz")):
            prov = r.get("PROVIDER_ID")
            coms = r.get("COMMUNICATIONS") or []
            cad = [{**c, "pessoa": _pessoa_com(com)} for com in coms if (c := _cadastro_bitrix(com))]
            if prov == "CRM_EMAIL":
                pessoas = [("email", e) for c in coms if c.get("TYPE") == "EMAIL"
                           if (e := normalizar_email(c.get("VALUE")))]
                yield Mensagem("bitrix_email", r["ID"], pessoas, r.get("DIRECTION") == "1",
                               r.get("DESCRIPTION") or "", r.get("DESCRIPTION_TYPE") == "3",
                               r.get("CREATED"), cadastro=cad, nome_perfil=None)
            elif prov == "VOXIMPLANT_CALL":
                pessoas = [("tel", k) for c in coms if (k := chave_tel(c.get("VALUE")))]
                yield Mensagem("bitrix_ligacao", r["ID"], pessoas, False, "", False, r.get("CREATED"), cadastro=cad)
            elif prov == "IMOPENLINES_SESSION":
                pessoas = [chave_im(c.get("VALUE") or "") for c in coms if c.get("TYPE") == "IM"]
                chat = self.chats.get(str(r.get("ASSOCIATED_ENTITY_ID")))
                texto = "\n".join(m["texto"] for m in (chat or {}).get("msgs", []) if m["autor"] == "cliente")
                yield Mensagem("bitrix_chat", r["ID"], pessoas, True, texto, False, r.get("CREATED"),
                               nome_perfil=(chat or {}).get("cliente_nome"), cadastro=cad)


def _sessoes_chat(cache_atividades: Path) -> list[str]:
    return sorted({str(r["ASSOCIATED_ENTITY_ID"]) for r in _ler_jsonl_gz(str(Path(cache_atividades) / "atividades_*.jsonl.gz"))
                   if r.get("PROVIDER_ID") == "IMOPENLINES_SESSION" and r.get("ASSOCIATED_ENTITY_ID")}, key=int)


def _limpar_bbcode(t: str) -> str:
    t = re.sub(r"\[(?:/?(?:b|i|u|s|quote|code|color|size|br)[^\]]*)\]", " ", t or "", flags=re.I)
    t = re.sub(r"\[USER=\d+[^\]]*\](.*?)\[/USER\]", r"\1", t)
    t = re.sub(r"\[URL=[^\]]*\](.*?)\[/URL\]", r"\1", t)
    return t.replace("[br]", "\n")


def compactar_historico(sessao: str, dados: dict) -> dict:
    """Resposta de imopenlines.session.history.get -> só o necessário (autor e texto por mensagem)."""
    res = dados.get("result") or {}
    usuarios = res.get("users") or {}
    clientes = {uid for uid, u in usuarios.items() if u.get("connector") or u.get("extranet")}
    cli = next((usuarios[u] for u in clientes), {})
    msgs = []
    for m in sorted((res.get("message") or {}).values(), key=lambda m: int(m.get("id") or 0)):
        autor = m.get("senderid") or m.get("author_id") or "0"
        msgs.append({"id": m.get("id"), "data": m.get("date"),
                     "autor": "sistema" if str(autor) == "0" else ("cliente" if str(autor) in clientes else "operador"),
                     "texto": _limpar_bbcode(m.get("text") or "")})
    return {"session_id": sessao, "chat_id": res.get("chatId"), "cliente_nome": (cli.get("name") or "").strip() or None,
            "mais_paginas": bool(res.get("hasNextPage")), "msgs": msgs}


def _b24_uma(url: str, metodo: str, params: dict) -> dict:
    """Chamada ao Bitrix que NÃO repete erro de negócio (ACCESS_DENIED volta na hora); repete só falha de rede."""
    if not url.rstrip("/").endswith("/mcp"):
        from importar_ficha_pessoal_bitrix import b24  # webhook de entrada: cliente já usado no repo
        return b24(url, metodo, params)
    import urllib.error
    import urllib.request

    corpo = json.dumps({"jsonrpc": "2.0", "id": 1, "method": "tools/call", "params": {
        "name": "b24_call", "arguments": {"method": metodo, "params": params, "compact": True, "max_chars": 5_000_000}}}).encode()
    for tentativa in range(4):
        req = urllib.request.Request(url, data=corpo, headers={
            "Content-Type": "application/json", "Accept": "application/json, text/event-stream",
            "User-Agent": "singu-importador/1.0"})
        try:
            with urllib.request.urlopen(req, timeout=120) as r:
                bruto = r.read().decode()
            if bruto.startswith(("event:", "data:")):
                bruto = next(x[5:] for x in bruto.splitlines() if x.startswith("data:"))
            return json.loads(json.loads(bruto)["result"]["content"][0]["text"])
        except (urllib.error.URLError, json.JSONDecodeError, KeyError, StopIteration):
            if tentativa == 3:
                raise
            time.sleep(2 ** tentativa)
    raise RuntimeError("Bitrix não respondeu")


def baixar_chats(url: str, cache_atividades: Path, destino: Path, paralelo: int = 4, limite: int | None = None,
                 paginas_max: int = 40) -> dict:
    """Baixa (só leitura) o histórico de cada sessão de chat do Bitrix. Retoma de onde parou.

    Em 08/12/2026 o Bitrix devolve ACCESS_DENIED para as sessões antigas (antes da 38066, ~nov/2025)
    ao usuário do servidor MCP: elas ficam no cache com o erro e entram no relatório como sem texto."""
    feitos = set()  # o último registro de cada sessão vale; limite de taxa e página faltando são refeitos
    for c in (_ler_jsonl_gz(str(destino)) if destino.exists() else []):
        refazer = c.get("mais_paginas") or "QUERY_LIMIT" in (c.get("erro") or "")
        (feitos.discard if refazer else feitos.add)(str(c["session_id"]))
    falta = [s for s in _sessoes_chat(cache_atividades) if s not in feitos][:limite]
    erros = 0

    def chamar(params: dict) -> dict:
        for espera in (0, 5, 15, 30, 60):
            time.sleep(espera)
            d = _b24_uma(url, "imopenlines.session.history.get", params)
            if "QUERY_LIMIT" not in str(d.get("error") or ""):
                return d
        return d

    def um(s: str):
        try:
            d = chamar({"SESSION_ID": s})
            if d.get("error") and not d.get("result"):
                return {"session_id": s, "erro": str(d.get("error"))[:200], "msgs": []}
            res = d["result"]
            for _ in range(paginas_max - 1):  # a API devolve 50 mensagens por vez, das mais novas para as antigas
                if not (res.get("hasNextPage") and res.get("nextId")):
                    break
                prox = (chamar({"SESSION_ID": s, "LAST_ID": res["nextId"]}).get("result") or {})
                if not prox.get("message"):
                    break
                res["message"].update(prox["message"])
                res["users"] = {**(prox.get("users") or {}), **(res.get("users") or {})}
                res["hasNextPage"], res["nextId"] = prox.get("hasNextPage"), prox.get("nextId")
            return compactar_historico(s, d)
        except Exception as e:  # noqa: BLE001 — falha de uma sessão não para o lote
            return {"session_id": s, "erro": str(e)[:200], "msgs": []}

    t0 = time.time()
    destino.parent.mkdir(parents=True, exist_ok=True)
    with ThreadPoolExecutor(paralelo) as ex, gzip.open(destino, "at", encoding="utf-8") as f:
        for i, c in enumerate(ex.map(um, falta), 1):
            erros += bool(c.get("erro"))
            f.write(json.dumps(c, ensure_ascii=False) + "\n")
            if i % 500 == 0:
                f.flush()
                print(f"chats: {i}/{len(falta)} em {time.time() - t0:.0f}s (erros {erros})", file=sys.stderr)
    return {"ja_tinha": len(feitos), "baixadas": len(falta), "erros": erros, "segundos": round(time.time() - t0)}


SQL_ZAPP = """
select m.contact_id::text, m.id::text, m.created_at::text, m.sender,
       case when m.message_type = 'text' then m.content else coalesce(m.transcription, '') end as texto,
       c.phone, c.email, c.name, c.nickname, c.surname, c.company, c.job_title
  from public.messages m
  join public.contacts c on c.id = m.contact_id
 where m.sender in ('contact', 'agent') and m.whatsapp_group_id is null
   and coalesce(m.is_deleted, false) = false and m.anonymized_at is null
   and c.deleted_at is null and c.anonymized_at is null
 order by m.contact_id, m.created_at"""


class FonteZapp:
    """WhatsApp atual (Zapp Web), só leitura: com ZAPP_DB_URL baixa para o cache (pasta 700) e lê o cache.

    Schema conferido no banco e em Zapp_Web_V2/src/integrations/supabase/types.ts (08/12/2026):
    messages(contact_id, content, transcription, sender 'contact'|'agent', message_type,
    whatsapp_group_id, is_deleted, anonymized_at) e contacts(phone, email, name, nickname, surname,
    company, job_title, deleted_at, anonymized_at). Um registro por contato: fala do cliente
    (sender='contact') e do atendente (só saudação, evidência fraca). Número que não é telefone BR
    (grupo/LID) fica sem chave e fora. A conexão abre com conn.read_only = True (o pooler ignora
    opções na URL; só isso recusa escrita).
    """

    nome = "zapp"

    def __init__(self, url: str | None = None, cache: Path | None = None):
        self.url = url if url is not None else os.environ.get("ZAPP_DB_URL")
        self.cache = Path(cache) / "mensagens.jsonl.gz" if cache else None
        tem_cache = bool(self.cache and self.cache.exists())
        self.situacao = "ok" if (self.url or tem_cache) else "aguarda acesso (ZAPP_DB_URL ausente)"
        self.contatos = self.msgs = 0

    def baixar(self) -> None:
        import psycopg

        self.cache.parent.mkdir(parents=True, exist_ok=True)
        os.chmod(self.cache.parent, 0o700)
        tmp = self.cache.with_suffix(".tmp")
        with psycopg.connect(self.url) as conn, gzip.open(tmp, "wt", encoding="utf-8") as f:
            conn.read_only = True
            with conn.cursor(name="zapp_msgs") as cur:
                cur.itersize = 5000
                cur.execute(SQL_ZAPP)
                atual, reg = None, None
                for cid, mid, data, quem, texto, fone, email, nome, apelido, sobrenome, empresa, cargo in cur:
                    if cid != atual:
                        if reg:
                            f.write(json.dumps(reg, ensure_ascii=False) + "\n")
                        atual = cid
                        reg = {"contato": cid, "fone": fone, "email": email, "nome": " ".join(x for x in (nome, sobrenome) if x) or apelido,
                               "empresa": empresa, "cargo": cargo, "msgs": []}
                    reg["msgs"].append({"de_nos": quem == "agent", "data": data, "texto": texto or ""})
                if reg:
                    f.write(json.dumps(reg, ensure_ascii=False) + "\n")
        tmp.replace(self.cache)

    def _registros(self):
        if self.url and self.cache:
            self.baixar()
        if self.cache and self.cache.exists():
            yield from _ler_jsonl_gz(str(self.cache))
            return
        if not self.url:
            return
        import psycopg  # sem pasta de cache (testes): lê direto, mesma consulta

        with psycopg.connect(self.url) as conn:
            conn.read_only = True
            regs: dict = {}
            for cid, mid, data, quem, texto, fone, email, nome, apelido, sobrenome, empresa, cargo in conn.execute(SQL_ZAPP):
                r = regs.setdefault(cid, {"contato": cid, "fone": fone, "email": email, "empresa": empresa, "cargo": cargo,
                                          "nome": " ".join(x for x in (nome, sobrenome) if x) or apelido, "msgs": []})
                r["msgs"].append({"de_nos": quem == "agent", "data": data, "texto": texto or ""})
            yield from regs.values()

    def mensagens(self):
        if self.situacao != "ok":
            return
        for r in self._registros():
            self.contatos += 1
            self.msgs += len(r["msgs"])
            pessoas = [("tel", k)] if (k := chave_tel(r.get("fone"))) else []
            if e := normalizar_email(r.get("email")):
                pessoas.append(("email", e))
            cad = [{"tipo": "zapp", "id": "", "nome": "", "empresa": (r.get("empresa") or "").strip(),
                    "cargo": (r.get("cargo") or "").strip(), "bitrix_company_id": ""}] if (r.get("empresa") or r.get("cargo")) else []
            cliente = "\n".join(m["texto"] for m in r["msgs"] if not m["de_nos"] and m["texto"])
            nosso = [m["texto"] for m in r["msgs"] if m["de_nos"] and m["texto"]]
            yield Mensagem("zapp", r["contato"], pessoas, True, cliente, False, (r["msgs"] or [{}])[-1].get("data"),
                           nome_perfil=r.get("nome"), cadastro=cad, texto_atendente=nosso)


class FonteWhaticket:
    """WhaTicket via API REST (fonte_whaticket.py baixa para o cache; aqui só se lê o cache).

    Um registro por atendimento: telefone do contato, nome salvo no WhaTicket, mensagens. fromMe=false
    é a voz do cliente (autoapresentação, CNPJ, e-mail citado); fromMe=true só rende saudação
    ("Olá Fulana,") como evidência fraca de nome. Notas internas e grupos ficam fora.
    """

    nome = "whaticket"

    def __init__(self, pasta: Path | None = None):
        self.pasta = Path(pasta) if pasta else None
        arq = self.pasta / "mensagens.jsonl.gz" if self.pasta else None
        self.arq = arq if arq and arq.exists() else None
        self.situacao = "ok" if self.arq else "aguarda download (fonte_whaticket.py; token WHATICKET_API_TOKEN)"
        self.atendimentos = self.com_texto = self.erros = self.truncados = self.midia = 0

    def mensagens(self):
        if not self.arq:
            return
        for r in _ler_jsonl_gz(str(self.arq)):
            self.atendimentos += 1
            self.erros += bool(r.get("erro"))
            self.truncados += bool(r.get("truncado"))
            self.midia += r.get("midia", 0)
            pessoas = [("tel", k)] if (k := chave_tel(r.get("numero"))) else []
            if e := normalizar_email(r.get("contato_email")):
                pessoas.append(("email", e))
            cliente = [m["texto"] for m in r.get("msgs", []) if not m["de_nos"] and not m["nota"] and m["texto"]]
            nosso = [m["texto"] for m in r.get("msgs", []) if m["de_nos"] and not m["nota"] and m["texto"]]
            self.com_texto += bool(cliente)
            yield Mensagem("whaticket", str(r["ticket_id"]), pessoas, True, "\n".join(cliente), False, r.get("criado"),
                           nome_perfil=r.get("contato_nome"), tipo_perfil="cadastro_whaticket", texto_atendente=nosso)
