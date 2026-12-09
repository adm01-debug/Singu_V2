"""IA nos contatos do Singu vindos do WhaTicket sem empresa (ou com nome inválido): --ia-alvo whaticket-sem-empresa.

Alvo: contatos com rastro extra_data.importacao_whaticket, sem company_id ou com nome inválido. Para cada um, o
trecho sai do arquivo completo do WhaTicket (~/projetos/_arquivos/whaticket/timeline, um .jsonl por contato do
WhaTicket; o rastro guarda os ids): as primeiras ~40 e as últimas ~20 mensagens, cliente antes do atendente
quando o tamanho aperta, mais o nome salvo no WhaTicket e o e-mail. Contato que nunca escreveu não vai para a IA.
1º nível Haiku 5.5 em todos; 2º nível Sonnet 5.5 nos difíceis (ver `dificeis`), cortado para caber no teto.
A resposta é só evidência (regras de conversas_consolida.py); casar a empresa com public.companies continua
determinístico (IndiceEmpresas.casar_nome). CNPJ escrito pelo cliente no trecho vira evidência determinística.
O conteúdo das mensagens fica só em memória e no lote enviado à API; em disco vão só respostas (prova ≤ 80).
"""
from __future__ import annotations

import csv
import gzip
import json
import re
from collections import Counter, defaultdict
from pathlib import Path

import conversas_texto as T

INSTRUCAO_WT = (
    "Abaixo está o começo e o fim do histórico de WhatsApp de um contato com a Promo Brindes (empresa de brindes "
    "corporativos). Linhas 'C:' foram escritas pelo contato (o cliente); 'A:' pelo atendente da Promo Brindes; "
    "'A[nota]:' é nota interna do atendente; '[...]' marca mensagens omitidas. O cabeçalho traz o nome com que o "
    "contato foi salvo (pode ser apelido ou conter a empresa) e o e-mail, se houver. "
    "Diga, só com base no texto: a empresa onde o contato trabalha ou para a qual compra (nome como aparece; CNPJ só "
    "se estiver escrito), o nome da pessoa e o cargo dela. A empresa é a do cliente, nunca a Promo Brindes nem "
    "fornecedor ou transportadora citados pelo atendente. Se o contato compra para si mesmo (pessoa física, sem "
    "empresa), marque pessoa_fisica=true e deixe empresa vazia. Cooperativa (Sicoob, Sicredi, Unicred, Cresol, "
    "Unimed...): escreva o nome da cooperativa e, se aparecer, o número ou a cidade do posto (PA). "
    "Campo que o texto não diz fica vazio; não invente nem deduza só do domínio do e-mail. Cada prova é a frase "
    "curta do texto que sustenta o campo (até 80 caracteres). confianca: alta (o contato diz com todas as letras), "
    "media (fica claro pelo contexto), baixa (indício fraco), nenhuma (nada encontrado).")
_TXT = {"type": "string"}
ESQUEMA_WT = {"type": "object", "additionalProperties": False,
              "required": ["empresa", "cnpj", "pessoa_fisica", "nome", "cargo", "prova_empresa", "prova_nome", "prova_cargo", "confianca"],
              "properties": {"empresa": _TXT, "cnpj": _TXT, "pessoa_fisica": {"type": "boolean"}, "nome": _TXT, "cargo": _TXT,
                             "prova_empresa": _TXT, "prova_nome": _TXT, "prova_cargo": _TXT,
                             "confianca": {"type": "string", "enum": ["alta", "media", "baixa", "nenhuma"]}}}
# saída média medida na rodada de 08/12 (Haiku 69, Sonnet 57 tokens com esforço baixo); aqui com folga de ~3x
SAIDA_WT = {"claude-haiku-5-5": 250, "claude-sonnet-5-5": 300}
LIM_LINHA = 300
CONVERSA_LONGA = 1500  # caracteres escritos pelo cliente no trecho


def nome_valido(nome: str | None) -> bool:
    n = (nome or "").strip()
    return bool(T.nome_de_pessoa(n, permitir_um=True)) and not n.lower().startswith("sem nome")


def carregar_alvos(conn) -> list[dict]:
    """Contatos ligados ao WhaTicket sem empresa ou com nome inválido (só leitura)."""
    alvos = []
    for cid, fn, ln, cargo, emp, r in conn.execute(
            """select id::text, first_name, last_name, cargo, company_id::text, extra_data->'importacao_whaticket'
               from public.contacts where deleted_at is null and extra_data ? 'importacao_whaticket'"""):
        nome = " ".join(x for x in (fn, ln) if x and x.strip())
        r = r or {}
        if emp and nome_valido(nome) or not r.get("chave"):
            continue
        alvos.append({"contact_id": cid, "nome": nome, "nome_valido": nome_valido(nome), "cargo": (cargo or "").strip(),
                      "company_id": emp, "chave": r["chave"], "ids": [str(i) for i in r.get("ids") or []]})
    return alvos


class ArquivoWhaticket:
    """Arquivo completo baixado (scripts/whaticket): timeline/indice.csv + .jsonl por contato; bruto/contatos.jsonl.gz."""

    def __init__(self, pasta: Path):
        self.pasta = Path(pasta)
        with (self.pasta / "timeline/indice.csv").open(encoding="utf-8") as f:
            self.indice = {r["contato_id"]: r for r in csv.DictReader(f)}
        self.contatos = {}
        arq = self.pasta / "bruto/contatos.jsonl.gz"
        if arq.exists():
            with gzip.open(arq, "rt", encoding="utf-8") as f:
                for linha in f:
                    c = json.loads(linha)
                    self.contatos[str(c.get("id"))] = {"nome": c.get("name") or "", "email": c.get("email") or ""}

    def perfil(self, ids: list[str]) -> tuple[str, str]:
        nomes = [(self.contatos.get(i) or {}).get("nome") or (self.indice.get(i) or {}).get("nome") or "" for i in ids]
        emails = [(self.contatos.get(i) or {}).get("email") or "" for i in ids]
        return " / ".join(dict.fromkeys(n.strip() for n in nomes if n.strip())), " / ".join(dict.fromkeys(e for e in emails if e))

    def mensagens(self, ids: list[str]) -> list[dict]:
        msgs, vistos = [], set()
        for i in ids:
            rel = (self.indice.get(i) or {}).get("jsonl")
            if not rel or not (arq := self.pasta / "timeline" / rel).exists():
                continue
            with arq.open(encoding="utf-8") as f:
                for linha in f:
                    m = json.loads(linha)
                    if m.get("id") not in vistos:
                        vistos.add(m.get("id"))
                        msgs.append(m)
        msgs.sort(key=lambda m: (m.get("data_utc") or "", m.get("id") or ""))
        return msgs


def _linha(m: dict) -> str | None:
    t = re.sub(r"\s+", " ", m.get("texto") or "").strip()
    if not t or m.get("apagada"):
        return None
    quem = "C" if m.get("autor") == "cliente" else ("A[nota]" if m.get("nota_interna") else "A")
    return f"{quem}: {t[:LIM_LINHA]}"


def montar_trecho(msgs: list[dict], nome_salvo: str = "", email: str = "", max_chars: int = 4000,
                  n_ini: int = 40, n_fim: int = 20) -> tuple[str, dict]:
    """Primeiras n_ini e últimas n_fim mensagens com texto; se passar de max_chars, entram primeiro as do cliente
    (começo, depois fim) e depois as do atendente. Devolve (trecho, {'n_cliente', 'chars_cliente', 'n_msgs'})."""
    com_texto = [(m, ln) for m in msgs if (ln := _linha(m))]
    n = len(com_texto)
    sel = list(range(min(n_ini, n))) + list(range(max(n_ini, n - n_fim), n))
    cab = f"Nome salvo no WhaTicket: {nome_salvo or '-'}\nE-mail: {email or '-'}\n"
    cliente = [i for i in sel if com_texto[i][0].get("autor") == "cliente"]
    atend = [i for i in sel if com_texto[i][0].get("autor") != "cliente"]
    escolhidos, total = set(), len(cab)
    for i in cliente + atend:
        tam = len(com_texto[i][1]) + 1
        if total + tam <= max_chars:
            escolhidos.add(i)
            total += tam
    linhas, ant = [cab.rstrip("\n")], -1
    for i in sorted(escolhidos):
        if i != ant + 1:
            linhas.append("[...]")
        linhas.append(com_texto[i][1])
        ant = i
    if ant != n - 1 and escolhidos:
        linhas.append("[...]")
    esc_cli = [i for i in escolhidos if com_texto[i][0].get("autor") == "cliente"]
    return "\n".join(linhas), {"n_msgs": n, "n_cliente": len(esc_cli),
                               "chars_cliente": sum(len(com_texto[i][1]) - 3 for i in esc_cli)}


def cnpjs_cliente(trecho: str) -> list[str]:
    """CNPJs válidos escritos pelo cliente (linhas 'C:')."""
    return T.achar_cnpjs("\n".join(ln for ln in trecho.splitlines() if ln.startswith("C: ")))


def dificeis(casos: dict, haiku: dict, ind, stats: dict) -> list:
    """Casos para o Sonnet, em ordem de prioridade (o corte por teto tira do fim):
    1 empresa citada que casa com várias do Singu (ambígua/raiz); 2 Haiku com confiança baixa e algo achado;
    3 Haiku sem resposta (ou sem nada) em conversa longa; 4 empresa citada que não casa com nenhuma do Singu."""
    fila = []
    for p in casos:
        r = haiku.get(p)
        longa = stats[p]["chars_cliente"] >= CONVERSA_LONGA
        achou = bool(r and (r.get("empresa") or r.get("nome") or r.get("cargo") or r.get("pessoa_fisica")))
        if r and r.get("empresa"):
            q = ind.casar_nome(r["empresa"])[1]
            if q in ("ambigua", "raiz"):
                fila.append((1, -stats[p]["chars_cliente"], p))
                continue
        if r and achou and r.get("confianca") in ("baixa", "nenhuma"):
            fila.append((2, -stats[p]["chars_cliente"], p))
        elif not achou and longa:
            fila.append((3, -stats[p]["chars_cliente"], p))
        elif r and r.get("empresa") and ind.casar_nome(r["empresa"])[1] == "nenhuma":
            fila.append((4, -stats[p]["chars_cliente"], p))
    return [p for *_, p in sorted(fila)]


def registrar(ex, respostas: dict, nivel: str, extra: dict) -> dict:
    """Respostas da IA -> evidências no Extrator (tipo ia_<nivel>). extra guarda pessoa física e empresa fora do Singu."""
    tipo, n = f"ia_{nivel}", Counter()
    for p, r in respostas.items():
        if (nome := T.nome_de_pessoa(r.get("nome"), permitir_um=True)):
            ex._ev(p, "nome", T.sem_acento(nome), nome, tipo, "ia", f"ia:{nivel}", T.prova(r.get("prova_nome")))
            n["nome"] += 1
        if (cargo := T.detectar_cargo(r.get("cargo"))):
            ex._ev(p, "cargo", T.sem_acento(cargo), cargo, tipo, "ia", f"ia:{nivel}", T.prova(r.get("prova_cargo")))
            n["cargo"] += 1
        emp = (r.get("empresa") or "").strip()
        if emp and ex._empresa_txt(p, emp, tipo, "ia", f"ia:{nivel}", T.prova(r.get("prova_empresa"))):
            n["empresa"] += 1
        elif emp:
            q = ex.ind.casar_nome(emp)[1]
            extra["fora"][p][nivel] = (emp, T.prova(r.get("prova_empresa")), "ambigua" if q == "ambigua" else "fora_do_singu")
            n[f"empresa_{extra['fora'][p][nivel][2]}"] += 1
        elif r.get("pessoa_fisica"):
            extra["pf"][p][nivel] = T.prova(r.get("prova_empresa") or r.get("prova_nome"))
            n["pessoa_fisica"] += 1
    return dict(n)


def etapa_whaticket(ex, ind, alvos: list[dict], arquivo: ArquivoWhaticket, a, cliente=None) -> dict:
    """Monta os trechos, estima, roda Haiku e Sonnet (se a.ia_executar) e registra as evidências."""
    from ia_conversas import MODELOS, EtapaIA, TetoExcedido, chave_caso, custo_estimado

    casos, stats, info = {}, {}, Counter()
    por_chave = defaultdict(list)
    for al in alvos:
        por_chave[al["chave"]].append(al)
    for chave, grupo in por_chave.items():
        ids = list(dict.fromkeys(i for al in grupo for i in al["ids"]))
        msgs = arquivo.mensagens(ids)
        info["alvos_com_arquivo"] += len(grupo) if msgs else 0
        nome, email = arquivo.perfil(ids)
        trecho, st = montar_trecho(msgs, nome, email, a.ia_max_chars)
        if not st["n_cliente"]:
            info["chaves_sem_mensagem_do_cliente"] += 1
            continue
        p = ("tel", chave)
        casos[p], stats[p] = trecho, st
        for c in cnpjs_cliente(trecho):
            cid, q = ind.por_cnpj_txt(c)
            if cid:
                ex._ev(p, "empresa", cid, ind.emp[cid]["nome_crm"] or "", "cnpj", "whaticket_arquivo", f"wt:{chave}", f"CNPJ {c}", q)
                info["cnpj_no_trecho_casado"] += 1
    info["chaves"], info["casos_ia"] = len(por_chave), len(casos)
    info["chars_trecho_total"] = sum(len(t) for t in casos.values())
    est_h = custo_estimado(MODELOS["haiku"], list(casos.values()), INSTRUCAO_WT, SAIDA_WT)
    info["estimativa_haiku_usd"] = round(est_h, 2)
    print(f"IA whaticket: {len(casos)} casos (de {len(alvos)} contatos-alvo, {len(por_chave)} números); "
          f"estimativa Haiku US$ {est_h:.2f}; teto US$ {a.ia_teto_usd:.2f}", flush=True)
    res = {"info": dict(info), "stats": stats, "extra": {"pf": defaultdict(dict), "fora": defaultdict(dict)}}
    if not a.ia_executar:
        return res
    if cliente is None:
        import anthropic
        cliente = anthropic.Anthropic()
    etapa = EtapaIA(cliente, a.pasta_ia, a.ia_teto_usd, instrucao=INSTRUCAO_WT, esquema=ESQUEMA_WT, saida=SAIDA_WT)
    try:
        haiku = etapa.rodar("haiku", casos)
        res["info"]["evidencias_haiku"] = registrar(ex, haiku, "haiku", res["extra"])
        ordem = dificeis(casos, haiku, ind, stats)
        res["info"]["casos_sonnet_dificeis"] = len(ordem)
        pagos = [p for p in ordem if chave_caso(p, casos[p], MODELOS["sonnet"]) in etapa.cache]  # já respondidos: de graça
        ja = set(pagos)
        ordem = [p for p in ordem if p not in ja]
        restante = a.ia_teto_usd - etapa.total_gasto()
        while ordem and etapa.estimar("sonnet", [casos[p] for p in ordem]) > restante * 0.9:
            ordem = ordem[: int(len(ordem) * 0.95)]
        ordem = pagos + ordem
        res["info"]["casos_sonnet_enviados"] = len(ordem)
        sonnet = etapa.rodar("sonnet", {p: casos[p] for p in ordem}) if ordem else {}
        res["info"]["evidencias_sonnet"] = registrar(ex, sonnet, "sonnet", res["extra"])
        res["respostas"] = {"haiku": haiku, "sonnet": sonnet}
    except TetoExcedido as e:
        res["info"]["abortado"] = str(e)
    res["info"]["gasto"] = etapa.gasto
    res["info"]["gasto_total_usd"] = round(etapa.total_gasto(), 4)
    return res
