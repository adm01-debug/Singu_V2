"""Regras puras (sem banco, sem rede) da etapa de IA do ligar-leads: monta o texto que a IA lê de cada lead sem vínculo
e decide, a partir do que a IA extraiu, a empresa do Singu (ou o CNPJ a criar pela Receita).

Lições da conferência de 09/12 (obrigatórias):
- nome sozinho não liga: nome genérico/placeholder ('Untitled', 'line #34', 'Teste') nunca casa; nome com casamento
  ÚNICO no Singu só liga com uma 2ª pista concordando (cidade/UF, domínio, telefone, DDD);
- o que a IA devolve só vale se estiver ESCRITO no texto do lead (CNPJ, domínio e nome conferidos aqui, sem IA);
- e-mail de sistema (mailtrack, newsletter, alerts, suporte@, noreply) não identifica pessoa nem empresa;
- empresa nova SÓ por CNPJ (nunca só por nome); CNPJ que aparece em muitos leads (assinatura da Promo, plataforma) não vale.
"""
from __future__ import annotations

import re
import sys
from dataclasses import dataclass, field
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "conversas"))
import empresas_novas as E  # noqa: E402
from conversas_empresas import NOSSOS_DOMINIOS, dominio_util, norm_empresa  # noqa: E402
from conversas_texto import (achar_cnpjs, chave_tel, dominio, html_para_texto, nome_de_pessoa, sem_acento,  # noqa: E402
                             separar_citacao, tirar_rodape_legal)

import atividades_bitrix_mapa as M  # noqa: E402
import ligar_leads_regras as R  # noqa: E402

LIM_ATV, LIM_COMENT, LIM_TOTAL, MAX_ATV = 600, 800, 4500, 6
CATEGORIAS = ["cliente", "fornecedor", "transportadora", "concorrente", "spam", "interno", "indefinido"]
SEM_EMPRESA = {"spam", "concorrente", "interno"}  # a IA disse que não é lead de cliente: não liga nem cria
PAPEL_REVISAR = {"fornecedor", "transportadora"}  # lead tende a ser cliente: papel diferente vai para a revisão
CNPJ_REPETIDO = 10  # mesmo CNPJ extraído em tantos leads ou mais: assinatura da Promo/plataforma, não liga
RE_PLACEHOLDER = re.compile(r"^(?:untitled|sem titulo|sem nome|line|linha|lead|leads|teste?s?|test|empresa|company|cliente|"
                            r"particular|pessoa fisica|pf|nao tem|n a|na|null|none|x+|\W*)(?:\s*#?\s*\d+)?$")

INSTRUCAO = (
    "Você recebe os dados de um lead do CRM (Bitrix) da Promo Brindes, empresa de brindes corporativos (também Brindes "
    "Web e Brasil Marcas), e trechos curtos das atividades desse lead (e-mails recebidos, formulários do site, conversas, "
    "ligações, assuntos de e-mails enviados). Diga, SÓ com base nesses dados, de qual empresa cliente é o lead e quem é "
    "a pessoa. Nunca invente nem deduza: campo que os dados não dizem fica vazio.\n"
    "Campos:\n"
    "- empresa: nome da empresa ONDE A PESSOA DO LEAD TRABALHA, como está escrito nos dados (campo empresa, assinatura "
    "de e-mail, formulário, título). Nunca a Promo Brindes, Brindes Web ou Brasil Marcas; nunca o Bitrix nem plataformas "
    "(Gmail, Outlook, LinkedIn, WhatsApp, Mailtrack, Google, Mercado Livre). Nome genérico, de teste ou automático "
    "('Untitled', 'Sem título', 'Lead #34', 'line #2', 'Teste', 'Empresa', 'Particular') não é empresa: deixe vazio. "
    "Se for cooperativa (Sicoob, Sicredi, Unicred, Cresol...), escreva o nome da cooperativa e, se aparecer, o número "
    "ou a cidade do posto (PA).\n"
    "- cnpj: só se estiver escrito nos dados e for da empresa do lead (não o da Promo nem de um fornecedor citado). "
    "Só os 14 dígitos.\n"
    "- dominio: domínio do e-mail corporativo da pessoa ou do site da empresa do lead (ex.: acme.com.br), como aparece "
    "nos dados. Vazio para e-mail gratuito (gmail, hotmail, outlook, yahoo, bol, uol...) ou de sistema/robô.\n"
    "- cidade e uf (sigla): da empresa ou da pessoa, se aparecerem.\n"
    "- pessoa_nome e pessoa_cargo: da pessoa do lead (o cliente), nunca do vendedor da Promo.\n"
    "- pessoa_fisica: true se o lead é claramente uma pessoa comprando para si, sem empresa.\n"
    "- categoria: 'cliente' (pessoa ou empresa que compraria brindes), 'fornecedor' (oferece produto ou serviço à "
    "Promo), 'transportadora', 'concorrente' (outra empresa de brindes oferecendo a mesma coisa), 'spam' (marketing, "
    "newsletter, robô, notificação automática, golpe, mensagem em massa), 'interno' (teste ou alguém da própria Promo), "
    "'indefinido' (dados insuficientes).\n"
    "- prova: trecho curto copiado dos dados que sustenta a empresa ou a categoria (até 120 caracteres).\n"
    "- confianca: 'alta' (empresa escrita de forma inequívoca: CNPJ, assinatura, campo empresa coerente com o e-mail), "
    "'media' (escrita, mas sem confirmação), 'baixa' (indício fraco), 'nenhuma' (não há empresa nos dados).")

ESQUEMA = {"type": "object", "additionalProperties": False,
           "required": ["empresa", "cnpj", "dominio", "cidade", "uf", "pessoa_nome", "pessoa_cargo", "pessoa_fisica",
                        "categoria", "prova", "confianca"],
           "properties": {"empresa": {"type": "string"}, "cnpj": {"type": "string"}, "dominio": {"type": "string"},
                          "cidade": {"type": "string"}, "uf": {"type": "string"}, "pessoa_nome": {"type": "string"},
                          "pessoa_cargo": {"type": "string"}, "pessoa_fisica": {"type": "boolean"},
                          "categoria": {"type": "string", "enum": CATEGORIAS}, "prova": {"type": "string"},
                          "confianca": {"type": "string", "enum": ["alta", "media", "baixa", "nenhuma"]}}}

DDD_UF = {**dict.fromkeys(range(11, 20), "SP"), 21: "RJ", 22: "RJ", 24: "RJ", 27: "ES", 28: "ES",
          **dict.fromkeys(range(31, 36), "MG"), 37: "MG", 38: "MG", **dict.fromkeys(range(41, 47), "PR"),
          47: "SC", 48: "SC", 49: "SC", 51: "RS", 53: "RS", 54: "RS", 55: "RS", 61: "DF", 62: "GO", 64: "GO", 63: "TO",
          65: "MT", 66: "MT", 67: "MS", 68: "AC", 69: "RO", 71: "BA", 73: "BA", 74: "BA", 75: "BA", 77: "BA", 79: "SE",
          81: "PE", 87: "PE", 82: "AL", 83: "PB", 84: "RN", 85: "CE", 88: "CE", 86: "PI", 89: "PI", 91: "PA", 93: "PA",
          94: "PA", 92: "AM", 97: "AM", 95: "RR", 96: "AP", 98: "MA", 99: "MA"}
UFS = set(DDD_UF.values())
# remetentes de sistema/marketing que a conferência de 09/12 achou como "contato" (lixo): não identificam empresa nem pessoa
DOMINIOS_SISTEMA = ("mailtrack.io", "mailchimp.com", "mcsv.net", "sendgrid.net", "sendgrid.com", "amazonses.com", "mandrillapp.com",
                    "rdstation.com.br", "rdstationmail.com.br", "hubspot.com", "hs-email.net", "zendesk.com", "freshdesk.com",
                    "bitrix24.com", "bitrix24.com.br", "bitrix24.site", "mailgun.org", "sparkpostmail.com", "getresponse.com",
                    "activecampaign.com", "emkt.com.br", "leadlovers.com", "notion.so", "slack.com", "zoom.us", "calendly.com",
                    "docusign.net", "clicksign.com", "serasa.com.br", "boavistaservicos.com.br", "github.com", "atlassian.net")


def email_sistema(e: str) -> bool:
    dom = (e or "").rsplit("@", 1)[-1].lower()
    return R.email_robo(e) or any(dom == d or dom.endswith("." + d) for d in DOMINIOS_SISTEMA) or \
        bool(re.match(r"^(?:suporte|support|alerts?|alertas?|avisos?|atendimento-?auto|robo|bot)\d*@", e or "", re.I))


def _corta(t: str, lim: int) -> str:
    """Começo + fim (a assinatura do e-mail fica no fim da parte nova)."""
    t = re.sub(r"[ \t]+", " ", re.sub(r"\n\s*\n+", "\n", t or "")).strip()
    return t if len(t) <= lim else t[: lim // 3].rstrip() + " … " + t[-(lim - lim // 3 - 3):].lstrip()


def trecho_atividade(atv: dict) -> tuple[int, str] | None:
    """Atividade -> (prioridade, texto curto) ou None. E-mail recebido: só a parte nova (sem citação/rodapé legal);
    e-mail enviado pela Promo: só o assunto (o corpo tem a assinatura do vendedor). Menor prioridade = vem antes."""
    tipo, _ = M.tipo_canal(atv)
    entrada = str(atv.get("DIRECTION")) == "1"
    quando = str(atv.get("CREATED") or atv.get("START_TIME") or "")[:10]
    assunto = re.sub(r"\s+", " ", str(atv.get("SUBJECT") or "")).strip()[:150]
    desc = atv.get("DESCRIPTION") or ""
    if tipo == "email" and not entrada:
        return (3, f"[e-mail enviado pela Promo {quando}] assunto: {assunto}") if assunto else None
    if tipo == "email":
        corpo = html_para_texto(desc) if str(atv.get("DESCRIPTION_TYPE")) == "3" else M.texto_simples(desc, atv.get("DESCRIPTION_TYPE"))
        corpo = tirar_rodape_legal(separar_citacao(corpo)[0])
        return 0, _corta(f"[e-mail recebido {quando}] assunto: {assunto}\n{corpo}", LIM_ATV)
    corpo = M.texto_simples(desc, atv.get("DESCRIPTION_TYPE"))
    if not corpo and not assunto:
        return None
    rot = {"note": "nota/formulário", "whatsapp": "conversa", "call": "ligação", "meeting": "reunião"}.get(tipo, tipo)
    return (1 if entrada or tipo in ("note", "whatsapp") else 2), _corta(f"[{rot} {quando}] {assunto}\n{corpo}", LIM_ATV)


def texto_lead(b: dict, linha: dict, atvs: list[dict]) -> tuple[str, bool]:
    """Lead do Bitrix + linha de public.leads + atividades -> (texto para a IA, tem sinal). 'Sem sinal' = nada além de
    nome/telefone (a IA não teria de onde tirar a empresa): não vai para a IA."""
    def multi(campo):
        return [str(x.get("VALUE")) for x in b.get(campo) or [] if isinstance(x, dict) and x.get("VALUE")]
    nome = " ".join(x for x in (b.get("NAME"), b.get("SECOND_NAME"), b.get("LAST_NAME")) if x) or linha.get("contato_nome") or ""
    emails = list(dict.fromkeys(e for e in [linha.get("contato_email"), *multi("EMAIL")] if e))
    fones = list(dict.fromkeys(f for f in [linha.get("contato_telefone"), *multi("PHONE")] if f))
    coment = _corta(M.texto_simples(b.get("COMMENTS"), "3"), LIM_COMENT)
    empresa = b.get("COMPANY_TITLE") or linha.get("empresa_nome") or ""
    campos = [("título", b.get("TITLE")), ("nome", nome), ("empresa (campo)", empresa), ("cargo", b.get("POST") or linha.get("contato_cargo")),
              ("e-mails", ", ".join(emails)), ("telefones", ", ".join(fones)),
              ("cidade/UF", " / ".join(x for x in (b.get("ADDRESS_CITY"), b.get("ADDRESS_PROVINCE")) if x)),
              ("origem", " | ".join(x for x in (b.get("SOURCE_ID"), b.get("SOURCE_DESCRIPTION")) if x)),
              ("UTM", " | ".join(x for x in (b.get("UTM_SOURCE"), b.get("UTM_MEDIUM"), b.get("UTM_CAMPAIGN")) if x)),
              ("CNPJ (campo)", linha.get("empresa_cnpj")), ("comentários", coment)]
    partes = [f"{k}: {v}" for k, v in campos if v and str(v).strip()]
    trechos = sorted((t for t in map(trecho_atividade, atvs) if t), key=lambda x: x[0])[:MAX_ATV]
    texto = "<lead>\n" + "\n".join(partes) + "\n</lead>"
    if trechos:
        texto += "\n<atividades>\n" + "\n---\n".join(t for _, t in trechos) + "\n</atividades>"
    titulo = sem_acento(str(b.get("TITLE") or ""))
    titulo_util = bool(titulo) and not re.fullmatch(r"(?:lead|novo lead|negocio)?\s*#?\s*\d*", titulo.strip()) \
        and sem_acento(nome) not in titulo
    sinal = bool(empresa.strip() or emails or len(coment) >= 15 or trechos or b.get("SOURCE_DESCRIPTION") or titulo_util
                 or linha.get("empresa_cnpj"))
    return texto[:LIM_TOTAL], sinal


# ── conferência do que a IA devolveu (só vale o que está escrito no texto do lead) ──────────────────────────────────
def norm_txt(t: str) -> str:
    return " " + norm_empresa(t) + " "


def cnpj_citado(resp: dict, texto: str, proprios: set[str]) -> str | None:
    d = re.sub(r"\D", "", resp.get("cnpj") or "")
    if len(d) != 14 or d not in achar_cnpjs(texto) or d in proprios or d[:8] in {p[:8] for p in proprios}:
        return None
    return d


def dominio_citado(resp: dict, texto: str) -> str | None:
    d = dominio_util(dominio(resp.get("dominio") or ""))
    if not d or d in NOSSOS_DOMINIOS or email_sistema(f"x@{d}") or d not in texto.lower():
        return None
    return d


def nome_valido(empresa: str | None, texto_norm: str, pessoa: str | None) -> str | None:
    """Nome de empresa utilizável: não é placeholder/genérico/a Promo, não é o nome da pessoa e está escrito no texto."""
    ch = E.chave_grupo(empresa)
    if not ch or RE_PLACEHOLDER.match(ch) or ch in E.GENERICOS or any(p in ch for p in E.PROPRIAS) or len(ch) < 3:
        return None
    if ch.replace(" ", "").isdigit() or (pessoa and ch == norm_empresa(pessoa)) or nome_de_pessoa(empresa) == empresa:
        return None
    if f" {ch} " not in texto_norm and not all(f" {t} " in texto_norm for t in ch.split()):
        return None
    return ch


@dataclass
class Ctx:
    """Referência do Singu para a etapa de IA."""
    ref: R.Referencia
    local: dict[str, tuple[str | None, str | None]]  # company_id -> (cidade normalizada, UF)
    por_cnpj: dict[str, list]  # cnpj -> [(id, viva)]
    por_raiz: dict[str, list]  # raiz viva -> [ids]
    proprios: set[str] = field(default_factory=set)  # CNPJs da Promo (e repetidos demais)
    excluir: set[str] = field(default_factory=set)  # company_ids da Promo


@dataclass
class Decisao:
    company_id: str | None = None
    cnpj_novo: str | None = None
    fonte: str | None = None
    conf: str | None = None
    revisao: str | None = None
    prova: str = ""


def segunda_pista(cid: str, resp: dict, lead: R.Lead, bx: dict, dom: str | None, ctx: Ctx) -> list[str]:
    """Pistas independentes do nome que concordam com a empresa candidata."""
    cidade, uf = ctx.local.get(cid, (None, None))
    pistas = []
    cidades = {norm_empresa(x) for x in (resp.get("cidade"), bx.get("ADDRESS_CITY")) if x}
    if cidade and cidade in cidades:
        pistas.append("cidade")
    ufs = {str(x).strip().upper() for x in (resp.get("uf"), bx.get("ADDRESS_PROVINCE")) if x and str(x).strip().upper() in UFS}
    if uf and uf in ufs:
        pistas.append("uf")
    elif uf and uf in {DDD_UF.get(int(f[:2])) for f in lead.fones}:
        pistas.append("ddd")
    if dom and cid in ctx.ref.empresas.por_dominio.get(dom, set()):
        pistas.append("dominio")
    if any(cid in ctx.ref.empresa_por_tel.get(chave_tel(f), set()) for f in lead.fones):
        pistas.append("telefone")
    return pistas


def decidir(resp: dict, lead: R.Lead, bx: dict, texto: str, ctx: Ctx) -> Decisao:
    """Resposta da IA + lead -> empresa do Singu, CNPJ a criar ou revisão. Usa R._decidir: fontes concordando = alta,
    fontes apontando empresas diferentes (sem raiz comum) = revisão."""
    cat = resp.get("categoria") or "indefinido"
    if cat in SEM_EMPRESA:
        return Decisao(revisao=None, fonte=f"ia_{cat}")
    ind, tnorm = ctx.ref.empresas, norm_txt(texto)
    cnpj, dom = cnpj_citado(resp, texto, ctx.proprios), dominio_citado(resp, texto)
    nome = nome_valido(resp.get("empresa"), tnorm, resp.get("pessoa_nome") or lead.nome)
    achados, prova, novo = [], "", None
    if cnpj:
        vivas = [c for c, viva in ctx.por_cnpj.get(cnpj, []) if viva and c not in ctx.excluir]
        if ctx.por_cnpj.get(cnpj) and not vivas:
            return Decisao(revisao="IA: CNPJ de empresa excluída no Singu (não recria)", prova=f"CNPJ {cnpj}")
        raiz = [c for c in ctx.por_raiz.get(cnpj[:8], []) if c not in ctx.excluir]
        if vivas:
            achados.append(("ia_cnpj", R.ALTA, set(vivas)))
        elif len(raiz) == 1:
            achados.append(("ia_cnpj_raiz", R.MEDIA, set(raiz)))
        elif len(raiz) > 1:
            return Decisao(revisao="IA: raiz do CNPJ em várias empresas do Singu", prova=f"CNPJ {cnpj}")
        else:
            novo = cnpj
        prova = f"CNPJ {cnpj}"
    if dom:
        c, q = ind.por_dominio_txt(f"x@{dom}")
        if c and q in ("exata", "raiz") and c not in ctx.excluir:
            achados.append(("ia_dominio", R.MEDIA, {c}))
            prova = prova or f"domínio {dom}"
    conf_ia = resp.get("confianca")
    if nome and conf_ia in ("alta", "media"):
        c, q = ind.casar_nome(resp.get("empresa"))
        if c and q in ("exata", "raiz") and c not in ctx.excluir:
            pistas = segunda_pista(c, resp, lead, bx, dom, ctx)
            if pistas:
                achados.append(("ia_nome+" + "+".join(pistas), R.ALTA if {"dominio", "telefone"} & set(pistas) else R.MEDIA, {c}))
                prova = prova or f"nome '{resp.get('empresa')}' + {'/'.join(pistas)}"
            elif not achados and not novo:
                return Decisao(revisao="IA: nome casa com 1 empresa do Singu, sem 2ª pista (cidade/UF/domínio/telefone/DDD)",
                               prova=f"nome '{resp.get('empresa')}'")
        elif q == "ambigua" and not achados and not novo:
            return Decisao(revisao="IA: nome casa com várias empresas do Singu", prova=f"nome '{resp.get('empresa')}'")
    comp, fontes, conf, motivo = R._decidir(achados, raiz=ind.raiz)
    if motivo:
        return Decisao(revisao=f"IA: {motivo}", prova=prova)
    if comp and novo:  # CNPJ novo + outra fonte apontando empresa existente: não cria nem liga sem conferir
        return Decisao(revisao="IA: CNPJ citado não está no Singu, mas domínio/nome apontam outra empresa", prova=prova)
    if (comp or novo) and cat in PAPEL_REVISAR:
        return Decisao(revisao=f"IA: lead classificado como {cat}", prova=prova)
    if comp:
        return Decisao(company_id=comp, fonte=fontes, conf=conf, prova=prova)
    if novo:
        return Decisao(cnpj_novo=novo, fonte="ia_cnpj_receita", conf=R.ALTA if conf_ia == "alta" else R.MEDIA, prova=prova)
    return Decisao()


def repetidos(cnpjs_por_lead: dict[str, str]) -> set[str]:
    """CNPJs extraídos em CNPJ_REPETIDO leads ou mais (assinatura da Promo, plataforma de e-mail...)."""
    from collections import Counter  # noqa: PLC0415
    return {c for c, n in Counter(cnpjs_por_lead.values()).items() if n >= CNPJ_REPETIDO}


def nome_confere_receita(empresa: str | None, receita: dict) -> str | None:
    """CNPJ novo: o nome que a IA leu tem de bater com a razão social ou o fantasia da Receita (exato/contido).
    Sem nome da IA, aceita (o CNPJ está escrito no lead)."""
    ch = E.chave_grupo(empresa)
    if not ch:
        return "sem_nome"
    return E.contem(ch, receita.get("razao_social"), receita.get("nome_fantasia"))


def pode_criar_contato(lead: R.Lead) -> bool:
    """Regra do dono: contato novo só com nome de pessoa e telefone válido, ou e-mail corporativo (não gratuito, não de
    sistema, não caixa de setor) que tenha parte do nome da pessoa."""
    nome = R.nome_para_contato(lead)
    if not nome:
        return False
    if lead.fones:
        return True
    partes = [p for p in re.findall(r"[a-z]{3,}", sem_acento(nome)) if p not in ("das", "dos")]
    return any(dominio_util(dominio(e)) and not email_sistema(e) and not R.RE_EMAIL_SETOR.match(e)
               and any(p in sem_acento(e.split("@")[0]) for p in partes) for e in lead.emails)
