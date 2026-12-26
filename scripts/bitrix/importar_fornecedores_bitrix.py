#!/usr/bin/env python3
"""Carga única dos fornecedores e transportadoras do Bitrix24 (categoria própria "Fornecedores") no Singu.

O Bitrix guarda fornecedor numa categoria que crm.company.list NÃO mostra (só crm.item.list, categoryId <> 0).
Entrada (--fonte): outras_categorias.empresas.jsonl e outras_categorias.contatos.jsonl, como vieram de crm.item.list.

O que faz com cada empresa:
- já existe no Singu (mesmo CNPJ, ou mesmo nome e mais um sinal independente, sem CNPJ diferente): liga o id do Bitrix,
  preenche só o que está vazio e acrescenta o papel que falta. Nunca tira papel, nunca troca valor;
- nova com CNPJ válido e tipo definido: cria com o papel do Bitrix (revenda, suprimentos, gravação ou transportadora);
- todo o resto (sem CNPJ, parecida com outra, concorrente, sem tipo definido, CNPJ repetido na própria lista) vira caso
  da fila de revisão em casos.jsonl, para scripts/revisao/carregar_fila_revisao.py --fonte jsonl. Não entra no cadastro.
Contato só entra junto da empresa criada ou ligada, e só se nenhum contato vivo tiver o mesmo telefone ou e-mail.

--aprovados grava também os casos que a equipe aprovou na fila (tipo fornecedor_bitrix): liga à empresa sugerida ou cria,
mesmo sem CNPJ. Sem tipo no Bitrix entra como fornecedor. Concorrente nunca entra. Recusado e pendente ficam de fora.

Exige a migration 20261226200000 (company_roles). Retoma sozinho: a chave é o id do Bitrix, cada empresa é uma transação
dentro do lote, e rodar de novo não repete. --desfazer <retrato.json> volta ao estado anterior (arquiva o que foi criado e
devolve os campos que estavam vazios; nada é apagado).
Sem --aplicar é só simulação. Banco: SINGU_DB_URL; produção exige também --confirmo-producao (só com o ok do dono).
RELATORIO.md só tem contagens; acoes.csv, casos.jsonl e retrato-*.json têm dado de fornecedor: não vão para o GitHub.
"""
from __future__ import annotations

import argparse
import csv
import datetime as dt
import json
import os
import re
import sys
import unicodedata
from collections import Counter, defaultdict
from pathlib import Path
from urllib.parse import urlparse

sys.path.insert(0, str(Path(__file__).resolve().parent))  # módulos irmãos também com python -I
import cadastro_bitrix_regras as R  # noqa: E402

REF_PRODUCAO = "pgxfvjmuubtbowutlide"
USER_ID_IMPORTACAO = "0b7c504d-b3d9-4144-b6b5-40a57b84feef"  # o mesmo de cadastro_bitrix_plano
ORIGEM = "bitrix_fornecedores"
UF = {"cnpj": "ufCrm_1755634856800", "categoria": "ufCrm_1755641247112", "razao": "ufCrm_1759105893881",
      "fantasia": "ufCrm_1759105742247", "ie": "ufCrm_1755651741382", "tipo": "ufCrm_1755640309440",
      "ramo": "ufCrm_1755640150031", "sobre": "ufCrm_1755639818103", "endereco": "ufCrm_1759106485891",
      "uf": "ufCrm_1759106226042", "municipio": "ufCrm_1759106280178", "cep": "ufCrm_1759106140647",
      "ibge": "ufCrm_1755635123049", "fone_f": "ufCrm_1760538271680", "email_f": "ufCrm_1760538656385",
      "whatsapp": "ufCrm_1760621917940", "site_f": "ufCrm_1760622096080", "instagram": "ufCrm_1755641049646",
      "facebook": "ufCrm_1755641063586", "linkedin": "ufCrm_1755641036011", "grupo_transp": "ufCrm_1758799617359",
      "grupo_forn": "ufCrm_1758801299488", "transporte": "ufCrm_1755642610485", "servicos": "ufCrm_1758809681440",
      "personaliza": "ufCrm_1758803370746", "obs": "ufCrm_1755642967691", "antt": "ufCrm_1760458123556"}
# categoria do Bitrix -> (papel em company_roles, subtipo, suppliers.categoria)
PAPEIS = {"FORNECEDOR - REVENDA": ("fornecedor", "revenda", "Revenda"),
          "FORNECEDOR - SUPRIMENTO": ("fornecedor", "suprimentos", "Suprimentos"),
          "FORNECEDOR - GRAVAÇÃO": ("prestador", None, "Gravação"),
          "TRANSPORTADORA": ("transportadora", None, None)}
MARCADOR = {"fornecedor": "is_supplier", "prestador": "is_supplier", "transportadora": "is_carrier"}
TIPO_FORNECEDOR = {"FABRICANTE": "fabricante", "IMPORTADORA": "importadora", "DISTRIBUIDOR": "distribuidor"}
GENERICAS = (r"\b(ltda|eireli|epp|me|s/?a|comercio|industria|e|de|da|do|dos|das|com|ind|importacao|exportacao|importadora|"
             r"brindes|transportes?|transportadora|cargas|logistica)\b")  # "filial" fica: é outro estabelecimento
RE_REDE = re.compile(r"instagram|facebook|linkedin|google|wa\.me|whatsapp|linktr|youtube|mercadolivre|shopee|wixsite|blogspot")
RE_GRATIS = re.compile(r"@(gmail|hotmail|outlook|yahoo|uol|bol|terra|live|icloud|ig|globo|msn)\.")


# ── leitura e normalização ───────────────────────────────────────────────────
def sem_acento(s: str) -> str:
    return "".join(c for c in unicodedata.normalize("NFD", s) if ord(c) < 128).lower()


def lista(v) -> list:
    return [x for x in (v if isinstance(v, list) else [v]) if x not in (None, "", False, 0, "0")]


def chave_nome(s) -> str:
    """Nome sem acento, sem termo genérico e sem o sufixo ' - CIDADE/UF' que o time usa no título."""
    s = re.sub(r"\s-\s[^-]+/\s*[A-Za-z]{2}\s*$", "", R.texto(s))
    s = re.sub(r"[^a-z0-9/ ]", " ", sem_acento(s))
    s = " ".join(re.sub(GENERICAS, " ", s).replace("/", " ").split())
    return s if len(s) >= 4 else ""


def chave_fone(v) -> str:
    """DDD + 8 últimos dígitos: iguala com e sem o nono dígito."""
    d = (R.telefone(v) or "").lstrip("0")
    return d[:2] + d[-8:] if len(d) in (10, 11) else ""


def dominio(u) -> str:
    u = R.texto(u).lower()
    h = urlparse(u if "//" in u else "//" + u).netloc.split(":")[0].removeprefix("www.")
    return h if "." in h and not RE_REDE.search(h) else ""


def perfil(u, rede: str) -> str:
    m = re.search(rf"{rede}\.com/(?:in/|company/)?([A-Za-z0-9_.\-]+)", R.texto(u))
    h = (m.group(1) if m else "").lower().strip(".")
    return "" if h in ("", "p", "reel", "explore", "stories", "profile.php", "pages") else h


def endereco(x: dict) -> dict:
    """'Rua X  575  Bairro  Cidade  UF  CEP' (separado por dois espaços). Só devolve o que reconhece; o texto fica na ficha."""
    bruto = str(next(iter(lista(x.get(UF["endereco"]))), "")).strip()
    pre = {"estado": R.texto(next(iter(lista(x.get(UF["uf"]))), "")).upper(), "cidade": R.texto(next(iter(lista(x.get(UF["municipio"]))), "")),
           "cep": R.digitos(next(iter(lista(x.get(UF["cep"]))), ""))}
    p = [q.strip(" ,-") for q in re.split(r"\s{2,}|\n", bruto) if q.strip(" ,-")]
    if p and len(R.digitos(p[-1])) == 8:
        pre["cep"] = pre["cep"] or R.digitos(p.pop())
    if p and re.fullmatch(r"[A-Za-z]{2}", p[-1]):
        pre["estado"] = pre["estado"] or p.pop().upper()
        if len(p) >= 2:
            pre["cidade"] = pre["cidade"] or p.pop()
    if len(pre["estado"]) != 2:
        pre["estado"] = ""
    if len(pre["cep"]) != 8:
        pre["cep"] = ""
    if bruto:
        pre["logradouro"] = p[0] if p else bruto
        if len(p) >= 2 and re.fullmatch(r"\d+\w{0,3}|s/?n", p[1], re.I):
            pre["numero"] = p[1]
        if len(p) >= 3:
            pre["bairro"] = p[-1]
    return {k: v[:255] for k, v in pre.items() if v}


def ficha(x: dict, rot: dict) -> dict:
    """Item do Bitrix -> dados prontos para o Singu."""
    um = lambda k: R.texto(next(iter(lista(x.get(UF[k]))), ""))  # noqa: E731
    nomes = lambda k: [rot.get(UF[k], {}).get(str(i), str(i)) for i in lista(x.get(UF[k]))]  # noqa: E731
    fm = x.get("fm") or []
    multi = lambda t: [R.texto(v.get("value")) for v in fm if v.get("typeId") == t]  # noqa: E731
    cnpj = R.digitos(um("cnpj"))
    cnpj = cnpj.zfill(14) if len(cnpj) == 13 else cnpj
    fones = list(dict.fromkeys(t for t in map(R.telefone, [*multi("PHONE"), *lista(x.get(UF["fone_f"])), *lista(x.get(UF["whatsapp"]))]) if t))
    emails = list(dict.fromkeys(e for e in map(R.email, [*multi("EMAIL"), *lista(x.get(UF["email_f"]))]) if e))
    sites = [s for s in [*multi("WEB"), um("site_f")] if dominio(s)]
    categoria = next(iter(nomes("categoria")), "")
    f = {"id": int(x["id"]), "nome": R.texto(x.get("title")), "cnpj": cnpj if R.cnpj_valido(cnpj) else "", "cnpj_bruto": um("cnpj"),
         "razao": um("razao"), "fantasia": um("fantasia"), "ie": um("ie"), "categoria": categoria, "papel": PAPEIS.get(categoria),
         "site": sites[0] if sites else "", "fones": fones, "emails": emails, "endereco": endereco(x),
         "redes": {r: next((R.texto(u) for u in lista(x.get(UF[r])) if perfil(u, r)), "") for r in ("instagram", "facebook", "linkedin")},
         "tipo": nomes("tipo"), "ramo": nomes("ramo"), "servicos": nomes("servicos"), "transporte": nomes("transporte"),
         "grupo": next(iter(nomes("grupo_transp") + nomes("grupo_forn")), ""), "personaliza": nomes("personaliza"),
         "sobre": um("sobre"), "obs": " | ".join(t for t in (um("obs"), R.texto(re.sub(r"<[^>]+>|\[/?\w+[^\]]*\]", " ", str(x.get("comments") or "")))) if t),
         "antt": um("antt"), "endereco_bruto": um("endereco"), "criado": x.get("createdTime"), "alterado": x.get("updatedTime")}
    f["sinais"] = {"nome": {k for k in map(chave_nome, (f["nome"], f["razao"], f["fantasia"])) if k},
                   "telefone": {k for k in map(chave_fone, fones) if k},
                   # e-mail e site da mesma empresa são um sinal só: contam juntos
                   "email/site": {e for e in emails} | {d for d in map(dominio, sites) if d} | {e.split("@")[1] for e in emails if not RE_GRATIS.search(e)},
                   "instagram": {k for k in (perfil(f["redes"]["instagram"], "instagram"),) if k}}
    return f


def carregar_singu(conn) -> dict:
    """Empresas vivas e índices de busca."""
    s = {"emp": {}, "ix": defaultdict(lambda: defaultdict(set)), "bitrix": {}, "fone_ct": set(), "email_ct": set(), "con_bitrix": set()}
    for r in conn.execute("select id::text, bitrix_company_id, nome_crm, razao_social, nome_fantasia, cnpj, website, "
                          "coalesce(is_customer,false), coalesce(is_supplier,false), coalesce(is_carrier,false) "
                          "from public.companies where deleted_at is null"):
        s["emp"][r[0]] = {"bitrix": r[1], "nome": r[2] or r[4] or r[3] or "", "cnpj": R.digitos(r[5]), "cliente": r[7], "fornecedor": r[8], "transportadora": r[9]}
        if R.cnpj_valido(R.digitos(r[5])):
            s["ix"]["cnpj"][R.digitos(r[5])].add(r[0])
        for n in r[2:5]:
            if chave_nome(n):
                s["ix"]["nome"][chave_nome(n)].add(r[0])
        if dominio(r[6]):
            s["ix"]["email/site"][dominio(r[6])].add(r[0])
    s["bitrix"] = {b: i for i, b in conn.execute("select id::text, bitrix_company_id from public.companies where bitrix_company_id is not null")}
    for tabela in ("suppliers", "carriers"):  # empresa que já tinha outro id do Bitrix: a marca da carga fica na ficha do papel
        s["bitrix"] |= {int(b): i for i, b in conn.execute(f"select company_id::text, spa_data->'bitrix_fornecedor'->>'id' from public.{tabela} "
                                                           "where jsonb_typeof(spa_data->'bitrix_fornecedor') = 'object'") if b}
    for i, n in conn.execute("select company_id::text, coalesce(numero_normalizado, numero) from public.company_phones"):
        if i in s["emp"] and chave_fone(n):
            s["ix"]["telefone"][chave_fone(n)].add(i)
    for i, e in conn.execute("select company_id::text, lower(email) from public.company_emails"):
        if i in s["emp"] and e and "@" in e:
            s["ix"]["email/site"][e].add(i)
            if not RE_GRATIS.search(e):
                s["ix"]["email/site"][e.split("@")[1]].add(i)
    for i, u in conn.execute("select company_id::text, url from public.company_social_media where plataforma = 'instagram'"):
        if i in s["emp"] and perfil(u, "instagram"):
            s["ix"]["instagram"][perfil(u, "instagram")].add(i)
    s["fone_ct"] = {chave_fone(n) for n, in conn.execute("select p.numero_normalizado from public.contact_phones p join public.contacts c "
                                                         "on c.id = p.contact_id where c.deleted_at is null")} - {""}
    s["email_ct"] = {e for e, in conn.execute("select lower(p.email) from public.contact_emails p join public.contacts c "
                                              "on c.id = p.contact_id where c.deleted_at is null")}
    s["con_bitrix"] = {b for b, in conn.execute("select bitrix_contact_id from public.contacts where bitrix_contact_id is not null")}
    return s


# ── decisão ──────────────────────────────────────────────────────────────────
def decidir(f: dict, s: dict, cnpj_na_lista: Counter) -> tuple[str, str | None, list[str], str]:
    """(ação, id do Singu, sinais, motivo). Ação: feito | ligar | criar | revisar."""
    if f["id"] in s["bitrix"]:
        return "feito", s["bitrix"][f["id"]], [], "já importado"
    sinais = defaultdict(set)
    for tipo, valores in f["sinais"].items():
        for v in valores:
            achados = s["ix"][tipo].get(v, ())
            for i in achados if len(achados) <= 5 else ():  # valor comum a muitas empresas não identifica ninguém
                sinais[i].add(tipo)
    mesmos = s["ix"]["cnpj"].get(f["cnpj"], set()) if f["cnpj"] else set()
    ordem = sorted(sinais, key=lambda i: (-len(sinais[i]), i))
    parecida = ordem[0] if ordem else None
    prova = sorted(sinais.get(parecida, ()))
    if f["categoria"] == "CONCORRENTE":
        return "revisar", None, [], "Marcado como concorrente no Bitrix"
    if f["cnpj"] and cnpj_na_lista[f["cnpj"]] > 1:
        return "revisar", next(iter(mesmos), None), ["cnpj"], "Mesmo CNPJ em mais de um fornecedor do Bitrix"
    if len(mesmos) > 1:
        return "revisar", sorted(mesmos)[0], ["cnpj"], "CNPJ em mais de uma empresa do Singu"
    if not f["papel"]:
        return "revisar", next(iter(mesmos), parecida), ["cnpj"] if mesmos else prova, "Sem tipo definido no Bitrix"
    if mesmos:
        alvo = next(iter(mesmos))
        if s["emp"][alvo]["bitrix"]:
            return "ligar", alvo, ["cnpj"], "mesmo CNPJ (já ligada a outro id do Bitrix: só papel e campos vazios)"
        return "ligar", alvo, ["cnpj"], "mesmo CNPJ"
    if parecida:
        e = s["emp"][parecida]
        unica = len(ordem) == 1 or len(sinais[ordem[1]]) < len(sinais[parecida])
        if unica and "nome" in sinais[parecida] and len(sinais[parecida]) >= 2 and not (f["cnpj"] and e["cnpj"]) and not re.search(r"/[A-Z]{2}\s*$", f["nome"]):
            return "ligar", parecida, prova, "mesmo nome e outro sinal"
        return "revisar", parecida, prova, "Parecida com empresa do Singu" + (", com CNPJ diferente" if f["cnpj"] and e["cnpj"] else "")
    if not f["cnpj"]:
        return "revisar", None, [], "CNPJ inválido no Bitrix" if R.digitos(f["cnpj_bruto"]) else "Fornecedor sem CNPJ"
    return "criar", None, [], "nova com CNPJ válido"


def decidir_aprovado(f: dict, sugerida: str | None, s: dict, cnpjs_no_plano: set) -> tuple[str, str | None, list[str], str]:
    """Caso aprovado na fila: a pessoa já conferiu, então basta um alvo vivo; sem alvo, cria."""
    if f["categoria"] == "CONCORRENTE":
        return "revisar", None, [], "Aprovada, mas é concorrente: não entra"
    mesmos = s["ix"]["cnpj"].get(f["cnpj"], set()) if f["cnpj"] else set()
    alvo = sugerida if sugerida in s["emp"] else next(iter(mesmos)) if len(mesmos) == 1 else None
    if sugerida and not alvo:
        return "revisar", None, [], "Aprovada, mas a empresa sugerida foi arquivada"
    if alvo:
        return "ligar", alvo, [], "aprovada na fila"
    if mesmos or f["cnpj"] in cnpjs_no_plano:
        return "revisar", None, ["cnpj"], "Aprovada, mas o CNPJ já está em outra empresa"
    return "criar", None, [], "aprovada na fila"


def caso(f: dict, alvo: str | None, sinais: list[str], motivo: str, s: dict, contatos: list[dict]) -> dict:
    e = s["emp"].get(alvo or "", {})
    limpa = lambda d: {k: (v[:497] + "..." if isinstance(v, str) and len(v) > 500 else v) for k, v in d.items() if v not in (None, "", [], {})}  # noqa: E731
    slug = re.sub(r"[^a-z0-9]+", "_", sem_acento(motivo)).strip("_")[:60]
    return {"tipo": "fornecedor_bitrix", "chave_origem": f"empresa_bitrix:{f['id']}", "origem": "importar_fornecedores_bitrix", "payload": {
        "titulo": f"{f['nome'] or 'sem nome'}{' → ' + e['nome'] if e else ''}"[:300], "motivo_revisao": slug, "motivo_texto": motivo,
        "proposta": limpa({"Ação": f"Ligar a {e['nome']}" if e else "Criar empresa", "Papel": f["categoria"], "CNPJ": f["cnpj"] and R.formata_cnpj(f["cnpj"]) or f["cnpj_bruto"],
                           "Razão social": f["razao"], "Cidade/UF": "/".join(v for v in (f["endereco"].get("cidade"), f["endereco"].get("estado")) if v)}),
        "prova": limpa({"Coincide em": ", ".join(sinais), "CNPJ no Singu": e.get("cnpj"), "Telefones": f["fones"][:5], "E-mails": f["emails"][:5], "Site": f["site"],
                        "Instagram": f["redes"]["instagram"], "Ramo": f["ramo"], "Sobre": f["sobre"], "Contatos": [c["nome"] for c in contatos]}),
        "referencias": limpa({"company_id": alvo, "bitrix_company_id": f["id"]})}}


# ── gravação ─────────────────────────────────────────────────────────────────
COLS_FOTO = ("bitrix_company_id", "razao_social", "nome_fantasia", "inscricao_estadual", "website", "cnpj", "cnpj_base", "is_supplier", "is_carrier")


def gravar_empresa(conn, f: dict, alvo: str | None, agora: str) -> tuple[str, dict]:
    from psycopg.types.json import Jsonb  # noqa: PLC0415

    import cadastro_bitrix_gravacao as G  # noqa: PLC0415

    papel, subtipo, categoria = f["papel"] or ("fornecedor", None, None)
    marcador, rastro = MARCADOR[papel], {"em": agora, "carga": ORIGEM, "bitrix_id": f["id"], "categoria": f["categoria"]}
    foto = {"bitrix_id": f["id"], "criada": alvo is None}
    if alvo is None:
        alvo = G.criar_empresa(conn, {
            "bitrix_company_id": f["id"], "nome_crm": f["nome"], "razao_social": f["razao"] or None, "nome_fantasia": f["fantasia"] or None,
            "cnpj": f["cnpj"] and R.formata_cnpj(f["cnpj"]) or None, "cnpj_base": f["cnpj"][:8] or None, "inscricao_estadual": f["ie"][:50] or None, "website": f["site"] or None,
            "is_customer": False, "is_supplier": False, "is_carrier": False, "bitrix_created_at": f["criado"], "bitrix_updated_at": f["alterado"],
            "emails": f["emails"], "fones": f["fones"]}, rastro, None)
        if alvo is None:
            raise RuntimeError(f"empresa {f['id']} já existia: rode a simulação de novo")
        foto["novos"] = {}
    else:
        antes = conn.execute(f"select {', '.join(COLS_FOTO)} from public.companies where id = %s and deleted_at is null for update", (alvo,)).fetchone()
        if antes is None:
            raise RuntimeError(f"empresa {alvo} foi arquivada: rode a simulação de novo")
        foto["antes"] = dict(zip(COLS_FOTO, antes))
        G.vincular_empresa(conn, alvo, f["id"], rastro)
        campos = {k: v for k, v in {"razao_social": f["razao"], "nome_fantasia": f["fantasia"], "inscricao_estadual": f["ie"][:50], "website": f["site"]}.items() if v}
        if f["cnpj"] and not R.digitos(foto["antes"]["cnpj"]):
            campos |= {"cnpj": R.formata_cnpj(f["cnpj"]), "cnpj_base": f["cnpj"][:8]}
        if campos:
            G.preencher_empresa(conn, alvo, campos, rastro)
        tel = {r[0] for r in conn.execute("select id::text from public.company_phones where company_id = %s", (alvo,))}
        ema = {r[0] for r in conn.execute("select id::text from public.company_emails where company_id = %s", (alvo,))}
        G._fones(conn, "company_phones", "company_id", alvo, f["fones"], not tel)
        G._emails(conn, "company_emails", "company_id", alvo, f["emails"], not ema)
        foto["novos"] = {"company_phones": [r[0] for r in conn.execute("select id::text from public.company_phones where company_id = %s", (alvo,)) if r[0] not in tel],
                         "company_emails": [r[0] for r in conn.execute("select id::text from public.company_emails where company_id = %s", (alvo,)) if r[0] not in ema]}
    foto["company_id"] = alvo
    # papel antes do marcador: o gatilho de companies só abre "fornecedor" se não houver fornecedor nem prestador aberto
    r = conn.execute("insert into public.company_roles (company_id, papel, subtipo) values (%s, %s, %s) "
                     "on conflict (company_id, papel) where encerrado_em is null do nothing returning id::text", (alvo, papel, subtipo)).fetchone()
    foto["papel_aberto"] = r and r[0]
    if subtipo and not r:
        r = conn.execute("update public.company_roles set subtipo = %s where company_id = %s and papel = %s and encerrado_em is null and subtipo is null returning id::text",
                         (subtipo, alvo, papel)).fetchone()
        foto["subtipo_posto"] = r and [r[0], subtipo]
    conn.execute(f"update public.companies set {marcador} = true where id = %s and {marcador} is distinct from true", (alvo,))
    ficha_b = {k: v for k, v in {"id": f["id"], "categoria": f["categoria"], "tipo": f["tipo"], "ramo": f["ramo"], "personalizacao": f["personaliza"], "sobre": f["sobre"],
                                 "observacoes": f["obs"], "antt": f["antt"], "endereco": f["endereco_bruto"], "em": agora}.items() if v}
    tabela = "carriers" if papel == "transportadora" else "suppliers"
    linha = conn.execute(f"select to_jsonb(t) - 'updated_at' from public.{tabela} t where company_id = %s", (alvo,)).fetchone()
    foto[tabela] = linha and linha[0]
    if papel == "transportadora":
        sets = {"tipo_transporte": ", ".join(f["transporte"]) or None, "grupo_economico": f["grupo"] or None, "observacoes": f["obs"] or None}
        listas = {}
    else:
        sets = {"categoria": categoria, "tipo_fornecedor": "prestador de serviço" if papel == "prestador" else next((TIPO_FORNECEDOR[t] for t in f["tipo"] if t in TIPO_FORNECEDOR), None),
                "ramo_atividade": ", ".join(f["ramo"]) or None, "grupo_economico": f["grupo"] or None}
        listas = {"servicos": f["servicos"]}
    sql = [f"{c} = coalesce(nullif(btrim({c}), ''), %s)" for c in sets] + [f"{c} = case when coalesce(cardinality({c}), 0) = 0 then %s::text[] else {c} end" for c in listas]
    conn.execute(f"update public.{tabela} set {', '.join(sql)}, spa_data = case when spa_data is null or jsonb_typeof(spa_data) = 'object' "
                 "then coalesce(spa_data, '{}'::jsonb) || jsonb_build_object('bitrix_fornecedor', %s::jsonb) else spa_data end where company_id = %s",
                 (*sets.values(), *(v or None for v in listas.values()), Jsonb(ficha_b), alvo))
    foto["depois"] = dict(zip(COLS_FOTO, conn.execute(f"select {', '.join(COLS_FOTO)} from public.companies where id = %s", (alvo,)).fetchone()))
    foto[f"{tabela}_depois"] = conn.execute(f"select to_jsonb(t) - 'updated_at' from public.{tabela} t where company_id = %s", (alvo,)).fetchone()[0]
    for rede, url in f["redes"].items():
        if url:
            n = conn.execute("insert into public.company_social_media (company_id, plataforma, handle, url, origem) values (%s, %s::public.social_media_platform, %s, %s, %s) "
                             "on conflict (company_id, plataforma) do nothing returning id::text", (alvo, rede, perfil(url, rede), url, ORIGEM)).fetchone()
            if n:
                foto["novos"].setdefault("company_social_media", []).append(n[0])
    e = f["endereco"]
    if e.get("cidade") or e.get("logradouro"):
        n = conn.execute("insert into public.company_addresses (company_id, tipo, is_primary, cep, logradouro, numero, bairro, cidade, estado, origem) "
                         "select %s, 'comercial', true, %s, %s, %s, %s, %s, %s, %s where not exists (select 1 from public.company_addresses where company_id = %s) returning id::text",
                         (alvo, *(e.get(k) for k in ("cep", "logradouro", "numero", "bairro", "cidade", "estado")), ORIGEM, alvo)).fetchone()
        if n:
            foto["novos"]["company_addresses"] = [n[0]]
    return alvo, foto


def gravar_contato(conn, c: dict, empresa: str, agora: str) -> str | None:
    import cadastro_bitrix_gravacao as G  # noqa: PLC0415

    cid = G.criar_contato(conn, {"bitrix_id": c["id"], "first_name": c["nome"], "last_name": c["sobrenome"], "company_bitrix_id": None, "bitrix_created_at": c["criado"],
                                 "emails": c["emails"], "fones": c["fones"]}, USER_ID_IMPORTACAO, {"em": agora, "carga": ORIGEM})
    if cid:
        conn.execute("update public.contacts set company_id = %s where id = %s", (empresa, cid))
    return cid


def devolver(conn, tabela: str, chave: str, valor: str, antes: dict, depois: dict) -> tuple[int, int]:
    """Volta cada campo que a carga mudou, se ele ainda está como ela deixou. (devolvidos, mudados por alguém depois)."""
    atual = conn.execute(f"select to_jsonb(t) from public.{tabela} t where {chave} = %s for update", (valor,)).fetchone()[0]
    mudou = [c for c in depois if antes.get(c) != depois[c]]
    volta = {c: antes.get(c) for c in mudou if atual.get(c) == depois[c]}
    if volta:
        cols = ", ".join(volta)
        conn.execute(f"update public.{tabela} t set ({cols}) = (select {cols} from jsonb_populate_record(null::public.{tabela}, %s::jsonb)) where {chave} = %s",
                     (json.dumps(volta), valor))
    return len(volta), sum(atual.get(c) not in (depois[c], antes.get(c)) for c in mudou)


def desfazer(conn, retrato: Path) -> Counter:
    """Arquiva o que a carga criou e devolve o que ela preencheu, se ninguém mexeu depois. Nenhuma linha é apagada:
    telefone, e-mail, rede e endereço acrescentados a uma empresa que já existia continuam nela (contados no resumo)."""
    n = Counter()
    for x in map(json.loads, retrato.read_text(encoding="utf-8").splitlines()):
        with conn.transaction():
            for cid in x["contatos"]:
                n["contatos arquivados"] += conn.execute("update public.contacts set deleted_at = now() where id = %s and deleted_at is null", (cid,)).rowcount
            if x["criada"]:
                n["empresas arquivadas"] += conn.execute("update public.companies set deleted_at = now() where id = %s and deleted_at is null", (x["company_id"],)).rowcount
                continue
            # o papel fecha antes do marcador: assim o gatilho de companies não encontra o que fechar
            if x["papel_aberto"]:
                n["papéis encerrados"] += conn.execute("update public.company_roles set encerrado_em = greatest(now(), iniciado_em) where id = %s and encerrado_em is null", (x["papel_aberto"],)).rowcount
            if x.get("subtipo_posto"):
                conn.execute("update public.company_roles set subtipo = null where id = %s and subtipo = %s and encerrado_em is null", x["subtipo_posto"])
            voltou, ficou = devolver(conn, "companies", "id", x["company_id"], x["antes"], x["depois"])
            for tabela in ("suppliers", "carriers"):
                if x.get(tabela) and x.get(f"{tabela}_depois"):
                    v, f = devolver(conn, tabela, "company_id", x["company_id"], x[tabela], x[f"{tabela}_depois"]); voltou += v; ficou += f
            n["campos devolvidos"] += voltou; n["campos mantidos (alguém mudou depois)"] += ficou
            n["telefones, e-mails, redes e endereços que continuam"] += sum(len(v) for v in x["novos"].values())
            n["empresas devolvidas"] += 1
    return n


# ── execução ─────────────────────────────────────────────────────────────────
def main() -> int:  # noqa: C901, PLR0912, PLR0915 — orquestração linear: ler, decidir, gravar, relatar
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("--fonte", type=Path, help="pasta com outras_categorias.*.jsonl e rotulos.json")
    ap.add_argument("--saida", type=Path, help="pasta do relatório, dos casos e do retrato")
    ap.add_argument("--aplicar", action="store_true"); ap.add_argument("--confirmo-producao", action="store_true")
    ap.add_argument("--aprovados", action="store_true", help="inclui os casos aprovados na fila de revisão")
    ap.add_argument("--lote", type=int, default=25); ap.add_argument("--limite", type=int, default=0, help="grava só as N primeiras (teste)")
    ap.add_argument("--desfazer", type=Path, help="retrato-*.jsonl de uma carga anterior")
    a = ap.parse_args()
    dsn = os.environ.get("SINGU_DB_URL")
    if not dsn or not (a.desfazer or (a.fonte and a.saida)):
        print("defina SINGU_DB_URL e use --fonte/--saida ou --desfazer", file=sys.stderr)
        return 2
    grava = a.aplicar or bool(a.desfazer)
    if grava and REF_PRODUCAO in dsn and not a.confirmo_producao:
        print("RECUSADO: é o banco de produção do Singu; só com o ok do dono e --confirmo-producao", file=sys.stderr)
        return 3
    import psycopg  # noqa: PLC0415

    with psycopg.connect(dsn, autocommit=True, connect_timeout=30) as conn:
        conn.execute("set statement_timeout = '120s'"); conn.execute("set lock_timeout = '10s'")
        # carga em lote não vira centenas de avisos "empresa.criada/atualizada" para os outros sistemas (fn_evento_cadastro_em_carga)
        conn.execute("set app.bulk_import_mode = 'on'")
        if a.desfazer:
            for k, v in desfazer(conn, a.desfazer).items():
                print(f"{k}: {v}")
            return 0
        if not grava:
            conn.execute("set default_transaction_read_only = on")
        if grava and not conn.execute("select to_regclass('public.company_roles')").fetchone()[0]:
            print("falta a migration 20261226200000 (company_roles)", file=sys.stderr)
            return 3
        rot = json.loads((a.fonte / "rotulos.json").read_text(encoding="utf-8"))
        fichas = [ficha(json.loads(ln), rot) for ln in (a.fonte / "outras_categorias.empresas.jsonl").open(encoding="utf-8")]
        contatos = defaultdict(list)
        for x in map(json.loads, (a.fonte / "outras_categorias.contatos.jsonl").open(encoding="utf-8")):
            ems, fos = [[R.texto(v.get("value")) for v in x.get("fm") or [] if v.get("typeId") == t] for t in ("EMAIL", "PHONE")]
            for emp in (x.get("companyIds") or [x.get("companyId") or 0])[:1]:
                contatos[int(emp)].append({"id": int(x["id"]), "nome": R.texto(x.get("name")), "sobrenome": R.texto(x.get("lastName")), "criado": x.get("createdTime"),
                                           "emails": list(dict.fromkeys(e for e in map(R.email, ems) if e)), "fones": list(dict.fromkeys(t for t in map(R.telefone, fos) if t))})
        s = carregar_singu(conn)
        cont, plano, casos, acoes, usadas = Counter(), [], [], [], set()
        aprovados = {int(k.split(":")[1]): emp for k, emp in conn.execute(
            "select chave_origem, payload->'referencias'->>'company_id' from public.fila_revisao where tipo = 'fornecedor_bitrix' and status = 'aprovada'")} if a.aprovados else {}
        na_lista = Counter(f["cnpj"] for f in fichas if f["cnpj"])
        for f in sorted(fichas, key=lambda f: f["id"]):
            acao, alvo, sinais, motivo = decidir(f, s, na_lista)
            if acao == "revisar" and f["id"] in aprovados:
                acao, alvo, sinais, motivo = decidir_aprovado(f, aprovados[f["id"]], s, {p[0]["cnpj"] for p in plano if p[0]["cnpj"]})
            if acao == "ligar" and alvo in usadas:
                acao, motivo = "revisar", "Mesma empresa do Singu para dois fornecedores do Bitrix"
            if acao == "ligar":  # caso de revisão só sugere a empresa: não reserva
                usadas.add(alvo)
            cont[f"{acao}|{motivo}"] += 1; e = s["emp"].get(alvo or "", {})
            if acao == "revisar":
                casos.append(caso(f, alvo, sinais, motivo, s, contatos[f["id"]]))
            elif acao in ("ligar", "criar"):
                papel = (f["papel"] or ("fornecedor",))[0]; falta = acao == "criar" or not e["transportadora" if papel == "transportadora" else "fornecedor"]
                cont[f"papel|{papel}: " + ("criada com ele" if acao == "criar" else "acrescenta" + (" (só cliente hoje)" if e["cliente"] and not e["fornecedor"] and not e["transportadora"] else "") if falta else "já tinha")] += 1
                plano.append((f, alvo))
                for c in contatos[f["id"]]:
                    repetido = c["id"] in s["con_bitrix"] or any(chave_fone(t) in s["fone_ct"] for t in c["fones"]) or any(m in s["email_ct"] for m in c["emails"])
                    c["pular"] = repetido or not (c["nome"] and (c["fones"] or c["emails"]))
                    cont["contato|" + ("já existe no Singu" if repetido else "sem nome ou sem telefone e e-mail" if c["pular"] else "cria")] += 1
            acoes.append([f["id"], f["nome"], acao, motivo, "+".join(sinais), alvo or "", e.get("nome", ""), f["categoria"], f["cnpj"]])
        cont["contato|empresa foi para revisão"] = sum(len(contatos[int(c["payload"]["referencias"]["bitrix_company_id"])]) for c in casos)
        cont["contato|sem fornecedor na lista"] = sum(len(v) for k, v in contatos.items() if k not in {f["id"] for f in fichas})

        a.saida.mkdir(parents=True, exist_ok=True); a.saida.chmod(0o700)
        with (a.saida / "acoes.csv").open("w", newline="", encoding="utf-8") as fc:
            w = csv.writer(fc); w.writerow("bitrix_id nome acao motivo sinais singu_id nome_singu categoria cnpj".split()); w.writerows(acoes)
        (a.saida / "casos.jsonl").write_text("".join(json.dumps(c, ensure_ascii=False) + "\n" for c in casos), encoding="utf-8")

        feito, agora = Counter(), dt.datetime.now(dt.timezone.utc)
        if a.aplicar:
            retrato = a.saida / f"retrato-{agora:%Y%m%d-%H%M%S}.jsonl"; plano = plano[: a.limite or None]
            for ini in range(0, len(plano), a.lote):
                fotos = []
                with conn.transaction():
                    for f, alvo in plano[ini:ini + a.lote]:
                        emp, foto = gravar_empresa(conn, f, alvo, agora.isoformat(timespec="seconds"))
                        foto["contatos"] = [i for c in contatos[f["id"]] if not c["pular"] and (i := gravar_contato(conn, c, emp, agora.isoformat(timespec="seconds")))]
                        fotos.append(foto); feito["empresas criadas" if foto["criada"] else "empresas ligadas"] += 1
                        feito["contatos criados"] += len(foto["contatos"]); feito["papéis abertos"] += bool(foto["papel_aberto"])
                    with retrato.open("a", encoding="utf-8") as fr:  # dentro da transação: não existe gravação sem retrato
                        fr.writelines(json.dumps(x, ensure_ascii=False, default=str) + "\n" for x in fotos); fr.flush(); os.fsync(fr.fileno())
                print(f"{min(ini + a.lote, len(plano))}/{len(plano)}", file=sys.stderr)
    md = ["# Carga dos fornecedores do Bitrix", "", f"- Modo: **{'APLICADO' if a.aplicar else 'SIMULAÇÃO'}** · {agora:%d/%m/%Y %H:%M} UTC",
          f"- Fornecedores no Bitrix: {len(fichas)} · contatos: {sum(map(len, contatos.values()))}", "", "| grupo | o quê | n |", "|---|---|---|"]
    md += [f"| {k.split('|')[0]} | {k.split('|')[1]} | {v} |" for k, v in sorted(cont.items()) if v]
    md += [""] + [f"- {k}: {v}" for k, v in feito.items()]
    (a.saida / "RELATORIO.md").write_text("\n".join(md) + "\n", encoding="utf-8")
    print("\n".join(md))
    return 0


if __name__ == "__main__":
    sys.exit(main())
