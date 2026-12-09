"""Casamento de texto/domínio/CNPJ com public.companies do Singu (sem banco: recebe as linhas prontas).

Qualidade do casamento: 'exata' (uma empresa só), 'raiz' (várias da mesma rede/singular -> a raiz),
'ambigua' (várias sem raiz comum: não aponta empresa). Só 'exata' conta como evidência forte.
Cooperativas: o domínio do sistema (sicoob.com.br, sicredi.com.br...) não identifica a cooperativa;
vale o número da cooperativa, o nome da singular, o site sicoob.com.br/web/<singular> e, dentro da
singular, o número ou a cidade do PA.
"""
from __future__ import annotations

import re
from collections import defaultdict

from conversas_texto import CARGOS, cnpj_valido, dominio, sem_acento

DOMINIOS_GRATIS = {
    "gmail.com", "googlemail.com", "hotmail.com", "hotmail.com.br", "outlook.com", "outlook.com.br", "live.com",
    "live.com.br", "msn.com", "yahoo.com", "yahoo.com.br", "ymail.com", "bol.com.br", "uol.com.br", "terra.com.br",
    "ig.com.br", "globo.com", "globomail.com", "icloud.com", "me.com", "mac.com", "aol.com", "protonmail.com",
    "proton.me", "zipmail.com.br", "r7.com", "oi.com.br", "superig.com.br", "pop.com.br", "gmx.com", "mail.com",
    "yandex.com", "zoho.com", "tutanota.com", "brturbo.com.br", "click21.com.br", "estadao.com.br", "veloxmail.com.br",
}
DOMINIOS_PLATAFORMA = {
    "facebook.com", "instagram.com", "wa.me", "whatsapp.com", "api.whatsapp.com", "linktr.ee", "google.com",
    "sites.google.com", "wixsite.com", "wix.com", "blogspot.com", "negocio.site", "business.site", "youtube.com",
    "linkedin.com", "twitter.com", "x.com", "tiktok.com", "mercadolivre.com.br", "shopee.com.br", "gov.br",
    "jus.br", "com.br", "net.br", "org.br", "bit.ly", "goo.gl", "maps.google.com", "canva.site", "lojaintegrada.com.br",
    "nuvemshop.com.br", "mailchimp.com", "mailsuite.com", "hubspot.com", "rdstation.com.br", "outlook.office365.com",
}
SISTEMAS_COOP = {"sicoob": "sicoob.com.br", "sicredi": "sicredi.com.br", "unicred": "unicred.com.br",
                 "cresol": "cresol.com.br", "ailos": "ailos.coop.br", "uniprime": "uniprime.com.br", "unimed": "unimed.coop.br"}
CHAVES_GENERICAS = {"centro", "sul", "norte", "leste", "oeste", "nordeste", "sudeste", "noroeste", "sudoeste",
                    "vale", "serra", "litoral", "rio", "campo", "uni", "mais", "nacional", "brasil", "agro", "rural",
                    "acre", "alagoas", "amapa", "amazonas", "bahia", "ceara", "distrito federal", "espirito santo", "goias",
                    "maranhao", "mato grosso", "mato grosso do sul", "minas gerais", "minas", "para", "paraiba", "parana",
                    "pernambuco", "piaui", "rio de janeiro", "rio grande do norte", "rio grande do sul", "rondonia",
                    "roraima", "santa catarina", "sao paulo", "sergipe", "tocantins", "paulista", "mineira", "gaucha"}
NOSSOS_DOMINIOS = {"promobrindes.com.br", "brindesweb.com.br"}
SUFIXOS = r"\b(?:ltda|me|eireli|s\s?a|sa|epp|mei|cia|s/a)\b"
RE_PA = re.compile(r"\b(?:pa|pac|posto|ponto de atendimento|agencia|ag|unidade|ua)\.?\s*(?:n[o.]?\s*)?0*(\d{1,3})\b")
RE_PA_NOME = re.compile(r"\|\s*pa\s+(.+?)/[a-z]{2}\s*-\s*\d+\s*$")


def norm_empresa(t: str | None) -> str:
    t = sem_acento(t)
    t = re.sub(r"[^a-z0-9 ]", " ", t)
    t = re.sub(SUFIXOS, " ", t)
    return re.sub(r"\s+", " ", t).strip()


def sem_cidade_numero(nome: str | None) -> str:
    """'Unimed X - Valença/rj' -> 'Unimed X'; 'Sicoob Y - 4208' -> 'Sicoob Y'."""
    t = re.sub(r"\s*[-–]\s*[^-–]+/[A-Za-z]{2}\s*$", "", nome or "")
    return re.sub(r"\s*[-–]\s*\d{3,4}\s*$", "", t)


def dominio_util(d: str | None) -> str | None:
    if not d or d in DOMINIOS_GRATIS or d in DOMINIOS_PLATAFORMA or d in NOSSOS_DOMINIOS:
        return None
    return d


class IndiceEmpresas:
    def __init__(self, empresas: list[dict], emails: list[tuple[str, str]] = (), cidades: list[tuple[str, str]] = ()):
        self.emp = {e["id"]: e for e in empresas}
        self.por_cnpj: dict[str, set[str]] = defaultdict(set)
        self.por_dominio: dict[str, set[str]] = defaultdict(set)
        self.por_site_coop: dict[str, set[str]] = defaultdict(set)
        self.por_nome: dict[str, set[str]] = defaultdict(set)
        self.por_bitrix: dict[str, str] = {}
        self.singulares: dict[str, list[tuple[str, str, str]]] = defaultdict(list)  # sistema -> [(chave, id, tipo)]
        self.por_numero_coop: dict[tuple[str, str], set[str]] = defaultdict(set)
        self.pas: dict[str, list[dict]] = defaultdict(list)  # singular -> PAs
        cidades_norm = {norm_empresa(c) for _, c in cidades if c}
        self.cidade_de: dict[str, str] = {cid: norm_empresa(c) for cid, c in cidades if c}
        for e in empresas:
            i = e["id"]
            if e.get("bitrix_company_id"):
                self.por_bitrix[str(e["bitrix_company_id"])] = i
            if (d := re.sub(r"\D", "", e.get("cnpj") or "")) and cnpj_valido(d):
                self.por_cnpj[d].add(i)
            site = (e.get("website") or "").lower()
            if m := re.search(r"sicoob\.com\.br/web/([a-z0-9_-]+)", site):
                self.por_site_coop[m.group(1)].add(i)
            elif d := dominio_util(dominio(site)):
                if d not in SISTEMAS_COOP.values():
                    self.por_dominio[d].add(i)
            sistema = self.sistema(e.get("nome_crm")) or self.sistema(e.get("nome_fantasia")) or self.sistema(e.get("razao_social"))
            e["_sistema"] = sistema
            for nome in {e.get("nome_crm"), sem_cidade_numero(e.get("nome_crm")), e.get("razao_social"), e.get("nome_fantasia")}:
                n = norm_empresa(nome)
                if len(n) >= 3 and n not in CARGOS and n not in cidades_norm and n not in SISTEMAS_COOP:
                    self.por_nome[n].add(i)
            tipo = e.get("tipo_cooperativa")
            if sistema and tipo in ("SINGULAR", "CENTRAL"):
                for nome in {e.get("nome_crm"), e.get("nome_fantasia")}:
                    if not nome or self.sistema(nome) not in (None, sistema):
                        continue  # nome de outro sistema no mesmo cadastro (dado trocado): não indexa
                    chave = norm_empresa(re.sub(sistema, " ", sem_acento(sem_cidade_numero(nome))))
                    chave = re.sub(r"\b(?:central|cooperativa|de|credito|do|da|dos|das)\b", " ", chave)
                    chave = re.sub(r"\s+", " ", chave).strip()
                    if len(chave) >= 3 and chave not in CHAVES_GENERICAS:
                        self.singulares[sistema].append((chave, i, tipo))
                if e.get("numero_cooperativa"):
                    self.por_numero_coop[(sistema, str(e["numero_cooperativa"]).lstrip("0"))].add(i)
            if tipo == "PAC" and e.get("singular_id"):
                m = RE_PA_NOME.search(sem_acento(e.get("nome_crm")))
                self.pas[e["singular_id"]].append({"id": i, "numero": str(e.get("numero_cooperativa") or "").lstrip("0"),
                                                   "cidade": norm_empresa(m.group(1)) if m else self.cidade_de.get(i)})
        for cid, email in emails:
            if (d := dominio_util(dominio(email))) and d not in SISTEMAS_COOP.values() and cid in self.emp:
                self.por_dominio[d].add(cid)

    @staticmethod
    def sistema(texto: str | None) -> str | None:
        n = sem_acento(texto)
        return next((s for s in SISTEMAS_COOP if re.search(rf"\b{s}\b", n)), None)

    def raiz(self, i: str) -> str:
        e = self.emp.get(i) or {}
        return e.get("singular_id") or (f"cnpj:{e['cnpj_base']}" if e.get("cnpj_base") else None) or e.get("matriz_id") or i

    def _resolver(self, ids: set[str]) -> tuple[str | None, str]:
        ids = {i for i in ids if i in self.emp}
        if len(ids) == 1:
            return next(iter(ids)), "exata"
        if not ids:
            return None, "nenhuma"
        raizes = {self.raiz(i) for i in ids}
        if len(raizes) == 1:
            r = next(iter(raizes))
            if r in self.emp:
                return r, "raiz"
            matriz = [i for i in ids if (self.emp[i].get("is_matriz") or re.sub(r"\D", "", self.emp[i].get("cnpj") or "")[8:12] == "0001")]
            if len(matriz) == 1:
                return matriz[0], "raiz"
        return None, "ambigua"

    def por_cnpj_txt(self, cnpj: str) -> tuple[str | None, str]:
        return self._resolver(self.por_cnpj.get(re.sub(r"\D", "", cnpj), set()))

    def por_dominio_txt(self, email_ou_site: str) -> tuple[str | None, str]:
        s = (email_ou_site or "").lower()
        if m := re.search(r"sicoob\.com\.br/web/([a-z0-9_-]+)", s):
            return self._resolver(self.por_site_coop.get(m.group(1), set()))
        d = dominio_util(dominio(s))
        if not d or d in SISTEMAS_COOP.values():
            return None, "nenhuma"
        return self._resolver(self.por_dominio.get(d, set()))

    def por_bitrix_id(self, bitrix_company_id: str | None) -> str | None:
        return self.por_bitrix.get(str(bitrix_company_id or ""))

    def casar_nome(self, texto: str | None) -> tuple[str | None, str]:
        """Texto livre ('Sicoob Credip - PA 03', 'Empresa X Ltda') -> (company_id, qualidade)."""
        n = norm_empresa(texto)
        if len(n) < 3:
            return None, "nenhuma"
        if s := self.sistema(n):
            return self._casar_coop(s, n)
        ids = self.por_nome.get(n) or self.por_nome.get(norm_empresa(sem_cidade_numero(texto))) or set()
        if len(ids) == 1 and len(n.split()) == 1 and len(n) < 5:
            return None, "ambigua"  # sigla curta de uma palavra: não basta
        return self._resolver(set(ids))

    def _casar_coop(self, sistema: str, n: str) -> tuple[str | None, str]:
        singular = None
        for num in re.findall(r"\b(\d{4})\b", n):
            ids = self.por_numero_coop.get((sistema, num.lstrip("0")))
            if ids and len(ids) == 1:
                singular = next(iter(ids))
                break
        if not singular:
            cands = [(c, i) for c, i, t in self.singulares.get(sistema, [])
                     if (t != "CENTRAL" or re.search(r"\bcentral\b", n)) and re.search(rf"\b{re.escape(c)}\b", n)]
            maior = max((len(c) for c, _ in cands), default=0)
            achados = {i for c, i in cands if len(c) == maior}
            if len(achados) == 1:
                singular = next(iter(achados))
            elif len(achados) > 1:
                return None, "ambigua"
        if not singular:
            ids = self.por_nome.get(n) or set()
            return self._resolver(set(ids)) if ids else (None, "ambigua")
        pas = self.pas.get(singular, [])
        if m := RE_PA.search(n):
            alvo = [p["id"] for p in pas if p["numero"] == m.group(1).lstrip("0")]
            if len(alvo) == 1:
                return alvo[0], "exata"
        por_cidade = [p["id"] for p in pas if p["cidade"] and re.search(rf"\b{re.escape(p['cidade'])}\b", n)]
        if len(por_cidade) == 1:
            return por_cidade[0], "exata"
        return singular, "exata"
