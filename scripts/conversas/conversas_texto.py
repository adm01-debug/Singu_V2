"""Regras determinísticas de leitura de texto (sem banco, sem rede) — cobertas por test_conversas.py.

HTML do e-mail -> texto; separa a parte nova da citação ("Em ... escreveu:", "De: ... Enviado:");
tira rodapé legal; acha o bloco de assinatura e lê nome, cargo, empresa, telefones, sites e CNPJ;
lê autoapresentação de chat ("aqui é a Ana da Sicoob X", "sou o João, comprador da Y").
"""
from __future__ import annotations

import html as _html
import re
import unicodedata

DDDS = {11, 12, 13, 14, 15, 16, 17, 18, 19, 21, 22, 24, 27, 28, 31, 32, 33, 34, 35, 37, 38,
        41, 42, 43, 44, 45, 46, 47, 48, 49, 51, 53, 54, 55, 61, 62, 63, 64, 65, 66, 67, 68, 69,
        71, 73, 74, 75, 77, 79, 81, 82, 83, 84, 85, 86, 87, 88, 89, 91, 92, 93, 94, 95, 96, 97,
        98, 99}

# Cargo/setor: palavra-chave (sem acento) -> forma canônica quando a linha é só o setor.
CARGOS = {
    "analista": "Analista", "assistente": "Assistente", "auxiliar": "Auxiliar", "estagiario": "Estagiário",
    "estagiaria": "Estagiária", "coordenador": "Coordenador", "coordenadora": "Coordenadora",
    "gerente": "Gerente", "diretor": "Diretor", "diretora": "Diretora", "diretoria": "Diretoria",
    "supervisor": "Supervisor", "supervisora": "Supervisora", "superintendente": "Superintendente",
    "presidente": "Presidente", "vice-presidente": "Vice-presidente", "ceo": "CEO", "cfo": "CFO",
    "coo": "COO", "cmo": "CMO", "cto": "CTO", "socio": "Sócio", "socia": "Sócia",
    "proprietario": "Proprietário", "proprietaria": "Proprietária", "fundador": "Fundador",
    "fundadora": "Fundadora", "comprador": "Comprador", "compradora": "Compradora", "compras": "Compras",
    "suprimentos": "Suprimentos", "marketing": "Marketing", "mkt": "Marketing", "endomarketing": "Endomarketing",
    "rh": "RH", "recursos humanos": "RH", "financeiro": "Financeiro", "administrativo": "Administrativo",
    "comercial": "Comercial", "vendas": "Vendas", "vendedor": "Vendedor", "vendedora": "Vendedora",
    "representante": "Representante", "consultor": "Consultor", "consultora": "Consultora",
    "gestor": "Gestor", "gestora": "Gestora", "lider": "Líder", "head": "Head", "encarregado": "Encarregado",
    "encarregada": "Encarregada", "secretaria": "Secretária", "secretario": "Secretário",
    "recepcionista": "Recepcionista", "tesoureiro": "Tesoureiro", "tesoureira": "Tesoureira",
    "contador": "Contador", "contadora": "Contadora", "assessor": "Assessor", "assessora": "Assessora",
    "especialista": "Especialista", "executivo": "Executivo", "executiva": "Executiva",
    "logistica": "Logística", "eventos": "Eventos", "comunicacao": "Comunicação",
    "relacionamento": "Relacionamento", "agente": "Agente", "tecnico": "Técnico", "tecnica": "Técnica",
    "operador": "Operador", "operadora": "Operadora", "designer": "Designer", "buyer": "Buyer",
    "manager": "Manager", "coordinator": "Coordinator", "analyst": "Analyst", "purchasing": "Purchasing",
}
PALAVRAS_EMPRESA = {"ltda", "me", "eireli", "sa", "epp", "brindes", "cooperativa", "sicoob", "sicredi",
                    "unicred", "cresol", "ailos", "uniprime", "unimed", "banco", "comercio", "industria",
                    "grafica", "loja", "distribuidora", "transportes", "transportadora", "importadora",
                    "atacado", "personalizados", "promocionais", "confeccoes", "grupo", "agencia", "servicos",
                    "solucoes", "tecnologia", "engenharia", "construtora", "farmacia", "hospital", "clinica",
                    "escola", "colegio", "faculdade", "universidade", "instituto", "associacao", "sindicato",
                    "prefeitura", "secretaria", "fundacao", "consultoria", "assessoria", "empresa", "cia"}
NAO_NOME = {"tel", "fone", "telefone", "cel", "celular", "whatsapp", "whats", "zap", "email", "e-mail", "site",
            "www", "rua", "av", "avenida", "cep", "bairro", "sala", "andar", "setor", "departamento", "equipe",
            "time", "atendimento", "obrigado", "obrigada", "atenciosamente", "att", "abracos", "abraco", "bom",
            "boa", "dia", "tarde", "noite", "ola", "oi", "prezado", "prezada", "prezados", "senhor", "senhora",
            "cliente", "fornecedor", "pedido", "orcamento", "nota", "fiscal", "anexo", "segue", "favor",
            "enviado", "sent", "from", "de", "para", "assunto", "cc", "confidencial", "aviso", "unidade",
            "matriz", "filial", "pa", "pac", "posto", "central", "gerencia", "assinatura", "mobile"}
CONECTORES = {"da", "de", "do", "das", "dos", "e"}
FECHO = re.compile(
    r"^(?:atenciosamente|att\.?|at\.?te\.?|atte\.?|abra[çc]os?|abs\.?|um abra[çc]o|grat[oa]|"
    r"obrigad[oa]s?|muito obrigad[oa]|cordialmente|saudações|saudacoes|respeitosamente|sds\.?|"
    r"best regards|kind regards|regards|cumprimentos|no aguardo|fico no aguardo)\b[\s,.!:;-]*(?P<resto>.*)$", re.I)
LEGAL = re.compile(
    r"(esta (?:mensagem|e-?mail)|este (?:e-?mail|correio)|aviso legal|confidencialidade|confidential|"
    r"this (?:e-?mail|message)|antes de imprimir|pense no meio ambiente|livre de v[ií]rus|virus-free|"
    r"enviado d[eo] meu|sent from my|as informa[çc][õo]es contidas|o conte[uú]do desta|"
    r"disclaimer|lgpd|pol[ií]tica de privacidade)", re.I)
CITACAO = [
    re.compile(r"^-{2,}\s*(?:original message|mensagem original|forwarded message|mensagem encaminhada)", re.I),
    re.compile(r"^_{8,}\s*$"),
    re.compile(r"^(?:em|on)\s.{4,240}?(?:escreveu|wrote)\s*:?\s*$", re.I),
    re.compile(r"^(?:de|from)\s*:\s*.+$", re.I),
    re.compile(r"^>"),
]
SENTINELA = "⁣CITACAO⁣"
RE_EMAIL = re.compile(r"[\w.+-]+@[\w-]+(?:\.[\w-]+)+", re.I)
RE_SITE = re.compile(r"\b(?:https?://)?(?:www\.)[\w-]+(?:\.[\w-]+)+|\bhttps?://[\w-]+(?:\.[\w-]+)+", re.I)
RE_CNPJ = re.compile(r"(?<!\d)(\d{2}\.?\d{3}\.?\d{3}/?\d{4}-?\d{2})(?!\d)")
RE_TEL = re.compile(r"(?<![\d/])(?:\+?\s?55[\s.-]*)?\(?(\d{2})\)?[\s.-]*(9?\s?\d{4})[\s.-](\d{4})(?![\d/])")
RE_TEL_CRU = re.compile(r"(?<!\d)(?:55)?(\d{2})(9\d{8}|[2-5]\d{7})(?!\d)")
SEPARA_PARTES = re.compile(r"\s+[-–—|/]\s+|\s*\|\s*|\s*•\s*")


def sem_acento(t: str | None) -> str:
    return "".join(c for c in unicodedata.normalize("NFD", t or "") if unicodedata.category(c) != "Mn").casefold()


def normalizar_br(numero: str | None) -> str | None:
    """Qualquer forma de número BR -> DDD + local (10/11 dígitos) ou None. Celular sem o 9 ganha o 9."""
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
    return d if local[0] in "2345" else None


def chave_tel(numero: str | None) -> str | None:
    """DDD + 8 últimos dígitos (o mesmo celular com e sem o 9º dígito vira a mesma chave)."""
    n = normalizar_br(numero)
    return n[:2] + n[-8:] if n else None


def eh_celular(nacional: str | None) -> bool:
    return bool(nacional) and len(nacional) == 11 and nacional[2] == "9"


def normalizar_email(e: str | None) -> str | None:
    e = (e or "").strip().strip("<>\"'").lower()
    return e if RE_EMAIL.fullmatch(e) else None


def dominio(email_ou_site: str | None) -> str | None:
    t = (email_ou_site or "").strip().lower()
    if "@" in t:
        t = t.rsplit("@", 1)[1]
    t = re.sub(r"^[a-z]+://", "", t).split("/")[0].split(":")[0].strip(".")
    t = t[4:] if t.startswith("www.") else t
    return t if "." in t and re.fullmatch(r"[a-z0-9.-]+", t) else None


def cnpj_valido(d: str) -> bool:
    d = re.sub(r"\D", "", d or "")
    if len(d) != 14 or d == d[0] * 14:
        return False
    for n in (12, 13):
        pesos = list(range(n - 7, 1, -1)) + list(range(9, 1, -1))
        dv = sum(int(a) * b for a, b in zip(d[:n], pesos)) % 11
        if int(d[n]) != (0 if dv < 2 else 11 - dv):
            return False
    return True


def achar_cnpjs(texto: str) -> list[str]:
    return list(dict.fromkeys(d for m in RE_CNPJ.finditer(texto or "") if cnpj_valido(d := re.sub(r"\D", "", m.group(1)))))


def achar_telefones(texto: str) -> list[str]:
    """Telefones formatados ((62) 99999-9999, 62 3333-4444, +55 ...); número cru só em linha com 'tel/cel/whats'."""
    achados = [n for m in RE_TEL.finditer(texto or "") if (n := normalizar_br("".join(m.groups()).replace(" ", "")))]
    for linha in (texto or "").splitlines():
        if re.search(r"\b(?:tel|fone|cel|whats|zap|contato)", sem_acento(linha)):
            achados += [n for m in RE_TEL_CRU.finditer(re.sub(r"[\s().-]", "", linha)) if (n := normalizar_br("".join(m.groups())))]
    return list(dict.fromkeys(achados))


def html_para_texto(h: str) -> str:
    """HTML do e-mail -> texto com quebras de linha; início de citação vira SENTINELA."""
    h = re.sub(r"(?is)<(head|style|script)\b.*?</\1>|<!--.*?-->", " ", h or "")
    h = re.sub(r"(?i)<blockquote\b|<div[^>]+(?:gmail_quote|divRplyFwdMsg|appendonsend|moz-cite-prefix|yahoo_quoted)[^>]*>",
               f"\n{SENTINELA}\n", h)
    h = re.sub(r"(?i)<br\s*/?>|</(?:p|div|tr|li|h\d|td|table)>", "\n", h)
    t = _html.unescape(re.sub(r"<[^>]+>", " ", h)).replace("\xa0", " ")
    linhas = [re.sub(r"[ \t\r\f\v]+", " ", x).strip() for x in t.splitlines()]
    return re.sub(r"\n{3,}", "\n\n", "\n".join(linhas)).strip()


def separar_citacao(texto: str) -> tuple[str, str]:
    """(parte nova, citação). Corta no primeiro marcador de resposta/encaminhamento."""
    linhas = (texto or "").splitlines()
    for i, linha in enumerate(linhas):
        s = linha.strip()
        if s == SENTINELA:
            return "\n".join(linhas[:i]).strip(), "\n".join(linhas[i + 1:])
        if not s:
            continue
        juntas = " ".join(x.strip() for x in linhas[i:i + 3])
        for j, p in enumerate(CITACAO):
            alvo = juntas if j == 2 else s
            if not p.search(alvo):
                continue
            if j == 3 and not re.search(r"(?im)^(?:enviad[oa]|sent|data|date|para|to|assunto|subject)\s*:",
                                        "\n".join(linhas[i + 1:i + 6])):
                continue
            return "\n".join(linhas[:i]).strip(), "\n".join(linhas[i:])
    return (texto or "").strip(), ""


def cabecalhos_remetente(texto: str) -> list[tuple[str, str]]:
    """Pares (nome, e-mail) dos cabeçalhos citados: 'De: Ana Lima <ana@x.com>', '... Ana <ana@x> escreveu:'."""
    pares = []
    padroes = (r"(?im)^\s*(?:de|from)\s*:\s*\"?([^\"<\[\n]{2,80}?)\"?\s*[<\[](?:mailto:)?([\w.+-]+@[\w.-]+)[>\]]",
               r"(?is)\b(?:em|on)\s[^\n]{4,160}?,\s*\"?([^\"<\n,]{2,80}?)\"?\s*<([\w.+-]+@[\w.-]+)>\s*(?:escreveu|wrote)")
    for p in padroes:
        for m in re.finditer(p, (texto or "").replace(SENTINELA, "")):
            nome, email = m.group(1).strip(" '\"\t"), normalizar_email(m.group(2))
            if email and "@" not in nome and nome_de_pessoa(nome):
                pares.append((nome_de_pessoa(nome), email))
    return pares


def tirar_rodape_legal(texto: str) -> str:
    linhas = (texto or "").splitlines()
    for i, linha in enumerate(linhas):
        if LEGAL.search(linha):
            return "\n".join(linhas[:i]).strip()
    return (texto or "").strip()


def nome_de_pessoa(t: str | None, permitir_um: bool = False) -> str | None:
    """'MARIA DA SILVA' -> 'Maria da Silva'; None se parece empresa, cargo, contato ou lixo."""
    t = re.sub(r"\s+", " ", re.sub(r"[.,;:!]+$", "", (t or "").strip()))
    palavras = t.split()
    if not palavras or len(palavras) > 5 or (len(palavras) == 1 and not permitir_um):
        return None
    for w in palavras:
        n = sem_acento(w)
        if not re.fullmatch(r"[a-zà-ÿ'-]+", n) or n in PALAVRAS_EMPRESA or n in CARGOS or n in NAO_NOME and n not in CONECTORES:
            return None
    nucleo = [w for w in palavras if sem_acento(w) not in CONECTORES]
    if not nucleo or any(len(w) < 2 for w in nucleo) or sem_acento(palavras[0]) in CONECTORES \
            or sem_acento(palavras[-1]) in CONECTORES:
        return None
    return " ".join(w.lower() if sem_acento(w) in CONECTORES else (w[:1].upper() + w[1:].lower()) for w in palavras)


def detectar_cargo(t: str | None) -> str | None:
    """Linha curta com palavra de cargo/setor -> cargo ('Analista de Compras', 'Compras')."""
    s = re.sub(r"\s+", " ", (t or "").strip(" .,;:-|"))
    n = sem_acento(s)
    if not s or len(s) > 60 or "@" in s or re.search(r"\d{3}", s) or len(n.split()) > 7:
        return None
    if n in CARGOS:
        return CARGOS[n]
    palavras = re.findall(r"[a-z-]+", n)
    if not any(w in CARGOS for w in palavras) and "recursos humanos" not in n:
        return None
    if any(w in PALAVRAS_EMPRESA - {"compras"} for w in palavras) and not any(w in ("gerente", "diretor", "diretora") for w in palavras):
        return None
    return " ".join(w if sem_acento(w) in CONECTORES or w.isupper() and len(w) <= 4 else w[:1].upper() + w[1:].lower()
                    for w in s.split())


def bloco_assinatura(topo: str) -> list[str]:
    """Linhas da assinatura: depois do último fecho ('Atenciosamente', 'Att', 'Abraços'...) nas
    últimas 25 linhas; sem fecho, as últimas 8 linhas se tiverem 2+ sinais (telefone, site, cargo, CNPJ)."""
    linhas = [x.strip() for x in (topo or "").splitlines() if x.strip() and x.strip() != SENTINELA]
    ini = max(0, len(linhas) - 25)
    for i in range(len(linhas) - 1, ini - 1, -1):
        m = FECHO.match(linhas[i])
        if m and len(linhas[i].split()) <= 6:
            resto = [m.group("resto")] if m.group("resto").strip(" ,.-") else []
            return resto + linhas[i + 1:i + 11]
    cauda = linhas[-8:]
    sinais = sum(bool(achar_telefones(x) or RE_SITE.search(x) or RE_EMAIL.search(x) or detectar_cargo(x)
                      or achar_cnpjs(x)) for x in cauda)
    return cauda if sinais >= 2 else []


def ler_assinatura(bloco: list[str]) -> dict:
    """Bloco -> {nome, cargo, empresas (textos a casar), telefones, emails, sites, cnpjs, linhas_prova}."""
    r = {"nome": None, "cargo": None, "empresas": [], "telefones": [], "emails": [], "sites": [], "cnpjs": [], "prova": {}}
    for linha in bloco:
        r["telefones"] += achar_telefones(linha)
        r["emails"] += [e for x in RE_EMAIL.findall(linha) if (e := normalizar_email(x))]
        r["sites"] += [d for x in RE_SITE.findall(linha) if (d := dominio(x))]
        r["cnpjs"] += achar_cnpjs(linha)
        if achar_telefones(linha) or RE_EMAIL.search(linha) or RE_SITE.search(linha) or achar_cnpjs(linha):
            continue
        if re.search(r"(?i)\b(?:rua|av\.?|avenida|rodovia|cep|bairro|sala|andar|quadra|qd\.?|lote|km)\b|\d{5}-?\d{3}", linha):
            continue
        for parte in [p.strip() for p in SEPARA_PARTES.split(linha) if p and p.strip()]:
            if r["nome"] is None and (n := nome_de_pessoa(parte, permitir_um=not r["empresas"])):
                r["nome"], r["prova"]["nome"] = n, linha
            elif r["cargo"] is None and (c := detectar_cargo(parte)):
                r["cargo"], r["prova"]["cargo"] = c, linha
            elif re.search(r"[A-Za-zÀ-ÿ]{3}", parte) and len(parte) <= 70 and not FECHO.match(parte):
                r["empresas"].append(parte)
                r["prova"].setdefault("empresas", {})[parte] = linha
    for k in ("telefones", "emails", "sites", "cnpjs"):
        r[k] = list(dict.fromkeys(r[k]))
    return r


_APRESENTA = re.compile(
    r"(?:^|[\s,.!])(?P<gatilho>meu nome [eé]|me chamo|aqui quem fala [eé](?: [oa])?|quem fala [eé](?: [oa])?|"
    r"aqui [eé](?: [oa])?|eu sou(?: [oa])?|sou(?: [oa])?)\s+(?P<frase>[^.!?\n]{2,120})", re.I)
GATILHO_FORTE = re.compile(r"(?i)^(?:meu nome|me chamo|aqui quem fala|quem fala)")
PARA_NOME = {"aqui", "eu", "sim", "nao", "ok", "atendido", "atendida", "confira", "responsavel", "quem", "voce",
             "voces", "tudo", "bem", "como", "sobre", "sou", "faco", "parte", "estou", "trabalho", "atuo", "novo",
             "nova", "cliente", "contato", "seu", "sua", "o", "a", "um", "uma"}
_EMPRESA_SO = re.compile(
    r"(?:^|[\s,.!])(?:falo|falando|escrevo|trabalho|sou|represento|estou)\s+(?:aqui\s+)?(?:d[aoe]s?|n[ao]s?|pel[ao]|a|o)\s+"
    r"(?P<empresa>[^.!?\n,]{2,70})", re.I)
_CORTE_EMPRESA = re.compile(
    r"\s+(?:e\s+)?(?:gostaria|queria|quero|preciso|precisamos|tudo|bom dia|boa tarde|boa noite|tenho|temos|"
    r"estou|estamos|vou|vamos|para|pra|sobre|referente|que|com|aqui|ok|blz|beleza|td|tb|tamb[eé]m|"
    r"solicit|pedi|fiz|recebi|conforme|segue|em rela|a respeito|sou|fa[çc]o|trabalho|atuo|respons[aá]vel|"
    r"d[oa] (?:time|equipe|setor|departamento|[aá]rea))\b.*$", re.I)


def _limpar_empresa(t: str) -> str | None:
    t = _CORTE_EMPRESA.sub("", (t or "").strip())
    t = re.sub(r"[\s,;:]+$", "", t)
    return t if re.search(r"[A-Za-zÀ-ÿ]{2}", t) and len(t.split()) <= 9 else None


def autoapresentacoes(texto: str, eh_empresa=None) -> list[dict]:
    """Frases do cliente que dizem quem ele é. Devolve [{nome, cargo, empresa, prova}].

    Ambiguidade 'Maria da Silva' x 'Maria da Sicoob X': cada 'da/do/de' é um corte possível; vale o
    corte cujo resto `eh_empresa(resto)` reconhece; sem reconhecimento, o nome vai até o 1º conector
    seguido de palavra de empresa e o resto vira texto de empresa (só conta se casar depois)."""
    achados = []
    for m in _APRESENTA.finditer(texto or ""):
        frase = m.group("frase").strip()
        palavras = frase.split()
        cargo = None
        if palavras and sem_acento(palavras[0]).strip(",") in CARGOS:  # "sou o comprador da X"
            cargo_txt = re.split(r"\s+(?:d[aoe]s?|n[ao])\s+", frase, maxsplit=1)
            cargo = detectar_cargo(cargo_txt[0])
            emp = _limpar_empresa(cargo_txt[1]) if len(cargo_txt) > 1 else None
            if cargo or emp:
                achados.append({"nome": None, "cargo": cargo, "empresa": emp, "prova": m.group(0).strip()})
            continue
        if not GATILHO_FORTE.match(m.group("gatilho")) and not frase[:1].isupper():
            continue  # "sou"/"aqui é" seguido de minúscula quase sempre não é nome ("aqui é atendido...")
        nome_parte, resto = _CORTE_EMPRESA.sub("", re.split(r"[,;]", frase, maxsplit=1)[0]), ""
        if "," in frase:
            resto = frase.split(",", 1)[1]
        toks = nome_parte.split()
        fim = next((i for i, w in enumerate(toks) if sem_acento(w) in PARA_NOME | NAO_NOME - CONECTORES), len(toks))
        cortes = [i for i, w in enumerate(toks) if sem_acento(w) in ("da", "do", "de", "das", "dos", "na", "no")]
        # um corte só vale se o que vem antes é nome de pessoa (ou nada: "sou da X")
        validos = [i for i in cortes if i == 0 or nome_de_pessoa(" ".join(toks[:i]), permitir_um=True)]
        escolhido = next((i for i in validos if eh_empresa and eh_empresa(" ".join(toks[i + 1:]))), None)
        if escolhido is None:
            escolhido = next((i for i in validos if i + 1 < len(toks)
                              and (sem_acento(toks[i + 1]) in PALAVRAS_EMPRESA or toks[i + 1].isupper())), None)
        nome_toks = toks[:escolhido] if escolhido is not None else toks[:min(fim, 4)]
        while nome_toks and nome_de_pessoa(" ".join(nome_toks), permitir_um=True) is None:
            nome_toks = nome_toks[:-1]
        nome = nome_de_pessoa(" ".join(nome_toks), permitir_um=True) if nome_toks else None
        emp = _limpar_empresa(" ".join(toks[escolhido + 1:])) if escolhido is not None else None
        if resto:
            r2 = resto.strip()
            c2 = re.split(r"\s+(?:d[aoe]s?|n[ao])\s+", r2, maxsplit=1)
            if (c := detectar_cargo(c2[0])):
                cargo = c
                if len(c2) > 1 and not emp:
                    emp = _limpar_empresa(c2[1])
            elif not emp and re.match(r"(?i)(?:d[aoe]s?|n[ao])\s", r2):
                emp = _limpar_empresa(re.sub(r"(?i)^(?:d[aoe]s?|n[ao])\s+", "", r2))
        if nome or emp or cargo:
            achados.append({"nome": nome, "cargo": cargo, "empresa": emp, "prova": m.group(0).strip()})
    for m in _EMPRESA_SO.finditer(texto or ""):
        if (emp := _limpar_empresa(m.group("empresa"))) and not any(a["empresa"] == emp for a in achados):
            achados.append({"nome": None, "cargo": None, "empresa": emp, "prova": m.group(0).strip()})
    return achados


def separar_nome_perfil(nome: str | None) -> dict:
    """Nome do perfil do WhatsApp 'Ana - Compras | Sicoob X' -> pessoa, cargo, textos de empresa."""
    partes = [p.strip() for p in SEPARA_PARTES.split(nome or "") if p and p.strip()]
    r = {"nome": None, "cargo": None, "empresas": []}
    for p in partes:
        if r["nome"] is None and (n := nome_de_pessoa(p, permitir_um=True)):
            r["nome"] = n
        elif r["cargo"] is None and (c := detectar_cargo(p)):
            r["cargo"] = c
        elif len(partes) > 1 and re.search(r"[A-Za-zÀ-ÿ]{3}", p):
            r["empresas"].append(p)
    return r


def prova(t: str | None, limite: int = 80) -> str:
    t = re.sub(r"\s+", " ", (t or "").replace(SENTINELA, " ")).strip()
    return t if len(t) <= limite else t[: limite - 1] + "…"
