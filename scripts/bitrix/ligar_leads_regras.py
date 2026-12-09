"""Regras puras (sem banco, sem rede) para ligar os leads do Bitrix (public.leads) aos contatos e empresas do Singu.

Ordem de força (só preenche vínculo VAZIO; o Singu vale, o Bitrix nunca sobrescreve):
- contato: lead convertido no Bitrix (CONTACT_ID -> contacts.bitrix_contact_id, alta); e-mail -> contact_emails /
  contacts.email (alta); telefone (DDD + 8 últimos dígitos, tolera o 9º) -> contact_phones / contacts.phone/whatsapp
  (celular alta, fixo média). Telefone/e-mail em vários contatos: desempata pelo primeiro nome do lead (média).
  Contato achado por e-mail/telefone com primeiro nome diferente do lead vai para revisão.
- empresa: lead convertido (COMPANY_ID -> companies.bitrix_company_id, alta); CNPJ válido escrito no lead (alta);
  e-mail -> company_emails (alta); telefone -> company_phones (média: na Receita costuma ser o do contador);
  domínio corporativo do e-mail (média); nome da empresa normalizado, casamento único (média); empresa do contato
  achado (a confiança do contato). Várias fontes concordando = alta. Fontes que apontam empresas diferentes (sem raiz
  comum) = revisão. Domínio de sistema de cooperativa (sicoob.com.br...) não identifica a cooperativa.
Sem empresa no Singu: o lead vira candidato à Receita (CNPJ citado, telefone ou nome) na etapa de criar empresa.
Sem contato no Singu: propõe criar o contato se o lead tem nome de pessoa e telefone ou e-mail válido.
"""
from __future__ import annotations

import re
import sys
from collections import defaultdict
from dataclasses import dataclass, field
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "conversas"))
from conversas_empresas import NOSSOS_DOMINIOS, IndiceEmpresas  # noqa: E402
from conversas_texto import (achar_cnpjs, chave_tel, eh_celular, nome_de_pessoa, normalizar_br,  # noqa: E402
                             normalizar_email, sem_acento, separar_nome_perfil)

ALTA, MEDIA = "alta", "média"
# e-mail de sistema/robô (newsletter, notificação, no-reply): não identifica pessoa nem empresa cliente
RE_EMAIL_ROBO = re.compile(r"^(?:no-?reply|do-?not-?reply|nao-?responda|naoresponda|mailer|mailer-daemon|postmaster|hostmaster|"
                           r"bounce|bounces|notifica\w*|notification\w*|newsletter\w*|news|alerts?|system|suporte-?noreply|"
                           r"notice|novidades|promocao|promocoes|ofertas|daily-report|reminders?|digest|reply-[^@]*|[^@]*(?:noreply|no-reply|donotreply)[^@]*)@", re.I)
# caixa de setor (não é pessoa): serve para achar a empresa, mas sozinha não cria contato
RE_EMAIL_SETOR = re.compile(r"^(?:info|contato|contact|comercial|vendas?|sales|atendimento|sac|suporte|support|marketing|mkt|"
                            r"financeiro|compras|rh|adm|administrativo|faturamento|cobranca|fiscal|nfe|recepcao|orcamentos?|"
                            r"pedidos?|eventos|ouvidoria|relacionamento|hello|ola|oi|geral|empresa|loja)\d*@", re.I)
DOMINIOS_ROBO = ("linkedin.com", "facebookmail.com", "google.com", "amazon.com.br", "amazon.com", "microsoft.com", "intercom-mail.com",
                 "piperunmail.com.br", "wetransfer.com", "mail.anthropic.com", "registro.br", "mercadolivre.com.br",
                 "aliexpress.com", *NOSSOS_DOMINIOS)  # e-mail da própria Promo não é do lead
SEM_NOME = {"sem titulo", "sem nome", "nao informado", "nao informada", "nenhum", "nenhuma", "teste", "lead"}
ORDEM = {ALTA: 2, MEDIA: 1}


@dataclass
class Lead:
    id: str
    bitrix_id: int
    status: str
    company_id: str | None = None  # vínculo atual (só se preenche o vazio)
    contact_id: str | None = None
    nome: str | None = None
    empresa: str | None = None
    cargo: str | None = None
    emails: list[str] = field(default_factory=list)  # normalizados
    fones: list[str] = field(default_factory=list)  # DDD + número (normalizar_br)
    cnpjs: list[str] = field(default_factory=list)  # válidos, escritos no lead
    bitrix_contact_id: int | None = None
    bitrix_company_id: int | None = None
    responsavel_bitrix: int | None = None


RE_DOMINIO_DISPARO = re.compile(r"^(?:e|em|r|t|mail|mailer|mailing|news|newsletter|info|email|emails|mkt|marketing|comunicacao|"
                                r"notificacoes?|notifications?)\.[a-z0-9-]+\.")  # subdomínio de disparo em massa


def email_robo(e: str) -> bool:
    dom = e.rsplit("@", 1)[-1]
    return bool(RE_EMAIL_ROBO.match(e) or RE_DOMINIO_DISPARO.match(dom)) or any(dom == d or dom.endswith("." + d) for d in DOMINIOS_ROBO)


def montar_lead(linha: dict, bitrix: dict | None) -> Lead:
    """Linha de public.leads + lead do cache do Bitrix (multicampo PHONE/EMAIL, COMMENTS, TITLE) -> Lead."""
    b = bitrix or {}

    def multi(campo: str) -> list[str]:
        return [str(x.get("VALUE")) for x in b.get(campo) or [] if isinstance(x, dict) and x.get("VALUE")]

    emails = [e for e in (normalizar_email(x) for x in [linha.get("contato_email"), *multi("EMAIL")]) if e and not email_robo(e)]
    fones = [f for f in (normalizar_br(x) for x in [linha.get("contato_telefone"), *multi("PHONE")]) if f]
    texto = " ".join(str(x or "") for x in (b.get("TITLE"), b.get("COMPANY_TITLE"), b.get("COMMENTS"),
                                             b.get("SOURCE_DESCRIPTION"), linha.get("observacoes"), linha.get("empresa_cnpj")))

    def inteiro(v) -> int | None:
        try:
            n = int(str(v).strip())
        except (TypeError, ValueError):
            return None
        return n if n > 0 else None

    nome = (linha.get("contato_nome") or "").strip().strip("'\"") or None
    empresa = (linha.get("empresa_nome") or "").strip() or None
    cargo = (linha.get("contato_cargo") or "").strip() or None
    if empresa and sem_acento(empresa).strip(" .-") in SEM_NOME:
        empresa = None
    if nome and (e := normalizar_email(nome)):  # lead de e-mail: o "nome" é o próprio endereço
        emails += [] if email_robo(e) else [e]
        nome = None
    elif nome and not nome_de_pessoa(nome, permitir_um=True):
        # lead do WhatsApp/canal aberto: "Stefany - Sicoob Credifor", "Carol - Compras | Acme"
        p = separar_nome_perfil(re.sub(r"\s*-\s*(?:\[whatcrm\]|whatsapp api|canal aberto.*)$", "", nome, flags=re.I))
        if p["nome"]:
            nome, cargo = p["nome"], cargo or p["cargo"]
            empresa = empresa or next((x for x in p["empresas"] if not re.search(r"\?{2,}", x)), None)
    return Lead(id=linha["id"], bitrix_id=linha["bitrix_lead_id"], status=linha.get("status") or "",
                company_id=linha.get("company_id"), contact_id=linha.get("contact_id"),
                nome=nome, empresa=empresa, cargo=cargo, emails=list(dict.fromkeys(emails)),
                fones=list(dict.fromkeys(fones)), cnpjs=achar_cnpjs(texto),
                bitrix_contact_id=inteiro(b.get("CONTACT_ID")), bitrix_company_id=inteiro(b.get("COMPANY_ID")),
                responsavel_bitrix=inteiro(b.get("ASSIGNED_BY_ID")))


@dataclass
class Referencia:
    """Índices do Singu (só contatos/empresas vivos)."""
    empresas: IndiceEmpresas
    contatos: dict[str, dict]  # id -> {nome, company_id}
    contato_por_bitrix: dict[str, str]
    contato_por_email: dict[str, set]
    contato_por_tel: dict[str, set]  # chave_tel -> ids
    empresa_por_email: dict[str, set]
    empresa_por_tel: dict[str, set]

    @classmethod
    def de_singu(cls, s: dict, fones_empresa: list[tuple[str, str]]) -> Referencia:
        """s = gravar_conversas.carregar_singu(conn); fones_empresa = [(company_id, numero)]."""
        ind = IndiceEmpresas(s["empresas"], s["emails_empresa"], s["cidades"])
        por_email, por_tel = defaultdict(set), defaultdict(set)
        for cid, e in s["emails_empresa"]:
            if (e := normalizar_email(e)) and cid in ind.emp:
                por_email[e].add(cid)
        for cid, n in fones_empresa:
            if (k := chave_tel(n)) and cid in ind.emp:
                por_tel[k].add(cid)
        return cls(ind, s["contatos"], s["contato_por_bitrix"], s["contato_por_email"], s["contato_por_tel"], por_email, por_tel)


@dataclass
class Vinculo:
    contact_id: str | None = None
    contato_fonte: str | None = None
    contato_conf: str | None = None
    company_id: str | None = None
    empresa_fonte: str | None = None
    empresa_conf: str | None = None
    revisao: list[str] = field(default_factory=list)
    prova: list[str] = field(default_factory=list)  # o que casou (texto curto, só para a amostra local)


def primeiro_nome(t: str | None) -> str | None:
    p = re.findall(r"[a-z]{2,}", sem_acento(t or ""))
    return p[0] if p else None


def _decidir(achados: list[tuple[str, str, set]], raiz=None) -> tuple[str | None, str | None, str | None, str | None]:
    """achados [(fonte, confiança, ids)] em ordem de força -> (id, fontes, confiança, motivo_revisao).
    Fonte com vários ids não decide sozinha; ids diferentes entre fontes = revisão (a não ser que dividam a raiz)."""
    unicos = [(f, c, next(iter(ids))) for f, c, ids in achados if len(ids) == 1]
    if not unicos:
        varios = [f for f, _, ids in achados if len(ids) > 1]
        return (None, None, None, f"{'/'.join(dict.fromkeys(varios))} em vários registros") if varios else (None, None, None, None)
    alvos = {i for _, _, i in unicos}
    if len(alvos) > 1:
        raizes = {raiz(i) for i in alvos} if raiz else alvos
        if len(raizes) > 1:
            return None, None, None, "fontes apontam registros diferentes"
        alvos = {unicos[0][2]}  # mesma raiz: fica o da fonte mais forte
    alvo = next(iter(alvos))
    fontes = [f for f, _, i in unicos if i == alvo or (raiz and raiz(i) == raiz(alvo))]
    conf = max((c for f, c, i in unicos if f in fontes), key=ORDEM.get)
    if len(set(fontes)) >= 2:
        conf = ALTA
    return alvo, "+".join(dict.fromkeys(fontes)), conf, None


def achar_contato(lead: Lead, ref: Referencia) -> tuple[str | None, str | None, str | None, str | None, str]:
    """-> (contact_id, fontes, confiança, motivo_revisao, prova)."""
    achados, prova = [], ""
    if lead.bitrix_contact_id and (c := ref.contato_por_bitrix.get(str(lead.bitrix_contact_id))):
        achados.append(("bitrix_convertido", ALTA, {c}))
    for e in lead.emails:
        if ids := ref.contato_por_email.get(e):
            achados.append(("email", ALTA, set(ids)))
            prova = prova or f"e-mail {e}"
    for f in lead.fones:
        if ids := ref.contato_por_tel.get(chave_tel(f)):
            achados.append(("telefone", ALTA if eh_celular(f) else MEDIA, set(ids)))
            prova = prova or f"telefone {f}"
    pn = primeiro_nome(nome_de_pessoa(lead.nome, permitir_um=True))  # só nome de pessoa ("Compras Acme" não compara)
    # desempate pelo primeiro nome quando o telefone/e-mail está em vários contatos
    ajustados = []
    for f, c, ids in achados:
        if len(ids) > 1 and pn:
            mesmo = {i for i in ids if primeiro_nome((ref.contatos.get(i) or {}).get("nome")) == pn}
            if len(mesmo) == 1:
                ajustados.append((f + "+nome", MEDIA, mesmo))
                continue
        ajustados.append((f, c, ids))
    cid, fontes, conf, motivo = _decidir(ajustados)
    if motivo:
        return None, None, None, f"contato: {motivo}", prova
    if cid and fontes and not fontes.startswith("bitrix") and pn:
        nome_c = primeiro_nome((ref.contatos.get(cid) or {}).get("nome"))
        if nome_c and nome_c != pn:
            return None, None, None, "contato: primeiro nome diferente do lead", prova
    return cid, fontes, conf, None, prova


def achar_empresa(lead: Lead, ref: Referencia, contato: tuple[str | None, str | None]) -> tuple[str | None, str | None, str | None, str | None, str]:
    """contato = (contact_id achado ou já ligado, confiança). -> (company_id, fontes, confiança, motivo_revisao, prova)."""
    ind, achados, prova = ref.empresas, [], ""
    if lead.bitrix_company_id and (c := ind.por_bitrix_id(str(lead.bitrix_company_id))):
        achados.append(("bitrix_convertido", ALTA, {c}))
    for cn in lead.cnpjs:
        if (c := ind.por_cnpj_txt(cn))[0]:
            achados.append(("cnpj", ALTA, {c[0]}))
            prova = prova or f"CNPJ {cn}"
    for e in lead.emails:
        if ids := ref.empresa_por_email.get(e):
            achados.append(("email", ALTA, set(ids)))
            prova = prova or f"e-mail {e}"
    for f in lead.fones:
        if ids := ref.empresa_por_tel.get(chave_tel(f)):
            achados.append(("telefone", MEDIA, set(ids)))
            prova = prova or f"telefone {f}"
    cid_contato, conf_contato = contato
    if cid_contato and (emp := (ref.contatos.get(cid_contato) or {}).get("company_id")) and emp in ind.emp:
        achados.append(("empresa_do_contato", conf_contato or MEDIA, {emp}))
    ambiguo = False
    for e in lead.emails:
        c, q = ind.por_dominio_txt(e)
        if c and q in ("exata", "raiz"):
            achados.append(("dominio", MEDIA, {c}))
            prova = prova or f"domínio {e.split('@')[-1]}"
            break
        ambiguo |= q == "ambigua"
    if lead.empresa:
        c, q = ind.casar_nome(lead.empresa)
        if c and q in ("exata", "raiz"):
            achados.append(("nome", MEDIA, {c}))
            prova = prova or f"nome '{lead.empresa}'"
        ambiguo |= q == "ambigua"
    comp, fontes, conf, motivo = _decidir(achados, raiz=ind.raiz)
    if motivo:
        return None, None, None, f"empresa: {motivo}", prova
    if comp is None and ambiguo:
        return None, None, None, "empresa: nome/domínio casa com várias empresas", prova
    return comp, fontes, conf, None, prova


def vincular(lead: Lead, ref: Referencia) -> Vinculo:
    v = Vinculo()
    cid, conf_c = lead.contact_id, None
    if not lead.contact_id:
        cid, fontes, conf_c, motivo, prova = achar_contato(lead, ref)
        if motivo:
            v.revisao.append(motivo)
        elif cid:
            v.contact_id, v.contato_fonte, v.contato_conf = cid, fontes, conf_c
            v.prova.append(prova or "lead convertido no Bitrix")
    if not lead.company_id:
        comp, fontes, conf, motivo, prova = achar_empresa(lead, ref, (cid, conf_c or ALTA))
        if motivo:
            v.revisao.append(motivo)
        elif comp:
            v.company_id, v.empresa_fonte, v.empresa_conf = comp, fontes, conf
            v.prova.append(prova or ("empresa do contato" if "contato" in fontes else "lead convertido no Bitrix"))
    return v


def nome_para_contato(lead: Lead) -> str | None:
    """Nome de pessoa do lead (aceita só o primeiro nome) ou None."""
    return nome_de_pessoa(lead.nome, permitir_um=True)


def pode_criar_contato(lead: Lead) -> bool:
    """Nome de pessoa + telefone, ou + e-mail pessoal: não é caixa de setor (info@, vendas@...) e o endereço tem uma parte
    do nome ('bruna.santos@' para 'Bruna Otoni'); assim remetente de marketing ('Kalunga' kommerce@) não vira contato."""
    nome = nome_para_contato(lead)
    if not nome:
        return False
    partes = [p for p in re.findall(r"[a-z]{3,}", sem_acento(nome)) if p not in ("das", "dos")]
    return bool(lead.fones) or any(not RE_EMAIL_SETOR.match(e) and any(p in sem_acento(e.split("@")[0]) for p in partes)
                                   for e in lead.emails)


def chave_contato(lead: Lead) -> str | None:
    """Chave de deduplicação do contato a criar: primeiro telefone (tel:DDD+8) senão primeiro e-mail."""
    if lead.fones:
        return f"tel:{chave_tel(lead.fones[0])}"
    return f"email:{lead.emails[0]}" if lead.emails else None
