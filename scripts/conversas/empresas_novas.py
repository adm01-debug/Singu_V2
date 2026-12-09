"""Regras puras (sem banco, sem rede) da etapa que CRIA no Singu a empresa citada nas conversas e que ainda não existe.

Entrada: linhas `fora_do_singu` do candidatos.csv (modo --ia-alvo whaticket-sem-empresa). Passos:
1. agrupar por nome normalizado (sem acento, sem pontuação, sem sufixo societário: `norm_empresa`), juntando os
   contatos; fora: a própria Promo, nomes genéricos e cooperativas de crédito (cadastro delas vem do Banco Central);
2. decidir o CNPJ com os candidatos da Receita (`decidir_cnpj`): CNPJ citado com dígito válido e nome compatível,
   telefone do contato igual ao do estabelecimento com nome compatível, ou nome — sempre casamento ÚNICO de raiz
   (cnpj_basico); ambíguo vai para revisão;
3. propor o papel (cliente / fornecedor / transportadora) a partir da IA (conversa), do CNAE principal e de palavras
   do nome (`combinar_papel`), com fonte e confiança.
"""
from __future__ import annotations

import re
from collections import Counter, defaultdict
from dataclasses import dataclass, field

from conversas_empresas import norm_empresa, sem_cidade_numero
from conversas_texto import cnpj_valido

PROPRIAS = ("promo brindes", "brasil marcas", "brindes web", "brindesweb", "promobrindes", "promo gifts")
GENERICOS = {
    "a caminho", "shopping", "cliente", "empresa", "particular", "pessoal", "autonomo", "autonoma", "nenhuma", "nao informado",
    "nao sei", "loja", "escritorio", "casa", "fornecedor", "transportadora", "transporte", "transportes", "brindes",
    "grafica", "prefeitura", "governo", "igreja", "escola", "colegio", "faculdade", "universidade", "hospital", "clinica",
    "consultorio", "restaurante", "mercado", "supermercado", "farmacia", "academia", "salao", "banco", "cooperativa",
    "sindicato", "associacao", "condominio", "hotel", "pousada", "fazenda", "sitio", "obra", "construtora", "imobiliaria",
    "agencia", "evento", "eventos", "marketing", "comercial", "financeiro", "compras", "rh", "matriz", "filial", "grupo",
    "motorista", "motoboy", "uber", "frete", "mudanca", "propria", "proprio", "freelancer", "mei", "eu mesmo", "minha empresa",
}
COOPERATIVAS = ("sicoob", "sicredi", "unicred", "cresol", "ailos", "uniprime", "credisis", "coopera")
CONECTORES = {"de", "da", "do", "das", "dos", "e", "a", "o", "em", "the", "and", "&"}
# fora da exigência "todas as palavras do nome aparecem na Receita": ruído de quem cita ("Grupo X", "X filial")
OPCIONAIS = {"grupo", "filial", "matriz", "unidade", "loja", "empresa", "cia", "companhia", "rede"}
# palavra de ramo: não serve de palavra-chave para achar candidatos (é comum demais)
RAMO = {"transporte", "transportes", "transportadora", "comercio", "comercial", "industria", "ind", "com", "distribuidora",
        "distribuicao", "servicos", "servico", "logistica", "log", "express", "expresso", "brasil", "brindes", "importadora",
        "importacao", "exportacao", "confeccoes", "confeccao", "grafica", "editora", "solucoes", "tecnologia", "sistemas",
        "cargas", "cargo", "promocional", "promocionais", "personalizados", "embalagens", "plasticos", "metais", "moveis",
        "alimentos", "produtos", "materiais", "equipamentos", "representacoes", "participacoes", "holding", "sao", "santa",
        "santo", "nova", "novo", "do", "brazil", "internacional", "nacional", "group"}
DDD_UF = {**{d: "SP" for d in range(11, 20)}, 21: "RJ", 22: "RJ", 24: "RJ", 27: "ES", 28: "ES",
          **{d: "MG" for d in (31, 32, 33, 34, 35, 37, 38)}, **{d: "PR" for d in range(41, 47)}, 47: "SC", 48: "SC", 49: "SC",
          51: "RS", 53: "RS", 54: "RS", 55: "RS", 61: "DF", 62: "GO", 64: "GO", 63: "TO", 65: "MT", 66: "MT", 67: "MS",
          68: "AC", 69: "RO", **{d: "BA" for d in (71, 73, 74, 75, 77)}, 79: "SE", 81: "PE", 87: "PE", 82: "AL", 83: "PB",
          84: "RN", 85: "CE", 88: "CE", 86: "PI", 89: "PI", 91: "PA", 93: "PA", 94: "PA", 92: "AM", 97: "AM", 95: "RR",
          96: "AP", 98: "MA", 99: "MA"}
SITUACAO = {"1": "Nula", "2": "Ativa", "3": "Suspensa", "4": "Inapta", "8": "Baixada"}
PORTE = {"1": "Microempresa", "3": "Empresa de Pequeno Porte", "5": "Demais"}
ALTA, MEDIA, BAIXA = "alta", "média", "baixa"


def chave_grupo(nome: str | None) -> str:
    return norm_empresa(sem_cidade_numero(nome or ""))


def motivo_fora(chave: str) -> str | None:
    """Por que um nome citado não vira empresa nova (None = segue)."""
    if any(p in chave for p in PROPRIAS):
        return "a própria Promo"
    if len(chave) < 3 or chave.replace(" ", "").isdigit() or chave in GENERICOS:
        return "nome genérico"
    if any(re.search(rf"\b{c}", chave) for c in COOPERATIVAS):
        return "cooperativa de crédito (cadastro vem do Banco Central)"
    if not tokens_sig(chave):
        return "nome genérico"
    return None


def tokens_sig(chave: str) -> list[str]:
    """Palavras que precisam aparecer no nome da Receita (sem conectores e sem 'grupo', 'filial'...)."""
    return [t for t in chave.split() if t not in CONECTORES and t not in OPCIONAIS]


def token_chave(chave: str) -> str | None:
    """Palavra usada para achar candidatos na Receita: a mais longa que não é de ramo (senão a mais longa)."""
    sig = tokens_sig(chave)
    bons = [t for t in sig if t not in RAMO and len(t) >= 3] or [t for t in sig if len(t) >= 4]
    return max(bons, key=len) if bons else None


def uf_do_tel(chave_tel: str | None) -> str | None:
    return DDD_UF.get(int(chave_tel[:2])) if chave_tel and chave_tel[:2].isdigit() else None


@dataclass
class Contato:
    contact_id: str
    chave_tel: str
    nome_citado: str
    confianca: str
    prova: str
    cnpjs: list[str] = field(default_factory=list)  # CNPJs válidos: escritos pelo cliente ou devolvidos pela IA

    @property
    def uf(self) -> str | None:
        return uf_do_tel(self.chave_tel)


@dataclass
class Grupo:
    chave: str
    contatos: list[Contato] = field(default_factory=list)
    nomes: Counter = field(default_factory=Counter)

    @property
    def nome(self) -> str:
        return self.nomes.most_common(1)[0][0]

    @property
    def ufs(self) -> set[str]:
        return {c.uf for c in self.contatos if c.uf}

    @property
    def cnpjs(self) -> list[str]:
        return list(dict.fromkeys(x for c in self.contatos for x in c.cnpjs))

    @property
    def fones(self) -> list[str]:
        return list(dict.fromkeys(c.chave_tel for c in self.contatos if c.chave_tel))


def agrupar(linhas: list[dict], cnpjs_por_contato: dict[str, list[str]] | None = None) -> tuple[dict[str, Grupo], Counter]:
    """linhas `fora_do_singu` -> grupos por nome normalizado + contagem dos descartados por motivo."""
    grupos: dict[str, Grupo] = {}
    fora: Counter = Counter()
    for ln in linhas:
        ch = chave_grupo(ln["valor_proposto"])
        if m := motivo_fora(ch):
            fora[m] += 1
            continue
        g = grupos.setdefault(ch, Grupo(ch))
        g.nomes[ln["valor_proposto"].strip()] += 1
        cn = [c for c in (cnpjs_por_contato or {}).get(ln["contact_id"], []) if cnpj_valido(c)]
        g.contatos.append(Contato(ln["contact_id"], ln["chave"], ln["valor_proposto"], ln["confianca"], ln["prova"], cn))
    return grupos, fora


# ---------- casamento com a Receita ----------

def norm_receita(t: str | None) -> str:
    """Mesma normalização do nome citado (norm_empresa), para razão social e nome fantasia."""
    return norm_empresa(t)


def compativel(chave: str, razao: str | None, fantasia: str | None) -> bool:
    """O nome citado e o da Receita dividem ao menos uma palavra que não é conector nem de ramo."""
    sig = {t for t in tokens_sig(chave) if t not in RAMO and len(t) >= 3}
    rf = set(norm_receita(razao).split()) | set(norm_receita(fantasia).split())
    return bool(sig & rf)


def contem(chave: str, razao: str | None, fantasia: str | None) -> str | None:
    """'exato' se o nome da Receita (sem sufixo) é igual ao citado; 'contido' se tem todas as palavras dele."""
    nr, nf = norm_receita(razao), norm_receita(fantasia)
    if chave in (nr, nf):
        return "exato"
    sig = set(tokens_sig(chave))
    if sig and (sig <= set(nr.split()) or sig <= set(nf.split())):
        return "contido"
    return None


@dataclass
class Decisao:
    status: str  # aceito | revisao | sem_cnpj
    motivo: str
    cnpj: str | None = None
    origem: str | None = None  # cnpj_citado | telefone | nome_exato | nome_contido
    confianca: str | None = None
    n_raizes: int = 0
    estab: dict | None = None


def _escolher_estab(raiz: str, ests: list[dict], ufs: set[str], prefer: list[dict] | None = None) -> dict:
    """Estabelecimento a criar: o evidenciado (CNPJ/telefone); senão o único casado pelo fantasia; senão a matriz."""
    if prefer:
        return prefer[0]
    da_raiz = [e for e in ests if e["cnpj_basico"] == raiz]
    por_fantasia = [e for e in da_raiz if e.get("_via") == "fantasia"]
    if len(por_fantasia) == 1:
        return por_fantasia[0]
    matriz = [e for e in da_raiz if str(e.get("identificador_matriz_filial")) == "1"]
    no_uf = [e for e in da_raiz if e.get("sigla_uf") in ufs]
    return (matriz or no_uf or da_raiz)[0]


def _ativa(e: dict) -> bool:
    return str(e.get("situacao_cadastral") or "").lstrip("0") == "2"


def decidir_cnpj(g: Grupo, ests: list[dict], muitos: bool = False) -> Decisao:
    """ests: estabelecimentos da Receita candidatos do grupo (com razao_social da empresa). Ver docstring do módulo."""
    # 1. CNPJ citado
    citados = [e for e in ests if e["cnpj"] in g.cnpjs]
    comp = [e for e in citados if compativel(g.chave, e.get("razao_social"), e.get("nome_fantasia"))]
    raizes = {e["cnpj_basico"] for e in comp}
    if len(raizes) == 1:
        return Decisao("aceito", "CNPJ citado na conversa, nome compatível", comp[0]["cnpj"], "cnpj_citado", ALTA, 1, comp[0])
    if len(raizes) > 1:
        return Decisao("revisao", "vários CNPJs citados compatíveis", n_raizes=len(raizes), origem="cnpj_citado")
    # 2. telefone do contato = telefone do estabelecimento
    fones = set(g.fones)
    por_fone = [e for e in ests if fones & {e.get("_f1"), e.get("_f2")}]
    comp = [e for e in por_fone if compativel(g.chave, e.get("razao_social"), e.get("nome_fantasia"))]
    raizes = {e["cnpj_basico"] for e in comp}
    if len(raizes) == 1:
        return Decisao("aceito", "telefone do contato é o do estabelecimento, nome compatível", comp[0]["cnpj"], "telefone", ALTA, 1, comp[0])
    # 3. nome
    if muitos:
        return Decisao("revisao", "nome com candidatos demais na Receita (ambíguo)", origem="nome")
    for tipo, conf in (("exato", MEDIA), ("contido", MEDIA)):
        cand = [e for e in ests if e.get("_casa") == tipo]
        raizes = sorted({e["cnpj_basico"] for e in cand})
        etapa = "todas"
        if len(raizes) > 1 and g.ufs:  # desempate 1: raiz com estabelecimento na UF do DDD do contato
            no_uf = sorted({e["cnpj_basico"] for e in cand if e.get("sigla_uf") in g.ufs})
            raizes, etapa = (no_uf, "uf") if no_uf else (raizes, etapa)
        if len(raizes) > 1:  # desempate 2: só uma raiz ativa na Receita
            ativas = sorted({e["cnpj_basico"] for e in cand if e["cnpj_basico"] in raizes and _ativa(e)})
            raizes, etapa = (ativas, "ativa") if len(ativas) == 1 else (raizes, etapa)
        if len(raizes) == 1:
            c = conf if not (tipo == "contido" and etapa != "todas") else BAIXA
            st = "aceito" if c != BAIXA else "revisao"
            est = _escolher_estab(raizes[0], [e for e in ests if e["cnpj_basico"] == raizes[0]], g.ufs)
            mot = f"nome {tipo} na Receita, raiz única" + ("" if etapa == "todas" else f" (desempate: {etapa})")
            return Decisao(st, mot, est["cnpj"], f"nome_{tipo}", c, 1, est)
        if len(raizes) > 1:
            return Decisao("revisao", f"nome {tipo} casa com {len(raizes)} empresas (ambíguo)", origem=f"nome_{tipo}", n_raizes=len(raizes))
    if citados:
        return Decisao("revisao", "CNPJ citado não bate com o nome", origem="cnpj_citado")
    return Decisao("sem_cnpj", "não achado na Receita")


# ---------- papel ----------

CNAE_TRANSP_FORTE = ("4930", "4911", "5120", "52", "53")  # rodoviário/ferroviário/aéreo de carga, armazenagem/logística, correio/entrega
CNAE_TRANSP_FRACO = ("492", "511")  # passageiros (ônibus e aéreo levam encomendas)
PALAVRAS_TRANSP = {"transporte", "transportes", "transportadora", "transportadora", "expresso", "express", "logistica",
                   "log", "cargas", "cargo", "entregas", "frete", "fretes", "mudancas", "courier", "rodoviario",
                   "rodoviaria", "translog", "lalamove", "loggi", "braspress", "jadlog", "correios", "rodonaves", "buslog",
                   "gollog", "motoboy", "viacao"}
PALAVRAS_FORN = {"fornecedor", "gravacao", "gravacoes", "importadora", "importacao", "imports", "import", "brindes", "grafica",
                 "serigrafia", "silk", "bordados", "bordado", "confeccao", "confeccoes", "embalagem", "embalagens", "estamparia",
                 "personalizados", "personalizacao", "sublimacao", "laser", "tecelagem", "malharia", "faccao", "costura",
                 "plasticos", "promocionais", "promocional", "atacado", "atacadista"}
PAPEIS = ("cliente", "fornecedor", "transportadora")
PESO_IA = {"alta": 2.0, "media": 1.5, "baixa": 0.5}


def papel_por_cnae(cnae: str | None) -> tuple[str | None, float]:
    c = re.sub(r"\D", "", cnae or "")
    if c.startswith(CNAE_TRANSP_FORTE):
        return "transportadora", 1.5
    if c.startswith(CNAE_TRANSP_FRACO):
        return "transportadora", 0.5
    return None, 0.0


def papel_por_nome(chave: str) -> set[str]:
    t = set(chave.split())
    return ({"transportadora"} if t & PALAVRAS_TRANSP or chave.startswith("transp") else set()) | \
           ({"fornecedor"} if t & PALAVRAS_FORN else set())


def tipo_atuacao_cnae(cnae: str | None) -> str | None:
    c = re.sub(r"\D", "", cnae or "")
    if not c:
        return None
    if c[:2].isdigit() and 10 <= int(c[:2]) <= 33:
        return "fabricante"
    if c.startswith("46"):
        return "distribuidor"
    return None


def combinar_papel(ia: dict | None, cnae: str | None, chave: str) -> dict:
    """Soma das fontes por papel: IA (alta 2, média 1,5, baixa 0,5), CNAE (transporte de carga 1,5; passageiros 0,5),
    palavra no nome (1). Papel aceito com soma >= 1,5; confiança alta com 2 fontes concordando ou IA alta; média com
    soma >= 1,5 (ex.: IA baixa + nome = média; IA média + CNAE = alta). Concorrente ou nenhum papel aceito -> revisão."""
    pontos: dict[str, float] = defaultdict(float)
    fontes: dict[str, list[str]] = defaultdict(list)
    ia = ia or {}
    conf_ia = (ia.get("confianca") or "").replace("é", "e")
    for p in ia.get("papeis") or []:
        if p in PAPEIS and conf_ia in PESO_IA:
            pontos[p] += PESO_IA[conf_ia]
            fontes[p].append(f"ia_{conf_ia}")
    pc, peso = papel_por_cnae(cnae)
    if pc:
        pontos[pc] += peso
        fontes[pc].append("cnae" if peso >= 1.5 else "cnae_fraco")
    for p in papel_por_nome(chave):
        pontos[p] += 1.0
        fontes[p].append("nome")
    aceitos = sorted(p for p, v in pontos.items() if v >= 1.5)
    conf = None
    if aceitos:
        alta = any("ia_alta" in fontes[p] or (pontos[p] >= 2.5 and len({f.split("_")[0] for f in fontes[p]}) >= 2) for p in aceitos)
        conf = ALTA if alta else MEDIA
    motivo = None
    if "concorrente" in (ia.get("papeis") or []):
        motivo = "IA diz que é concorrente"
    elif not aceitos:
        motivo = "papel incerto"
    forn = "fornecedor" in aceitos
    return {"papeis": aceitos, "fonte": ";".join(f"{p}:{'+'.join(fontes[p])}" for p in aceitos), "confianca": conf,
            "motivo_revisao": motivo, "prova": ia.get("prova") or "",
            "categoria": (ia.get("categoria_fornecedor") or None) if forn else None,
            "tipo_atuacao": ((ia.get("tipo_atuacao") or None) or tipo_atuacao_cnae(cnae)) if forn else None}
