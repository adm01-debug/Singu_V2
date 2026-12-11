"""Funções puras do importador de atividades do Bitrix (crm.activity -> public.interactions).

Sem rede e sem banco: só transforma o registro do Bitrix no que vai para o Singu. Testes em
test_importar_atividades_bitrix.py.
"""
from __future__ import annotations

import datetime as dt
import html
import re
from html.parser import HTMLParser

FONTE = "bitrix24_historico"  # interactions.source_system das linhas importadas
DONO = {"1": "lead", "2": "negocio", "3": "contato", "4": "empresa"}

# TYPE_ID do Bitrix (crm.enum.activitytype): 1 reunião, 2 chamada, 3 tarefa, 4 e-mail,
# 5 atividade, 6 ação do usuário (o PROVIDER_ID diz qual). Saída: (type, channel) do Singu.
# type obedece ao CHECK interactions_type_check; channel segue o vocabulário de map_channel_to_type.
POR_TIPO = {
    "1": ("meeting", "reuniao_presencial"),
    "2": ("call", "telefone"),
    "3": ("note", "tarefa"),
    "4": ("email", "email"),
}
POR_PROVEDOR = {
    "VOXIMPLANT_CALL": ("call", "telefone"),
    "CALL_LIST": ("call", "telefone"),
    "CRM_CALL_TRACKER": ("call", "telefone"),
    "CRM_EMAIL": ("email", "email"),
    "CRM_MEETING": ("meeting", "reuniao_presencial"),
    "VISIT_TRACKER": ("meeting", "reuniao_presencial"),
    "ZOOM": ("meeting", "reuniao_online"),
    "IMOPENLINES_SESSION": ("whatsapp", "bitrix_chat"),
    "CRM_TODO": ("note", "tarefa"),
    "TASKS": ("note", "tarefa"),
    "TASKS_TASK": ("note", "tarefa"),
    "CRM_TASKS_TASK": ("note", "tarefa"),
    "CRM_WEBFORM": ("note", "formulario_site"),
    "CRM_SMS": ("note", "sms"),
}
PADRAO = ("note", "bitrix")
DURACAO_MAX = 12 * 3600  # acima disso END-START não é duração de ligação, é agenda


def tipo_canal(atv: dict) -> tuple[str, str]:
    """(type, channel) do Singu. Provedor conhecido manda; senão o TYPE_ID; senão nota."""
    prov = str(atv.get("PROVIDER_ID") or "").upper()
    if prov in POR_PROVEDOR:
        return POR_PROVEDOR[prov]
    return POR_TIPO.get(str(atv.get("TYPE_ID") or ""), PADRAO)


def direcao(atv: dict) -> tuple[str, str]:
    """(direction, initiated_by). Bitrix: 1 entrada, 2 saída, 0/vazio sem direção (tarefa, nota)."""
    return ("inbound", "them") if str(atv.get("DIRECTION")) == "1" else ("outbound", "us")


def data(txt) -> dt.datetime | None:
    """'2021-07-05T19:09:53+03:00' -> datetime com fuso. Vazio ou inválido -> None."""
    if not txt or not isinstance(txt, str):
        return None
    try:
        d = dt.datetime.fromisoformat(txt.strip())
    except ValueError:
        return None
    return d if d.tzinfo else d.replace(tzinfo=dt.timezone.utc)


def data_interacao(atv: dict) -> dt.datetime | None:
    """Quando aconteceu: START_TIME; sem ele, CREATED."""
    return data(atv.get("START_TIME")) or data(atv.get("CREATED"))


def duracao_segundos(atv: dict, tipo: str) -> int | None:
    """Só para ligação: END_TIME - START_TIME, se positivo e plausível."""
    if tipo != "call":
        return None
    ini, fim = data(atv.get("START_TIME")), data(atv.get("END_TIME"))
    if not ini or not fim:
        return None
    seg = int((fim - ini).total_seconds())
    return seg if 0 < seg <= DURACAO_MAX else None


class _Texto(HTMLParser):
    BLOCO = {"br", "p", "div", "tr", "li", "h1", "h2", "h3", "h4", "h5", "h6", "table", "blockquote", "hr"}
    IGNORA = {"script", "style", "head", "title"}

    def __init__(self):
        super().__init__(convert_charrefs=True)
        self.partes: list[str] = []
        self._ignorando = 0

    def handle_starttag(self, tag, attrs):
        if tag in self.IGNORA:
            self._ignorando += 1
        elif tag in self.BLOCO:
            self.partes.append("\n")

    def handle_endtag(self, tag):
        if tag in self.IGNORA:
            self._ignorando = max(0, self._ignorando - 1)
        elif tag in self.BLOCO:
            self.partes.append("\n")

    def handle_data(self, d):
        if not self._ignorando:
            self.partes.append(d)


_BBCODE_URL = re.compile(r"\[url=([^\]]*)\](.*?)\[/url\]", re.I | re.S)
_BBCODE_TAG = re.compile(r"\[/?(?:b|i|u|s|url|img|quote|code|color|size|font|list|\*|p|table|tr|td|th|user|left|right|center|justify|disk file id|br)(?:=[^\]]*)?\]", re.I)


def _arruma_espacos(t: str) -> str:
    t = t.replace("\r\n", "\n").replace("\r", "\n").replace("\xa0", " ").replace("​", "")
    linhas = [re.sub(r"[ \t\f\v]+", " ", ln).strip() for ln in t.split("\n")]
    t = "\n".join(linhas)
    return re.sub(r"\n{3,}", "\n\n", t).strip()


def texto_simples(descricao, tipo_descricao) -> str:
    """DESCRIPTION do Bitrix em texto simples. DESCRIPTION_TYPE: 1 texto, 2 BBCode, 3 HTML."""
    if not descricao or not isinstance(descricao, str):
        return ""
    t = descricao
    tipo = str(tipo_descricao or "1")
    if tipo == "3" or (tipo == "1" and re.search(r"<(?:br|p|div|html|body|table)\b", t, re.I)):
        p = _Texto()
        p.feed(t)
        p.close()
        t = "".join(p.partes)
    elif tipo == "2":
        t = _BBCODE_URL.sub(lambda m: m.group(2) if m.group(2).strip() == m.group(1).strip() else f"{m.group(2)} ({m.group(1)})", t)
        t = _BBCODE_TAG.sub("", t)
        t = html.unescape(t)
    return _arruma_espacos(t)


def comunicacoes(atv: dict) -> list[dict]:
    """COMMUNICATIONS reduzido a (tipo da entidade, id, canal). Sem o valor (telefone/e-mail)."""
    saida = []
    for c in atv.get("COMMUNICATIONS") or []:
        if isinstance(c, dict):
            saida.append({"entidade": DONO.get(str(c.get("ENTITY_TYPE_ID")), str(c.get("ENTITY_TYPE_ID"))),
                          "id": _int(c.get("ENTITY_ID")), "canal": c.get("TYPE")})
    return saida


def _int(v) -> int | None:
    try:
        return int(v)
    except (TypeError, ValueError):
        return None


def candidatos(atv: dict, leads: dict, negocios: dict) -> tuple[list[int], list[int]]:
    """Ids do Bitrix de contato e de empresa ligados à atividade, em ordem de confiança:
    dono direto; lead/negócio convertido (CONTACT_ID/COMPANY_ID); COMMUNICATIONS."""
    contatos, empresas = [], []

    def add(lista, v):
        v = _int(v)
        if v and v not in lista:
            lista.append(v)

    tipo, oid = str(atv.get("OWNER_TYPE_ID")), atv.get("OWNER_ID")
    if tipo == "3":
        add(contatos, oid)
    elif tipo == "4":
        add(empresas, oid)
    elif tipo in ("1", "2"):
        ref = (leads if tipo == "1" else negocios).get(_int(oid)) or {}
        add(contatos, ref.get("CONTACT_ID"))
        add(empresas, ref.get("COMPANY_ID"))
    for c in comunicacoes(atv):
        if c["entidade"] == "contato":
            add(contatos, c["id"])
        elif c["entidade"] == "empresa":
            add(empresas, c["id"])
        elif c["entidade"] in ("lead", "negocio"):
            ref = (leads if c["entidade"] == "lead" else negocios).get(c["id"]) or {}
            add(contatos, ref.get("CONTACT_ID"))
            add(empresas, ref.get("COMPANY_ID"))
    return contatos, empresas


def leads_da_atividade(atv: dict) -> list[int]:
    """Ids do Bitrix dos leads da atividade: o dono (OWNER_TYPE_ID=1) e os leads das COMMUNICATIONS."""
    ids = [_int(atv.get("OWNER_ID"))] if str(atv.get("OWNER_TYPE_ID")) == "1" else []
    ids += [c["id"] for c in comunicacoes(atv) if c["entidade"] == "lead"]
    return list(dict.fromkeys(i for i in ids if i))


def vincular(atv: dict, leads: dict, negocios: dict, contato_singu: dict, empresa_singu: dict,
             lead_singu: dict | None = None):
    """-> (contact_id, company_id, como). contato_singu: bitrix_contact_id -> (uuid, company_id);
    empresa_singu: bitrix_company_id -> uuid. Contato achado herda a empresa dele se o Bitrix
    não apontar uma empresa que exista no Singu. 'como' resume o caminho para o relatório.
    lead_singu (opcional): bitrix_lead_id -> (contact_id, company_id) do lead JÁ LIGADO no Singu
    (public.leads, empresa herdada do contato se vazia); só é usado quando o caminho do Bitrix não acha nada."""
    contatos, empresas = candidatos(atv, leads, negocios)
    cid = comp = None
    for b in contatos:
        if b in contato_singu:
            cid, comp_do_contato = contato_singu[b]
            break
    else:
        comp_do_contato = None
    for b in empresas:
        if b in empresa_singu:
            comp = empresa_singu[b]
            break
    herdou = False
    if comp is None and comp_do_contato:
        comp, herdou = comp_do_contato, True
    if cid is None and comp is None and lead_singu:
        for b in leads_da_atividade(atv):
            if b in lead_singu and any(lead_singu[b]):
                cid, comp = lead_singu[b]
                return cid, comp, "lead ligado no Singu (" + ("contato+empresa" if cid and comp else "só contato" if cid else "só empresa") + ")"
    if cid and comp:
        como = "contato+empresa (herdada do contato)" if herdou else "contato+empresa"
    elif cid:
        como = "só contato"
    elif comp:
        como = "só empresa"
    elif contatos or empresas:
        como = "órfã: contato/empresa do Bitrix não existe no Singu"
    else:
        como = "órfã: sem contato nem empresa no Bitrix"
    return cid, comp, como


def anexos(atv: dict) -> list[dict]:
    """Referência dos arquivos (sem baixar). Só o id; a URL do Bitrix traz assinatura e vence."""
    saida = []
    for f in atv.get("FILES") or []:
        if isinstance(f, dict) and f.get("id"):
            saida.append({"fonte": "bitrix24", "bitrix_file_id": _int(f["id"]), "tipo": "crm_file"})
    for w in atv.get("WEBDAV_ELEMENTS") or []:
        wid = w.get("id") if isinstance(w, dict) else w
        if _int(wid):
            saida.append({"fonte": "bitrix24", "bitrix_disk_id": _int(wid), "tipo": "disk"})
    return saida


def assunto(atv: dict, tipo: str) -> str:
    s = re.sub(r"\s+", " ", str(atv.get("SUBJECT") or "")).strip()
    return (s or {"call": "Ligação", "email": "E-mail", "meeting": "Reunião"}.get(tipo, "Atividade"))[:255]
