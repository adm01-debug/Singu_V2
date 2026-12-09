"""Consolidação por pessoa: votos de várias mensagens/fontes -> valor + confiança (sem banco).

Peso por tipo de evidência (fortes: o próprio cliente escreveu, ou dado determinístico):
  dominio 3 (e-mail corporativo da pessoa, uma vez por pessoa) · cnpj 3 · assinatura/cabecalho/
  autoapresentacao/site_assinatura/assinatura_email 2 · fracas: perfil_whatsapp, cadastro_bitrix,
  cadastro_zapp 1 e casamento 'raiz' (rede/singular, não a unidade) 1.
Confiança: alta = 2+ mensagens fortes (domínio conta 2) e sem conflito; média = 1 forte sem conflito
ou 2+ fracas concordando; baixa = conflito (outro valor com 34%+ do peso) ou só 1 fraca.
"""
from __future__ import annotations

from collections import Counter, defaultdict
from dataclasses import dataclass

from conversas_texto import CARGOS, CONECTORES, sem_acento

ALTA, MEDIA, BAIXA = "alta", "média", "baixa"
ORDEM = {ALTA: 3, MEDIA: 2, BAIXA: 1, None: 0}
PESO = {"dominio": 3.0, "cnpj": 3.0, "assinatura": 2.0, "cabecalho": 2.0, "autoapresentacao": 2.0,
        "site_assinatura": 2.0, "assinatura_email": 2.0, "email_citado": 2.0,
        "perfil_whatsapp": 1.0, "cadastro_bitrix": 1.0, "cadastro_zapp": 1.0, "cadastro_whaticket": 1.0,
        "saudacao_atendente": 1.0, "ia_haiku": 1.0, "ia_sonnet": 2.0}
FRACOS = {"perfil_whatsapp", "cadastro_bitrix", "cadastro_zapp", "cadastro_whaticket", "saudacao_atendente",
          "ia_haiku", "ia_sonnet"}


@dataclass(frozen=True)
class Evidencia:
    campo: str  # nome | empresa | cargo
    valor: str  # nome/cargo normalizado; empresa = company_id
    exibir: str
    tipo: str
    fonte: str
    msg: str
    prova: str = ""
    qualidade: str = "exata"  # empresa: exata | raiz

    @property
    def forte(self) -> bool:
        return self.tipo not in FRACOS and self.qualidade == "exata"

    @property
    def peso(self) -> float:
        return 1.0 if self.qualidade != "exata" else PESO.get(self.tipo, 1.0)


def chave_nome(nome: str) -> str:
    return " ".join(w for w in sem_acento(nome).split() if w not in CONECTORES)


def _compativel(a: str, b: str) -> bool:
    ta, tb = a.split(), b.split()
    return bool(ta and tb) and ta[0] == tb[0] and (set(ta) <= set(tb) or set(tb) <= set(ta))


def _palavras_cargo(c: str) -> set[str]:
    return {w for w in sem_acento(c).split() if w in CARGOS}


def consolidar_campo(evs: list[Evidencia]) -> dict | None:
    if not evs:
        return None
    vistos, grupos = set(), defaultdict(lambda: {"peso": 0.0, "fortes": set(), "msgs": set(), "tipos": Counter(),
                                                  "fontes": set(), "exibir": Counter(), "prova": "", "fraca_prova": ""})
    campo = evs[0].campo
    for e in evs:
        k = (e.valor, e.tipo, e.msg)
        if k in vistos:
            continue
        vistos.add(k)
        g = grupos[e.valor]
        g["peso"] += e.peso
        g["msgs"].add(e.msg)
        g["tipos"][e.tipo] += 1
        g["fontes"].add(e.fonte)
        g["exibir"][e.exibir] += 1
        if e.forte:
            g["fortes"].add(e.msg)
            if e.tipo == "dominio":
                g["fortes"].add(e.msg + "#2")
            g["prova"] = g["prova"] or e.prova
        else:
            g["fraca_prova"] = g["fraca_prova"] or e.prova
    if campo == "nome":  # 'Ana' soma em 'Ana Lima'; 'Ana Lima' soma em 'Ana Paula Lima'
        for v in sorted(grupos, key=lambda x: len(x.split())):
            maiores = [w for w in grupos if w != v and len(w.split()) > len(v.split()) and _compativel(v, w)]
            if len(maiores) >= 1:
                alvo = max(maiores, key=lambda w: (grupos[w]["peso"], len(w)))
                g, d = grupos.pop(v), grupos[alvo]
                for k in ("peso",):
                    d[k] += g[k]
                for k in ("fortes", "msgs", "fontes"):
                    d[k] |= g[k]
                d["tipos"] += g["tipos"]
                d["prova"] = d["prova"] or g["prova"]
    ordem = sorted(grupos.items(), key=lambda kv: (kv[1]["peso"], len(kv[1]["fortes"])), reverse=True)
    valor, g = ordem[0]
    conflito = False
    if len(ordem) > 1:
        v2, g2 = ordem[1]
        conflito = g2["peso"] >= 0.34 * g["peso"]
        if conflito and campo == "cargo" and (_palavras_cargo(valor) & _palavras_cargo(v2)):
            conflito = False
    n_fortes = len(g["fortes"])
    if conflito:
        conf = BAIXA
    elif n_fortes >= 2:
        conf = ALTA
    elif n_fortes == 1 or len(g["msgs"]) >= 2 and len(g["fontes"] | set(g["tipos"])) >= 2:
        conf = MEDIA
    else:
        conf = BAIXA
    if not conflito and "ia_sonnet" in g["tipos"]:  # Sonnet: média sozinho; alta só com fonte determinística concordando
        conf = ALTA if n_fortes >= 1 else max(conf, MEDIA, key=ORDEM.get)
    exibir = max(g["exibir"], key=lambda x: (g["exibir"][x], len(x)))
    return {"valor": valor, "exibir": exibir, "conf": conf, "tipo": g["tipos"].most_common(1)[0][0],
            "tipos": "+".join(sorted(g["tipos"])), "fontes": "+".join(sorted(g["fontes"])),
            "n": len(g["msgs"]), "prova": g["prova"] or g["fraca_prova"], "conflito": conflito,
            "alternativa": ordem[1][0] if len(ordem) > 1 else None}


def consolidar_pessoa(evs: list[Evidencia]) -> dict[str, dict | None]:
    por = defaultdict(list)
    for e in evs:
        por[e.campo].append(e)
    return {c: consolidar_campo(por.get(c, [])) for c in ("nome", "empresa", "cargo")}


def comparar(campo: str, proposta: dict | None, contato: dict | None, raiz=None) -> str:
    """Proposta x o que o contato do Singu já tem: sem_proposta | sem_contato | preenche_vazio | confirma | diverge."""
    if not proposta:
        return "sem_proposta"
    if not contato:
        return "sem_contato"
    if campo == "nome":
        atual = chave_nome(contato.get("nome") or "")
        if not atual or atual.startswith("sem nome"):
            return "preenche_vazio"
        p = chave_nome(proposta["exibir"])
        return "confirma" if atual.split()[0] == (p.split() or [""])[0] else "diverge"
    if campo == "empresa":
        atual = contato.get("company_id")
        if not atual:
            return "preenche_vazio"
        if atual == proposta["valor"] or (raiz and raiz(atual) == raiz(proposta["valor"])):
            return "confirma"
        return "diverge"
    atual = sem_acento(contato.get("cargo") or "").strip()
    if not atual:
        return "preenche_vazio"
    p = sem_acento(proposta["exibir"])
    return "confirma" if (p in atual or atual in p or _palavras_cargo(p) & _palavras_cargo(atual)) else "diverge"
