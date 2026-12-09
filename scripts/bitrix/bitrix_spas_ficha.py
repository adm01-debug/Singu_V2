"""Ficha normalizada dos smart processes (SPAs) de cadastro do Bitrix24: mapeamento dos campos UF e
funções puras de limpeza (CNPJ, data, dinheiro, endereço, telefone). Usado por importar_spas_cadastro_bitrix.py.
"""
from __future__ import annotations

import datetime as dt
import re
from collections import defaultdict

NOMES = {1316: "Empresas (Clientes)", 1320: "Fornecedores", 1324: "Transportadoras", 1328: "Stakeholders (Empresas)"}
UF = {
    1316: {"razao_social": "1759037755099", "cnpj": "1759037777650", "fundacao": "1759037804258",
           "natureza": "1759037827794", "tel": "1759037851954", "tel2": "1759037863906", "email": "1759037875082",
           "endereco": "1759261710443", "cep": "1759261748610", "ibge": "1759261833202", "capital": "1759261930386",
           "fantasia": "1759263276103", "cidade": "1759502954662", "uf": "1759502968662",
           "cnae": "1759261905714", "cnae_sec": "1759261856898", "tipo": "1758984703030",
           "situacao": "1758984913382", "porte": "1758999591749"},
    1320: {"razao_social": "1759776128052", "fantasia": "1759776146167", "cnpj": "1759776187375",
           "fundacao": "1759776269360", "natureza": "1759776292106", "email": "1759776308350",
           "capital": "1759776321552", "endereco": "1759776841433", "uf": "1759776851802", "cidade": "1759776984842",
           "ibge": "1759777003498", "cep": "1759777012639", "tel": "1760283529582", "tel2": "1760283541197",
           "cnae": "1759776739454", "cnae_sec": "1759776761359", "tipo": "1759769058237",
           "situacao": "1759769978031", "categoria": "1760457443226"},
    1324: {"porte": "1759771881538", "tipo": "1759771939058", "situacao": "1759772000146",
           "razao_social": "1759777276790", "fantasia": "1759777294760", "cnpj": "1759777308248",
           "fundacao": "1759777331079", "natureza": "1759777347154", "email": "1759777362502",
           "capital": "1759777377748", "endereco": "1759777511446", "cep": "1759777524814", "ibge": "1759777540650",
           "cidade": "1759777554892", "uf": "1759777570766", "tel": "1760283156957", "tel2": "1760283166828",
           "cnae": "1759777416198", "cnae_sec": "1759777463094"},
}
PREFIXO = {1316: "ufCrm106_", 1320: "ufCrm108_", 1324: "ufCrm110_", 1328: "ufCrm112_"}
UF_1328 = {"empresa": "ufCrm112_1763818479", "contato": "ufCrm112_1773346497",
           "departamentos": "ufCrm112_1763817628", "cargos": "ufCrm112_1763817906"}
PAPEL = {1316: "is_customer", 1320: "is_supplier", 1324: "is_carrier"}
CATEGORIA = {"TRANSPORTADORA": "transportadora", "FORNECEDOR - REVENDA": "Revenda",
             "FORNECEDOR - SUPRIMENTO": "Suprimentos", "FORNECEDOR - GRAVAÇÃO": "Gravação",
             "FORNECEDOR - FACÇÃO - CORTE - COSTURA": "Facção/Corte/Costura", "CONCORRENTE": "concorrente"}
PORTE = {"MICROEMPRESA": "Microempresa", "EMPRESA DE PEQUENO PORTE": "Empresa de Pequeno Porte", "DEMAIS": "Demais"}
# coluna de companies -> chave da ficha normalizada
COLS_EMPRESA = {"razao_social": "razao_social", "nome_fantasia": "fantasia", "data_fundacao": "fundacao",
                "capital_social": "capital", "natureza_juridica_desc": "natureza", "porte_rf": "porte",
                "situacao_rf": "situacao", "is_matriz": "matriz"}


def limpo(v) -> str | None:
    if v is None or isinstance(v, bool) or isinstance(v, (list, dict)):
        return None
    t = re.sub(r"\s+", " ", str(v).replace("\xa0", " ")).strip()
    return t or None


def so_digitos(v) -> str:
    return re.sub(r"\D", "", str(v or ""))


def fone_normalizado(v) -> str:
    """Igual ao trigger trg_normalizar_telefone: só dígitos; tira o 55 do país só com 12+ dígitos."""
    d = so_digitos(v)
    return d[2:] if len(d) >= 12 and d.startswith("55") else d


def cnpj(v) -> str | None:
    d = so_digitos(v)
    return d if len(d) == 14 and len(set(d)) > 1 else None


def data_br(v) -> str | None:
    """'31/12/1999' ou '1999-12-31...' -> '1999-12-31'."""
    t = limpo(v) or ""
    if m := re.fullmatch(r"(\d{2})/(\d{2})/(\d{4})", t):
        d, mth, y = m.groups()
    elif m := re.match(r"(\d{4})-(\d{2})-(\d{2})", t):
        y, mth, d = m.groups()
    else:
        return None
    try:
        return dt.date(int(y), int(mth), int(d)).isoformat()
    except ValueError:
        return None


def dinheiro(v) -> float | None:
    """'R$ 1.234.567,89' -> 1234567.89 (também aceita '1234567.89')."""
    t = (limpo(v) or "").replace("R$", "").replace(" ", "")
    if not t:
        return None
    if "," in t:
        t = t.replace(".", "").replace(",", ".")
    try:
        n = float(t)
    except ValueError:
        return None
    return round(n, 2) if 0 <= n < 1e13 else None


def rotulo_sem_codigo(v: str | None) -> str | None:
    """'2 - ATIVA' -> 'ATIVA'; 'MICROEMPRESA - 1' -> 'MICROEMPRESA'; '38440 - FORNECEDOR - REVENDA' -> 'FORNECEDOR - REVENDA'."""
    t = limpo(v)
    if not t:
        return None
    t = re.sub(r"^\d+\s*-\s*", "", t)
    return re.sub(r"\s*-\s*\d+$", "", t).strip() or None


def endereco(txt: str | None) -> dict:
    """'Rua X, 123 - Bairro' -> logradouro/numero/bairro; sem padrão, tudo no logradouro."""
    t = limpo(txt)
    if not t:
        return {}
    if m := re.fullmatch(r"(.+?),\s*([^,]+?)\s+-\s+(.+)", t):
        return {"logradouro": m.group(1)[:255], "numero": m.group(2)[:20], "bairro": m.group(3)}
    return {"logradouro": t[:255]}


def ficha(et: int, item: dict, rot: dict) -> dict:
    """Item de SPA de cadastro (1316/1320/1324) -> ficha normalizada."""
    v = {k: item.get(PREFIXO[et] + uf) for k, uf in UF[et].items()}
    enum = {k: rotulo_sem_codigo(rot.get(PREFIXO[et] + UF[et][k], {}).get(str(v[k])))
            for k in ("tipo", "situacao", "porte", "categoria") if k in v and v[k]}
    f = {"cnpj": cnpj(v["cnpj"]), "razao_social": limpo(v["razao_social"]), "fantasia": limpo(v["fantasia"]),
         "fundacao": data_br(v["fundacao"]), "capital": dinheiro(v["capital"]), "natureza": limpo(v["natureza"]),
         "situacao": enum["situacao"].title() if enum.get("situacao") else None,
         "porte": PORTE.get((enum.get("porte") or "").upper()),
         "matriz": {"TRUE": True, "FALSE": False}.get((enum.get("tipo") or "").split(" ")[0].upper()),
         "categoria": CATEGORIA.get((enum.get("categoria") or "").upper()),
         "email": (limpo(v["email"]) or "").lower() or None,
         "telefones": [t for t in (limpo(v["tel"]), limpo(v.get("tel2"))) if t and 10 <= len(fone_normalizado(t)) <= 13],
         "endereco": {**endereco(v["endereco"]), "cep": limpo(v["cep"]), "cidade": limpo(v["cidade"]),
                      "estado": (limpo(v["uf"]) or "").upper()[:2] or None,
                      "cidade_ibge": int(so_digitos(v["ibge"])) if len(so_digitos(v["ibge"])) == 7 else None},
         "cnae": limpo(v["cnae"]), "cnae_sec": limpo(v["cnae_sec"])}
    if f["email"] and not re.fullmatch(r"[^@\s]+@[^@\s]+\.[^@\s]+", f["email"]):
        f["email"] = None
    return f


def falhou(item: dict) -> bool:
    return str(item.get("stageId") or "").endswith(":FAIL")


def bitrix_id(v) -> int | None:
    """Campo 'crm' do Bitrix: '76458', 'CO_76458' ou 'C_195010' -> 76458 / 195010."""
    if isinstance(v, list):
        v = v[0] if v else None
    d = so_digitos(v)
    return int(d) if d and int(d) > 0 else None


def a_preencher_empresa(atual: dict, f: dict, papel: str | None) -> dict:
    """Colunas de companies que estão vazias e a ficha consegue preencher (+ papel se falso)."""
    novos = {c: f[k] for c, k in COLS_EMPRESA.items()
             if f.get(k) is not None and (atual.get(c) is None or str(atual.get(c)).strip() == "")}
    if papel and atual.get(papel) is not True:
        novos[papel] = True
    return novos


def unico(pares) -> dict:
    vistos: dict = defaultdict(set)
    for k, v in pares:
        vistos[k].add(v)
    return {k: next(iter(v)) for k, v in vistos.items() if len(v) == 1}

