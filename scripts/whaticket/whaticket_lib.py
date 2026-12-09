"""Funções puras do importador do WhaTicket (sem banco, sem rede) — cobertas por test_whaticket.py.

Chave de telefone: DDD + 8 últimos dígitos. Assim o mesmo celular com e sem o 9º dígito
(WhatsApp antigo grava sem o 9) vira a mesma chave.
"""
from __future__ import annotations

import re
import unicodedata
from collections import Counter

DDDS = {11, 12, 13, 14, 15, 16, 17, 18, 19, 21, 22, 24, 27, 28, 31, 32, 33, 34, 35, 37, 38,
        41, 42, 43, 44, 45, 46, 47, 48, 49, 51, 53, 54, 55, 61, 62, 63, 64, 65, 66, 67, 68, 69,
        71, 73, 74, 75, 77, 79, 81, 82, 83, 84, 85, 86, 87, 88, 89, 91, 92, 93, 94, 95, 96, 97,
        98, 99}
ALTA, MEDIA, BAIXA = "alta", "média", "baixa"
ORDEM_CONF = {ALTA: 3, MEDIA: 2, BAIXA: 1, None: 0}

# Palavras que indicam cargo/setor quando aparecem num pedaço do nome ("Ana - Compras").
CARGOS = {
    "compras": "Compras", "comprador": "Comprador", "compradora": "Compradora",
    "marketing": "Marketing", "mkt": "Marketing", "rh": "RH", "recursos humanos": "RH",
    "financeiro": "Financeiro", "comercial": "Comercial", "vendas": "Vendas",
    "diretor": "Diretor", "diretora": "Diretora", "diretoria": "Diretoria",
    "gerente": "Gerente", "gestor": "Gestor", "gestora": "Gestora",
    "coordenador": "Coordenador", "coordenadora": "Coordenadora",
    "supervisor": "Supervisor", "supervisora": "Supervisora",
    "analista": "Analista", "assistente": "Assistente", "auxiliar": "Auxiliar",
    "secretaria": "Secretária", "recepcao": "Recepção", "administrativo": "Administrativo",
    "presidente": "Presidente", "vendedor": "Vendedor", "vendedora": "Vendedora",
    "representante": "Representante", "sdr": "SDR", "closer": "Closer",
    "logistica": "Logística", "expedicao": "Expedição", "faturamento": "Faturamento",
    "eventos": "Eventos", "comunicacao": "Comunicação", "endomarketing": "Endomarketing",
}
# Palavras de empresa: se aparecem no "nome da pessoa", o nome não é confiável.
PALAVRAS_EMPRESA = {"ltda", "me", "eireli", "sa", "epp", "brindes", "cooperativa", "sicoob",
                    "sicredi", "unimed", "banco", "comercio", "industria", "grafica", "loja",
                    "distribuidora", "transportes", "transportadora", "importadora", "atacado",
                    "personalizados", "promocionais", "confeccoes", "grupo", "agencia"}
SUFIXOS_JURIDICOS = r"\b(ltda|me|eireli|s\s*a|sa|epp|mei|cia)\b"
DOMINIOS_GRATIS = {"gmail.com", "hotmail.com", "yahoo.com", "yahoo.com.br", "outlook.com",
                   "live.com", "bol.com.br", "uol.com.br", "terra.com.br", "icloud.com",
                   "msn.com", "hotmail.com.br", "outlook.com.br", "ig.com.br", "globo.com"}
SEPARADORES = re.compile(r"\s+[-–—|/]\s+|\s*\|\s*|\s*[()\[\]]\s*")


def sem_acento(t: str) -> str:
    return "".join(c for c in unicodedata.normalize("NFD", t or "")
                   if unicodedata.category(c) != "Mn").casefold()


def normalizar_br(numero: str | None) -> str | None:
    """Número do WhaTicket -> número nacional (DDD + local, 10 ou 11 dígitos) ou None.

    Celular antigo sem o 9 (10 dígitos, local começando em 6-9) ganha o 9. Fixo fica com 10.
    """
    d = re.sub(r"\D", "", numero or "")
    if len(d) in (12, 13) and d.startswith("55"):
        d = d[2:]
    if len(d) not in (10, 11) or int(d[:2]) not in DDDS:
        return None
    local = d[2:]
    if len(local) == 9:
        return d if local[0] == "9" else None
    if local[0] in "6789":
        return d[:2] + "9" + local
    if local[0] in "2345":
        return d
    return None


def chave(nacional: str | None) -> str | None:
    """DDD + 8 últimos dígitos: tolera o 9º dígito."""
    if not nacional:
        return None
    d = re.sub(r"\D", "", nacional)
    if len(d) >= 12 and d.startswith("55"):
        d = d[2:]
    if len(d) not in (10, 11):
        return None
    return d[:2] + d[-8:]


def nome_invalido(nome: str | None, numero: str | None = None) -> bool:
    n = (nome or "").strip()
    letras = re.sub(r"[^A-Za-zÀ-ÿ]", "", n)
    if len(letras) < 2:
        return True
    dn = re.sub(r"\D", "", n)
    return bool(numero and dn and len(dn) >= 8 and dn in re.sub(r"\D", "", numero))


def norm_empresa(t: str) -> str:
    """Nome de empresa comparável: sem acento, sem pontuação, sem sufixo jurídico."""
    t = sem_acento(t)
    t = re.sub(r"[^a-z0-9 ]", " ", t)
    t = re.sub(SUFIXOS_JURIDICOS, " ", t)
    return re.sub(r"\s+", " ", t).strip()


def eh_cidade_uf(t: str) -> bool:
    """'Campo Bom/RS', 'Aparecida do Taboado - MS', 'Diadema (sp)': cidade com UF, não empresa."""
    return bool(re.search(r"[-/(]\s*[A-Za-z]{2}\s*\)?\s*$", (t or "").strip()))


def nome_indexavel(nome: str | None) -> str | None:
    """Nome de empresa que pode casar com pedaço do nome do WhaTicket. Fica fora: muito curto,
    palavra de cargo/setor ("Comercial") e nome que termina em cidade/UF ("Campo Bom/RS", nome
    fantasia de PA), que casaria com a cidade escrita pelo contato."""
    if not nome or eh_cidade_uf(nome):
        return None
    n = norm_empresa(nome)
    if len(n) < 3 or n in CARGOS:
        return None
    return n


def eh_cargo(parte: str) -> str | None:
    p = norm_empresa(parte)
    if p in CARGOS:
        return CARGOS[p]
    palavras = p.split()
    if 1 <= len(palavras) <= 4:
        for w in palavras:
            if w in CARGOS:
                return parte.strip().title() if len(palavras) > 1 else CARGOS[w]
    return None


def limpar_nome_pessoa(t: str) -> str:
    t = re.sub(r"[^\wÀ-ÿ' .-]", " ", t or "")
    t = re.sub(r"[\d_]", " ", t)
    t = re.sub(r"\s+", " ", t).strip(" .-'")
    return " ".join(w.capitalize() if (w.isupper() or w.islower()) and len(w) > 2 else w
                    for w in t.split())


def separar_nome(nome: str, indice_empresas: dict[str, set[str]] | None = None) -> dict:
    """'Ana - Sicoob X', 'Ana | Compras | Sicredi Y', 'Ana (Unimed)' -> pessoa, empresa, cargo.

    O pedaço que casa com empresa do Singu (índice) vira empresa; o que tem palavra de cargo
    vira cargo; o primeiro pedaço restante é a pessoa; o resto é empresa sem casamento.
    """
    partes = [p.strip() for p in SEPARADORES.split(nome or "") if p and p.strip()]
    indice = indice_empresas or {}
    pessoa, empresas, cargo, soltos = None, [], None, 0
    if len(partes) == 1:  # nome sem separador é só a pessoa ("Bia", "Daniela"): nunca empresa
        return {"pessoa": limpar_nome_pessoa(partes[0]), "empresas": [], "cargo": None, "partes": 1, "soltos": 0}
    for p in partes:
        n = norm_empresa(p)
        if eh_cidade_uf(p):
            continue  # local do contato, não empresa
        if (c := eh_cargo(p)) and cargo is None:
            cargo = c
        elif n and n in indice:
            empresas.append(p)
        elif pessoa is None and not any(w in PALAVRAS_EMPRESA for w in n.split()):
            pessoa = p
        else:
            empresas.append(p)
            soltos += 1
    return {"pessoa": limpar_nome_pessoa(pessoa) if pessoa else None, "empresas": empresas,
            "cargo": cargo, "partes": len(partes), "soltos": soltos}


def confianca_nome(pessoa: str | None, soltos: int = 0) -> str | None:
    """alta: 1–5 palavras sem palavra de empresa e todo o resto do nome foi entendido (empresa do
    Singu ou cargo); média: sobrou pedaço desconhecido ao lado; baixa: parece empresa ou é longo."""
    if not pessoa or nome_invalido(pessoa):
        return None
    palavras = norm_empresa(pessoa).split()
    if any(w in PALAVRAS_EMPRESA for w in palavras) or len(palavras) > 5:
        return BAIXA
    return MEDIA if soltos else ALTA


def casar_empresa(texto: str, indice: dict[str, set[str]],
                  singular_de: dict[str, str | None] | None = None) -> tuple[str | None, str | None]:
    """Texto -> (company_id, confiança). Só casamento exato do nome normalizado.

    Único e com 2+ palavras = alta; único de 1 palavra = média; vários que são PAs da mesma
    singular (a carteira é da singular) = média para a singular; ambíguo = baixa, sem id.
    """
    n = norm_empresa(texto)
    ids = indice.get(n) or set()
    if len(ids) == 1:
        return next(iter(ids)), (ALTA if len(n.split()) >= 2 and len(n) >= 6 else MEDIA)
    if len(ids) > 1 and singular_de:
        raizes = {singular_de.get(i) or i for i in ids}
        if len(raizes) == 1:
            return next(iter(raizes)), MEDIA
    return (None, BAIXA) if ids else (None, None)


def dominio_email(email: str | None) -> str | None:
    if not email or "@" not in email:
        return None
    d = email.rsplit("@", 1)[1].strip().lower()
    return None if d in DOMINIOS_GRATIS or "." not in d else d


def dominio_site(site: str | None) -> str | None:
    if not site:
        return None
    d = re.sub(r"^[a-z]+://", "", site.strip().lower()).split("/")[0].split(":")[0]
    d = d[4:] if d.startswith("www.") else d
    return d if "." in d else None


def ultima_mensagem(tickets: list[dict] | None) -> str | None:
    datas = [t.get("lastReceivedMessageAt") for t in (tickets or []) if t.get("lastReceivedMessageAt")]
    return max(datas) if datas else None


def consolidar(registros: list[dict]) -> tuple[dict[str, dict], Counter]:
    """Agrupa os contatos do WhaTicket pela chave do número (duplicados viram um só).

    Devolve {chave: grupo} e contagens de descarte (grupo de WhatsApp, número inválido).
    O principal é o de nome válido com a mensagem mais recente.
    """
    grupos: dict[str, dict] = {}
    descarte: Counter = Counter()
    for r in registros:
        if r.get("isGroup"):
            descarte["grupo_whatsapp"] += 1
            continue
        nac = normalizar_br(r.get("number"))
        k = chave(nac)
        if not k:
            descarte["numero_invalido_ou_estrangeiro"] += 1
            continue
        g = grupos.setdefault(k, {"chave": k, "numero": nac, "registros": []})
        g["registros"].append(r)
        if nac and len(nac) == 11:
            g["numero"] = nac
    for g in grupos.values():
        regs = g["registros"]
        regs.sort(key=lambda r: (not nome_invalido(r.get("name"), r.get("number")),
                                 ultima_mensagem(r.get("tickets")) or "", r.get("updatedAt") or ""),
                  reverse=True)
        p = regs[0]
        g["ids"] = sorted(r["id"] for r in regs)
        g["nome"] = p.get("name") or ""
        g["email"] = next((r["email"] for r in regs if r.get("email")), None)
        g["tem_foto"] = any(r.get("profilePicUrl") for r in regs)
        g["tickets"] = sum(len(r.get("tickets") or []) for r in regs)
        g["ultima_msg"] = max((ultima_mensagem(r.get("tickets")) or "" for r in regs), default="") or None
        g["criado_em"] = min(r.get("createdAt") or "9999" for r in regs)
        g["tags"] = sorted({t.get("name", "").strip() for r in regs for t in (r.get("tags") or [])} - {""})
        if len(regs) > 1:
            descarte["duplicado_consolidado"] += len(regs) - 1
    return grupos, descarte


def melhor(candidatos: list[dict], rebaixar: bool = True) -> dict | None:
    """Escolhe o candidato de maior confiança; empate fica com a fonte de maior prioridade
    (ordem da lista). Se duas fontes concordam no mesmo valor, sobe para alta. Com rebaixar,
    discordância de outra fonte (média ou alta) derruba a alta de fora do Singu para média — vale
    para empresa; para nome não (o apelido do WhatsApp sempre difere do nome do CRM)."""
    validos = [c for c in candidatos if c.get("valor") and c.get("conf")]
    if not validos:
        return None
    escolhido = max(validos, key=lambda c: ORDEM_CONF[c["conf"]])
    concordam = {c["fonte"] for c in validos if c["valor"] == escolhido["valor"]
                 and ORDEM_CONF[c["conf"]] >= ORDEM_CONF[MEDIA]}  # baixa não confirma ninguém
    discordam = {c["fonte"] for c in validos if c["valor"] != escolhido["valor"]
                 and ORDEM_CONF[c["conf"]] >= ORDEM_CONF[MEDIA]}
    r = dict(escolhido)
    if len(concordam) >= 2 and r["conf"] != ALTA and not discordam:
        r["conf"], r["fonte"] = ALTA, "+".join(sorted(concordam))
    if discordam:
        r["conflito"] = True
        if rebaixar and r["conf"] == ALTA and not escolhido["fonte"].startswith("singu"):
            r["conf"] = MEDIA
    return r
