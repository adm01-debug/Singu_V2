#!/usr/bin/env python3
"""Importa do Bitrix24 os dados pessoais da ficha do contato para o Singu.

Regras (decisão do dono em 08/12/2026, docs em _docs/.../05_FICHA_DA_PESSOA.md):
- Só preenche campo VAZIO no Singu; nada é sobrescrito nem apagado.
- O contato do Singu é achado por contacts.bitrix_contact_id (duplicados marcados ficam de fora).
- Religião: importada (decisão do dono em 08/12/2026) para contact_sensitive_personal_data com
  religiao_origem = 'bitrix_sem_consentimento' e SEM data/forma de consentimento (nada é
  inventado); a ficha avisa o vendedor para confirmar. Precisa da migration 20261208170000.
- RG, CNH e CPF NÃO são importados (sem consentimento no Bitrix): só contagem no relatório.
- Perfil, perfil comportamental e comentários do Bitrix não têm destino 1:1 na ficha: só contagem.
- Rastro em contacts.extra_data.importacao_ficha_bitrix (campos e momento).
- O relatório e o CSV não levam valores pessoais: só id do contato, campo e ação.

Sem --aplicar é só simulação. Campos cuja coluna ainda não existe no banco (migration
20261208130000 não aplicada) aparecem como "aguarda migration" e não são gravados.

Variáveis: SINGU_DB_URL e uma destas para ler o Bitrix: BITRIX_WEBHOOK_URL (webhook de entrada)
ou BITRIX_MCP_URL (servidor MCP do Bitrix, ferramenta b24_call).
"""
from __future__ import annotations

import argparse
import csv
import datetime as dt
import json
import os
import re
import sys
import time
import unicodedata
import urllib.error
import urllib.request
from collections import Counter, defaultdict
from pathlib import Path

UF = {
    "time": ("UF_CRM_1633540810438", "UF_CRM_1758982203268"),
    "religiao": ("UF_CRM_1633542112237", "UF_CRM_1758982242844"),
    "signo": ("UF_CRM_1633550463747", "UF_CRM_1758982277837"),
    "tem_filho": ("UF_CRM_1633550689839",),
    "sexo": ("UF_CRM_1633623876", "UF_CRM_1758982463413"),
    "hobbies": ("UF_CRM_1633626176", "UF_CRM_1758982163644"),
    "perfil": ("UF_CRM_1633628091", "UF_CRM_1758982058339"),
    "comportamental": ("UF_CRM_1633628885", "UF_CRM_1758982110755"),
    "presentes": ("UF_CRM_1639050698",),
    "instagram": ("UF_CRM_1641815579",),
    "linkedin": ("UF_CRM_1641815600",),
    "facebook": ("UF_CRM_1641815626",),
    "departamento": ("UF_CRM_1689681913272", "UF_CRM_1758981846092"),
    "cargo": ("UF_CRM_1633371431219", "UF_CRM_1758981953172"),
    "filhos": ("UF_CRM_1758904068465", "UF_CRM_1758982359956"),
    "cpf": ("UF_CRM_1758904215938", "UF_CRM_1758981551164"),
    "rg": ("UF_CRM_1761321611242",),
    "cnh": ("UF_CRM_1761321632373",),
    "mae": ("UF_CRM_1761322493192",),
    "pai": ("UF_CRM_1761326415567",),
    "nascimento": ("UF_CRM_1761322859041",),
    "naturalidade_uf": ("UF_CRM_1761326493366",),
}
# "PESSOA | CONTATO": colaborador, ex-colaborador, candidato a vaga. Pessoa interna: o dado pessoal
# dela é do DP, não da ficha de cliente — fica fora da importação.
UF_PESSOA_INTERNA = ("UF_CRM_1759251627262", "UF_CRM_1759262180118")
SO_RELATORIO = {
    "cpf": "sem consentimento registrado no Bitrix",
    "rg": "sem consentimento registrado no Bitrix",
    "cnh": "sem consentimento registrado no Bitrix",
    "perfil": "sem destino 1:1 na ficha (perfil é calculado pela IA)",
    "comportamental": "sem destino 1:1 na ficha (perfil é calculado pela IA)",
    "comentarios": "texto livre; fica no Bitrix",
    "pessoa_interna": "colaborador/candidato marcado no Bitrix; dado pessoal é do DP",
}
SIGNOS = ["Áries", "Touro", "Gêmeos", "Câncer", "Leão", "Virgem", "Libra",
          "Escorpião", "Sagitário", "Capricórnio", "Aquário", "Peixes"]
# coluna do Singu -> (tipo, coluna exige migration nova?)
COLUNAS = {
    "time_futebol": ("texto", True), "signo": ("texto", True), "naturalidade_uf": ("texto", True),
    "tem_filhos": ("bool", True), "presentes_recebidos": ("lista", True),
    "hobbies": ("lista", False), "sexo": ("texto", False), "departamento": ("texto", False),
    "cargo": ("texto", False), "birthday": ("data", False), "linkedin": ("texto", False),
    "instagram": ("texto", False),
}
CHAVE_RASTRO = "importacao_ficha_bitrix"


def limpa(txt: str) -> str:
    """Tira hífen invisível (\\xad), emoji/símbolo do começo e espaços repetidos."""
    t = txt.replace("\xad", "").strip()
    t = re.sub(r"^[^\wÀ-ÿ]+", "", t)
    return re.sub(r"\s+", " ", t).strip()


def sem_acento(t: str) -> str:
    return "".join(c for c in unicodedata.normalize("NFD", t) if unicodedata.category(c) != "Mn").casefold()


def signo_canonico(rotulo: str) -> str | None:
    alvo = sem_acento(limpa(rotulo))
    return next((s for s in SIGNOS if sem_acento(s) == alvo), None)


def titulo(t: str) -> str:
    """'CORINTHIANS' -> 'Corinthians'; mantém o que já vem com caixa mista."""
    t = limpa(t)
    return t.title() if t.isupper() else t


def nao_vazio(v) -> bool:
    if v is None or isinstance(v, bool):  # Bitrix devolve false em campo vazio
        return False
    if isinstance(v, (list, tuple)):
        return any(nao_vazio(x) for x in v)
    return str(v).strip() not in ("", "0", "false")


def valores(contato: dict, chave: str, rotulos: dict) -> list[str]:
    """Valores de todos os UF da chave, com enumeração traduzida para o rótulo."""
    saida = []
    for uf in UF[chave]:
        v = contato.get(uf)
        for item in (v if isinstance(v, list) else [v]):
            if not nao_vazio(item):
                continue
            item = rotulos.get(uf, {}).get(str(item), item)
            item = limpa(str(item))
            if item and item not in saida:
                saida.append(item)
    return saida


def propor(contato: dict, rotulos: dict) -> tuple[dict, dict, Counter]:
    """Bitrix -> (campos do Singu, extras: facebook/parentes, contagem só-relatório)."""
    p, extra, so_rel = {}, {}, Counter()
    if any(nao_vazio(contato.get(uf)) for uf in UF_PESSOA_INTERNA):
        so_rel["pessoa_interna"] += 1
        return p, extra, so_rel
    if v := valores(contato, "time", rotulos):
        p["time_futebol"] = titulo(v[0])
    if v := valores(contato, "signo", rotulos):
        if s := signo_canonico(v[0]):
            p["signo"] = s
    filhos = valores(contato, "filhos", rotulos)
    if v := valores(contato, "tem_filho", rotulos):
        p["tem_filhos"] = sem_acento(v[0]) == "sim"
    if filhos:
        p["tem_filhos"] = True
        extra["filhos"] = filhos
    if v := valores(contato, "sexo", rotulos):
        sexo = titulo(v[0]).capitalize()
        if sexo in ("Feminino", "Masculino"):
            p["sexo"] = sexo
    if v := valores(contato, "hobbies", rotulos):
        p["hobbies"] = v
    if v := valores(contato, "presentes", rotulos):
        p["presentes_recebidos"] = v
    if v := valores(contato, "departamento", rotulos):
        p["departamento"] = titulo(v[0])
    cargo = valores(contato, "cargo", rotulos) or ([limpa(contato["POST"])] if nao_vazio(contato.get("POST")) else [])
    if cargo:
        p["cargo"] = titulo(cargo[0])
    nasc = contato.get("BIRTHDATE") if nao_vazio(contato.get("BIRTHDATE")) else contato.get(UF["nascimento"][0])
    if nao_vazio(nasc):
        p["birthday"] = str(nasc)[:10]
    if v := valores(contato, "naturalidade_uf", rotulos):
        uf = limpa(v[0]).upper()
        if re.fullmatch(r"[A-Z]{2}", uf):
            p["naturalidade_uf"] = uf
    for rede in ("linkedin", "instagram"):
        if v := valores(contato, rede, rotulos):
            p[rede] = v[0]
    if v := valores(contato, "facebook", rotulos):
        extra["facebook"] = v[0]
    for parente in ("mae", "pai"):
        if v := valores(contato, parente, rotulos):
            extra[parente] = v[0]
    if v := valores(contato, "religiao", rotulos):
        extra["religiao"] = v[0]
    for chave in ("cpf", "rg", "cnh", "perfil", "comportamental"):
        if valores(contato, chave, rotulos):
            so_rel[chave] += 1
    if nao_vazio(contato.get("COMMENTS")):
        so_rel["comentarios"] += 1
    return p, extra, so_rel


# ── Bitrix ───────────────────────────────────────────────────────────────────
def b24(webhook: str, metodo: str, params: dict) -> dict:
    if webhook.rstrip("/").endswith("/mcp"):
        return b24_mcp(webhook, metodo, params)
    url = f"{webhook.rstrip('/')}/{metodo}.json"
    corpo = json.dumps(params).encode()
    for tentativa in range(6):
        req = urllib.request.Request(url, data=corpo, headers={"Content-Type": "application/json"})
        try:
            with urllib.request.urlopen(req, timeout=60) as r:
                return json.load(r)
        except urllib.error.HTTPError as e:
            if e.code in (429, 503) and tentativa < 5:
                time.sleep(2 ** tentativa)
                continue
            raise
    raise RuntimeError(f"Bitrix não respondeu: {metodo}")


def b24_mcp(url: str, metodo: str, params: dict) -> dict:
    """Mesma chamada REST, via ferramenta b24_call do servidor MCP (JSON-RPC tools/call)."""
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
            if bruto.startswith("event:") or bruto.startswith("data:"):  # resposta em SSE
                bruto = next(l[5:] for l in bruto.splitlines() if l.startswith("data:"))
            resp = json.loads(bruto)
            if "error" in resp:
                raise RuntimeError(f"MCP: {resp['error']}")
            texto = resp["result"]["content"][0]["text"]
            dados = json.loads(texto)
            if "error" in dados and "result" not in dados:
                raise RuntimeError(f"Bitrix: {dados['error']}")
            return dados
        except (urllib.error.URLError, json.JSONDecodeError, RuntimeError):
            if tentativa == 5:
                raise
            time.sleep(2 ** tentativa)
    raise RuntimeError(f"Bitrix não respondeu: {metodo}")


def ler_bitrix(webhook: str) -> tuple[list[dict], dict]:
    campos = b24(webhook, "crm.contact.fields", {})["result"]
    rotulos = {k: {str(i["ID"]): i["VALUE"] for i in v.get("items", [])} for k, v in campos.items()}
    select = (["ID", "POST", "BIRTHDATE", "COMMENTS", *UF_PESSOA_INTERNA]
              + sorted({uf for ufs in UF.values() for uf in ufs}))
    contatos, ultimo = [], 0
    while True:
        r = b24(webhook, "crm.contact.list", {"select": select, "order": {"ID": "ASC"},
                                              "filter": {">ID": ultimo}, "start": -1})["result"]
        if not r:
            return contatos, rotulos
        contatos += r
        ultimo = int(r[-1]["ID"])
        print(f"bitrix: {len(contatos)} contatos lidos", file=sys.stderr)


# ── Singu ────────────────────────────────────────────────────────────────────
def colunas_existentes(conn) -> set[str]:
    return {r[0] for r in conn.execute(
        "select column_name from information_schema.columns "
        "where table_schema='public' and table_name='contacts'")}


def vazio_no_singu(tipo: str, v) -> bool:
    if tipo == "lista":
        return not v
    return v is None or (isinstance(v, str) and not v.strip())


def main() -> int:
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("--saida", required=True, type=Path, help="pasta do RELATORIO.md e do CSV")
    ap.add_argument("--aplicar", action="store_true", help="grava (sem isto é só simulação)")
    ap.add_argument("--lote", type=int, default=200)
    a = ap.parse_args()
    webhook = os.environ.get("BITRIX_WEBHOOK_URL") or os.environ.get("BITRIX_MCP_URL")
    dsn = os.environ.get("SINGU_DB_URL")
    if not webhook or not dsn:
        print("defina SINGU_DB_URL e BITRIX_WEBHOOK_URL (ou BITRIX_MCP_URL)", file=sys.stderr)
        return 2
    import psycopg  # noqa: PLC0415 — só quando roda de verdade (os testes não precisam)
    from psycopg.types.json import Jsonb  # noqa: PLC0415

    contatos, rotulos = ler_bitrix(webhook)
    propostas, so_rel = {}, Counter()
    for c in contatos:
        p, extra, rel = propor(c, rotulos)
        so_rel.update(rel)
        if p or extra:
            propostas[int(c["ID"])] = (p, extra)

    a.saida.mkdir(parents=True, exist_ok=True)
    acoes, cont = [], defaultdict(Counter)
    agora = dt.datetime.now(dt.timezone.utc).isoformat(timespec="seconds")
    with psycopg.connect(dsn) as conn:
        existentes = colunas_existentes(conn)
        cols = [c for c in COLUNAS if c in existentes]
        linhas = conn.execute(
            f"select id::text, bitrix_contact_id, {', '.join(cols)} from public.contacts "
            "where deleted_at is null and coalesce(is_duplicate,false) = false "
            "and bitrix_contact_id = any(%s)", (list(propostas),)).fetchall()
        por_bitrix = defaultdict(list)
        for ln in linhas:
            por_bitrix[ln[1]].append((ln[0], dict(zip(cols, ln[2:]))))
        relacionados = {r[0] for r in conn.execute("select contact_id::text from public.contact_social_media where plataforma='facebook'")}
        parentes = {(r[0], r[1]) for r in conn.execute("select contact_id::text, relationship_type from public.contact_relatives")}
        religiao_ok = bool(conn.execute(
            "select 1 from information_schema.columns where table_schema='public' "
            "and table_name='contact_sensitive_personal_data' and column_name='religiao_origem'").fetchone())
        com_religiao = {r[0] for r in conn.execute(
            "select contact_id::text from public.contact_sensitive_personal_data where religiao is not null")}

        gravar = []  # (contact_id, {col: valor}, facebook, parentes)
        for bid, (p, extra) in propostas.items():
            alvos = por_bitrix.get(bid)
            for campo in list(p) + [k for k in extra if k != "filhos"]:
                cont[campo]["no_bitrix"] += 1
            if not alvos:
                for campo in p:
                    cont[campo]["contato_fora_do_singu"] += 1
                continue
            for cid, atual in alvos:
                novos = {}
                for campo, valor in p.items():
                    if campo not in existentes:
                        cont[campo]["aguarda_migration"] += 1
                        acoes.append((cid, campo, "aguarda migration"))
                    elif vazio_no_singu(COLUNAS[campo][0], atual.get(campo)):
                        novos[campo] = valor
                        cont[campo]["preenche"] += 1
                        acoes.append((cid, campo, "preenche"))
                    else:
                        cont[campo]["ja_preenchido_mantido"] += 1
                        acoes.append((cid, campo, "mantém o do Singu"))
                fb = extra.get("facebook") if cid not in relacionados else None
                if extra.get("facebook"):
                    cont["facebook"]["preenche" if fb else "ja_preenchido_mantido"] += 1
                pts = {t: extra[t] for t in ("mae", "pai") if t in extra and (cid, t) not in parentes}
                for t in ("mae", "pai"):
                    if t in extra:
                        cont[t]["preenche" if t in pts else "ja_preenchido_mantido"] += 1
                if "religiao" in extra:
                    if not religiao_ok:
                        cont["religiao"]["aguarda_migration"] += 1
                    elif cid in com_religiao:
                        cont["religiao"]["ja_preenchido_mantido"] += 1
                    else:
                        pts["religiao"] = extra["religiao"]
                        cont["religiao"]["preenche"] += 1
                        acoes.append((cid, "religiao", "preenche (sem consentimento)"))
                if novos or fb or pts:
                    gravar.append((cid, novos, fb, pts))

        if a.aplicar:
            feitos = 0
            for ini in range(0, len(gravar), a.lote):
                with conn.transaction():
                    for cid, novos, fb, pts in gravar[ini:ini + a.lote]:
                        if novos:
                            sets, vals = [], []
                            for col, v in novos.items():
                                tipo = COLUNAS[col][0]
                                guarda = f"coalesce(cardinality({col}),0)=0" if tipo == "lista" else f"{col} is null"
                                sets.append(f"{col} = case when {guarda} then %s else {col} end")
                                vals.append(v)
                            rastro = {"campos": sorted(novos), "em": agora}
                            sets.append("extra_data = coalesce(extra_data,'{}'::jsonb) || jsonb_build_object(%s::text, %s::jsonb)")
                            vals += [CHAVE_RASTRO, Jsonb(rastro)]
                            conn.execute(f"update public.contacts set {', '.join(sets)} where id = %s", (*vals, cid))
                        if fb:
                            conn.execute(
                                "insert into public.contact_social_media (contact_id, plataforma, url, origem, fonte) "
                                "values (%s, 'facebook', %s, 'bitrix24_ficha', 'bitrix') "
                                "on conflict (contact_id, plataforma) do nothing", (cid, fb))
                        for tipo, nome in pts.items():
                            if tipo == "religiao":
                                conn.execute(
                                    "insert into public.contact_sensitive_personal_data "
                                    "(contact_id, user_id, religiao, religiao_origem) "
                                    "select id, user_id, %s::text, 'bitrix_sem_consentimento' from public.contacts "
                                    "where id = %s and user_id is not null "
                                    "on conflict (contact_id) do update set religiao = excluded.religiao, "
                                    "religiao_origem = excluded.religiao_origem "
                                    "where public.contact_sensitive_personal_data.religiao is null",
                                    (nome, cid))
                                continue
                            conn.execute(
                                "insert into public.contact_relatives (contact_id, user_id, name, relationship_type) "
                                "select id, user_id, %s::text, %s::text from public.contacts where id = %s and user_id is not null",
                                (nome, tipo, cid))
                        feitos += 1
                print(f"lote {ini // a.lote + 1}: {feitos} contatos gravados", file=sys.stderr)

    with (a.saida / "acoes.csv").open("w", newline="", encoding="utf-8") as f:
        w = csv.writer(f)
        w.writerow(["contact_id", "campo", "acao"])
        w.writerows(acoes)
    md = ["# Importação da ficha pessoal do Bitrix", "",
          f"- Contatos no Bitrix: **{len(contatos)}**; com algum dado pessoal: **{len(propostas)}**",
          f"- Achados no Singu (por bitrix_contact_id): **{sum(1 for b in propostas if b in por_bitrix)}**",
          f"- Modo: **{'APLICADO' if a.aplicar else 'SIMULAÇÃO'}**", "",
          "| campo | no Bitrix | preenche | já preenchido (mantido) | contato fora do Singu | aguarda migration |",
          "|---|---|---|---|---|---|"]
    for campo in sorted(cont):
        c = cont[campo]
        md.append(f"| {campo} | {c['no_bitrix']} | {c['preenche']} | {c['ja_preenchido_mantido']} | "
                  f"{c['contato_fora_do_singu']} | {c['aguarda_migration']} |")
    md += ["", "## Não importado (só contagem de contatos do Bitrix)"]
    md += [f"- {k}: {so_rel[k]} — {SO_RELATORIO[k]}" for k in SO_RELATORIO]
    (a.saida / "RELATORIO.md").write_text("\n".join(md) + "\n", encoding="utf-8")
    print("\n".join(md))
    return 0


if __name__ == "__main__":
    sys.exit(main())
