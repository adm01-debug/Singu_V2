"""Regras puras do importador de cadastro do Bitrix (sem rede e sem banco): normalização,
classificação dos faltantes e busca de duplicata. Testadas em test_importar_cadastro_bitrix.py."""
from __future__ import annotations

import re
import unicodedata

# Grupos dos contatos do Bitrix que não estão no Singu, na ordem em que são avaliados.
# Só "ok" é criado por padrão; os outros entram apenas com --grupos-contato.
GRUPOS_CONTATO = {
    "pessoa_interna": "colaborador/candidato marcado no Bitrix (dado do DP; nunca entra)",
    "apagado_21_03": "apagado de propósito no Singu (duplicata; hard delete de 21/03/2026 ou backup de 04/02/2026)",
    "removido_no_singu": "excluído ou desvinculado no Singu depois de 12/04/2026 (audit_log)",
    "sem_nome": "sem nome",
    "sem_email_e_telefone": "sem e-mail e sem telefone válidos",
    "so_email_generico": "sem telefone e só com e-mail genérico (contato@, compras@...)",
    "sem_empresa": "sem empresa no Bitrix",
    "ok": "nome, meio de contato e empresa",
}
GRUPOS_EMPRESA = {
    "removida_no_singu": "excluída ou desvinculada no Singu depois de 12/04/2026 (audit_log)",
    "sem_nome": "sem nome",
    "cnpj_invalido": "CNPJ preenchido, mas com dígito verificador errado",
    "sem_cnpj": "sem CNPJ (nem nos requisitos nem nos campos do Bitrix)",
    "ok": "nome e CNPJ válido",
}
NOMES_VAZIOS = {"", "sem nome", "contato", "teste", "test", "nome", "x", ".", "-", "a definir"}
LOCAIS_GENERICOS = {
    "contato", "contatos", "comercial", "vendas", "venda", "financeiro", "financas", "compras", "compra",
    "atendimento", "sac", "nfe", "nf", "fiscal", "adm", "administrativo", "administracao", "rh",
    "marketing", "mkt", "info", "faleconosco", "fale", "suporte", "recepcao", "geral", "diretoria",
    "secretaria", "cobranca", "contabilidade", "orcamento", "orcamentos", "pedidos", "sicoob", "cooperativa",
    "noreply", "no-reply", "naoresponda", "ouvidoria", "logistica", "expedicao", "juridico",
}
RE_EMAIL = re.compile(r"^[^@\s]+@[^@\s]+\.[a-z]{2,}$")


def digitos(v) -> str:
    return re.sub(r"\D", "", str(v or ""))


def texto(v) -> str:
    """Texto limpo (sem hífen invisível e espaços repetidos); '' para vazio/False do Bitrix."""
    if v is None or isinstance(v, bool):
        return ""
    return re.sub(r"\s+", " ", str(v).replace("\xad", "")).strip()


def comparavel(v) -> str:
    """Para comparar razão social/IE: sem acento, sem pontuação, caixa baixa."""
    t = "".join(c for c in unicodedata.normalize("NFD", texto(v)) if unicodedata.category(c) != "Mn")
    return re.sub(r"[^0-9a-z]+", "", t.casefold())


def telefone(v) -> str | None:
    """Mesma regra do trigger trg_normalizar_telefone_contact: só dígitos, sem DDI 55, 8 a 13 dígitos."""
    d = digitos(v)
    if len(d) >= 12 and d.startswith("55"):
        d = d[2:]
    return d if 8 <= len(d) <= 13 else None


def celular(norm: str) -> bool:
    return len(norm) == 11 and norm[2] == "9"


def email(v) -> str | None:
    e = texto(v).lower().strip(".;, ")
    return e if RE_EMAIL.match(e) else None


def email_generico(e: str) -> bool:
    local = re.sub(r"[\d._-]+$", "", e.split("@", 1)[0])
    return local.replace(".", "").replace("_", "") in LOCAIS_GENERICOS or local in LOCAIS_GENERICOS


def _dv(base: str, pesos: list[int]) -> str:
    r = sum(int(n) * p for n, p in zip(base, pesos)) % 11
    return "0" if r < 2 else str(11 - r)


def cnpj_valido(d: str) -> bool:
    if len(d) != 14 or d == d[0] * 14:
        return False
    p1 = [5, 4, 3, 2, 9, 8, 7, 6, 5, 4, 3, 2]
    return _dv(d[:12], p1) == d[12] and _dv(d[:13], [6] + p1) == d[13]


def cpf_valido(d: str) -> bool:
    if len(d) != 11 or d == d[0] * 11:
        return False
    return (_dv(d[:9], list(range(10, 1, -1))) == d[9]
            and _dv(d[:10], list(range(11, 1, -1))) == d[10])


def formata_cnpj(d: str) -> str:
    """Formato de 98% das linhas de companies.cnpj: 00.000.000/0000-00."""
    return f"{d[:2]}.{d[2:5]}.{d[5:8]}/{d[8:12]}-{d[12:]}"


def multicampo(item: dict, chave: str) -> list[str]:
    """Valores de PHONE/EMAIL/WEB do Bitrix (lista de {VALUE: ...})."""
    v = item.get(chave) or []
    return [texto(x.get("VALUE")) for x in v if isinstance(x, dict) and texto(x.get("VALUE"))]


def inteiro(v) -> int | None:
    if isinstance(v, list):
        v = v[0] if v else None
    d = digitos(v)
    return int(d) if d and int(d) > 0 else None


def meios_contato(c: dict) -> tuple[list[str], list[str]]:
    """(e-mails válidos, telefones normalizados) sem repetição, na ordem do Bitrix."""
    emails = list(dict.fromkeys(e for e in map(email, multicampo(c, "EMAIL")) if e))
    fones = list(dict.fromkeys(t for t in map(telefone, multicampo(c, "PHONE")) if t))
    return emails, fones


def nome_contato(c: dict) -> tuple[str, str]:
    primeiro = " ".join(x for x in (texto(c.get("NAME")), texto(c.get("SECOND_NAME"))) if x)
    return primeiro, texto(c.get("LAST_NAME"))


def classifica_contato(c: dict, *, interno: bool, apagado: bool, removido: bool) -> str:
    if interno:
        return "pessoa_interna"
    if apagado:
        return "apagado_21_03"
    if removido:
        return "removido_no_singu"
    primeiro, ultimo = nome_contato(c)
    if f"{primeiro} {ultimo}".strip().casefold() in NOMES_VAZIOS:
        return "sem_nome"
    emails, fones = meios_contato(c)
    if not emails and not fones:
        return "sem_email_e_telefone"
    if not fones and all(email_generico(e) for e in emails):
        return "so_email_generico"
    if not inteiro(c.get("COMPANY_ID")):
        return "sem_empresa"
    return "ok"


def classifica_empresa(titulo: str, cnpj_bruto: str, *, removida: bool) -> str:
    if removida:
        return "removida_no_singu"
    if texto(titulo).casefold() in NOMES_VAZIOS:
        return "sem_nome"
    if cnpj_bruto and not cnpj_valido(cnpj_bruto):
        return "cnpj_invalido"
    if not cnpj_bruto:
        return "sem_cnpj"
    return "ok"


def requisito_principal(reqs: list[dict]) -> dict | None:
    """Ativo primeiro, depois menor SORT e menor ID."""
    if not reqs:
        return None
    return sorted(reqs, key=lambda r: (texto(r.get("ACTIVE")) != "Y", inteiro(r.get("SORT")) or 0,
                                       inteiro(r.get("ID")) or 0))[0]


def cnpj_da_empresa(emp: dict, reqs: list[dict], uf_cnpj: tuple[str, ...]) -> tuple[str, str]:
    """(dígitos do CNPJ, origem). Requisito válido > qualquer requisito > campos UF do card."""
    principal = requisito_principal(reqs)
    ordem = ([principal] if principal else []) + [r for r in reqs if r is not principal]
    candidatos = [(digitos(r.get("RQ_CNPJ")), "requisito") for r in ordem]
    candidatos += [(digitos(emp.get(uf)), "campo_uf") for uf in uf_cnpj]
    candidatos = [(d, o) for d, o in candidatos if d]
    for d, o in candidatos:
        if cnpj_valido(d):
            return d, o
    return (candidatos[0] if candidatos else ("", ""))


def resolve_duplicata(candidatos: set, vinculo: dict) -> tuple[str, object]:
    """Decide o que fazer com um faltante do Bitrix diante dos registros do Singu que batem.

    candidatos: ids do Singu (ou 'novo:<id Bitrix>' criados nesta rodada) que batem.
    vinculo: id -> id Bitrix já gravado no registro (None = vazio).
    Retorna (acao, alvo): ('criar', None) | ('vincular', id) | ('duplicata_bitrix', id) | ('ambiguo', None).
    """
    if not candidatos:
        return "criar", None
    if len(candidatos) > 1:
        return "ambiguo", None
    alvo = next(iter(candidatos))
    if vinculo.get(alvo) is None and not str(alvo).startswith("novo:"):
        return "vincular", alvo
    return "duplicata_bitrix", alvo


def divergencia(atual, novo, campo: str) -> str:
    """'preenche' | 'igual' | 'divergente' para o preenchimento só-de-vazio dos requisitos."""
    if not texto(novo):
        return "sem_valor_no_bitrix"
    if not texto(atual):
        return "preenche"
    if campo == "cnpj":
        return "igual" if digitos(atual) == digitos(novo) else "divergente"
    return "igual" if comparavel(atual) == comparavel(novo) else "divergente"
