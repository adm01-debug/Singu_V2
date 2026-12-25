#!/usr/bin/env python3
"""Extrator de nome, empresa e cargo a partir das conversas de cada pessoa (e-mail, chat, WhatsApp).

Lê TODAS as conversas disponíveis das fontes plugáveis (fontes_conversas.py), tira evidências com
regras determinísticas (assinatura, cabeçalho 'De:', autoapresentação, domínio corporativo, CNPJ,
nome do perfil, cadastro do CRM como apoio), consolida por pessoa (e-mail ou telefone) com
CONFIANÇA (alta/média/baixa) e PROVA (trecho de até 80 caracteres) e cruza com o Singu.

Sem --aplicar é só simulação: nada é gravado. Saída (pasta --saida, fora do repositório):
  pessoas.csv               uma linha por pessoa: proposta, confiança, prova, contato do Singu e status
  descobertas_whaticket.csv por telefone (chave DDD+8): empresa/nome/cargo para o importador do WhaTicket
  RELATORIO.md              só contagens
--aplicar: só confiança alta, só campo vazio (nome vazio/'Sem nome', cargo vazio, company_id vazio),
só contato único; rastro em contacts.extra_data.descoberta_conversas (gravar_conversas.py).
--ia: NÃO chama IA; só estima casos e tokens da etapa opcional.
--ia-alvo whaticket-sem-empresa: IA nos contatos do WhaTicket sem empresa/nome (ia_whaticket.py); com --ia-executar chama a
API, sem ele só mostra a estimativa. Saída: candidatos.csv, amostra_revisao.csv, RELATORIO.md (candidatos_whaticket.py).
--aplicar-media: grava o candidatos.csv já conferido (alta + média, só vazio, só contato único); não roda a extração.

Variáveis: SINGU_DB_URL (obrigatória); ZAPP_DB_URL (opcional: baixa o Zapp para --cache-zapp a cada rodada,
conexão read_only); WHATICKET_API_TOKEN (só para --baixar-whaticket; sem ele lê o cache --cache-whaticket);
BITRIX_MCP_URL ou BITRIX_WEBHOOK_URL (só para --baixar-chats).
"""
from __future__ import annotations

import argparse
import csv
import json
import os
import re
import sys
from collections import Counter, defaultdict
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
import candidatos_whaticket as CW  # noqa: E402
import conversas_texto as T  # noqa: E402
from conversas_consolida import ALTA, MEDIA, ORDEM, Evidencia, comparar, consolidar_pessoa  # noqa: E402
from conversas_empresas import NOSSOS_DOMINIOS, IndiceEmpresas  # noqa: E402
from fonte_whaticket import baixar_whaticket, saudacoes_atendente  # noqa: E402
from fontes_conversas import FonteBitrixAtividades, FonteWhaticket, FonteZapp, baixar_chats  # noqa: E402
from gravar_conversas import aplicar, aplicar_candidatos, carregar_singu  # noqa: E402
from ia_whaticket import ArquivoWhaticket, carregar_alvos, etapa_whaticket  # noqa: E402
from relatorio_conversas import escrever_relatorio  # noqa: E402

TMP = Path.home() / "projetos/_tmp/claude"
MASSA = re.compile(r"(unsubscribe|descadastr|cancelar (?:a )?inscri|remover da lista|n[aã]o deseja mais receber|"
                   r"view (?:it )?in (?:your )?browser|visualizar (?:no|em seu) navegador|newsletter|"
                   r"esta [eé] uma mensagem autom[aá]tica|n[aã]o responda este e-?mail|do not reply)", re.I)
CAIXA_SISTEMA = re.compile(r"^(?:no-?reply|nao-?responda|naoresponda|do-?not-?reply|mailer-daemon|postmaster|bounce|"
                           r"notifica\w*|news\w*|marketing|mkt|alerta\w*|nfe|nf-e|boleto\w*|cobranca)@", re.I)


class Extrator:
    def __init__(self, indice: IndiceEmpresas):
        self.ind = indice
        self.evs: dict[tuple, list[Evidencia]] = defaultdict(list)
        self.fontes_pessoa: dict[tuple, Counter] = defaultdict(Counter)
        self.bitrix_ids: dict[tuple, set] = defaultdict(set)
        self.ligacoes: dict[tuple, set] = defaultdict(set)  # e-mail <-> telefone (assinatura/citado)
        self.cnpj_saida: Counter = Counter()  # CNPJ nos e-mails que NÓS mandamos: é nosso, não do cliente
        self.texto_cliente: dict[tuple, int] = {}  # tamanho do trecho mínimo p/ estimativa da IA
        self.trechos: dict[tuple, str] = {}  # trecho mínimo escrito pela pessoa (só em memória; vai para a IA se --ia-executar)
        self.cont: Counter = Counter()

    def _ev(self, pessoa, campo, valor, exibir, tipo, fonte, msg, prova_txt, qualidade="exata"):
        if pessoa and valor:
            self.evs[pessoa].append(Evidencia(campo, valor, exibir, tipo, fonte, msg, T.prova(prova_txt), qualidade))

    def _empresa_txt(self, pessoa, texto, tipo, fonte, msg, prova_txt=None):
        cid, q = self.ind.casar_nome(texto)
        if cid:
            self._ev(pessoa, "empresa", cid, self.ind.emp[cid]["nome_crm"] or "", tipo, fonte, msg, prova_txt or texto, q)
        return cid

    def _pessoa_valida(self, p) -> bool:
        return bool(p) and not (p[0] == "email" and (T.dominio(p[1]) in NOSSOS_DOMINIOS))

    def processar(self, m) -> None:
        pessoas = [p for p in m.pessoas if self._pessoa_valida(p)]
        self.cont[f"msgs_{m.fonte}"] += 1
        for p in pessoas:
            self.fontes_pessoa[p][m.fonte] += 1
        for c in m.cadastro:
            alvo = [c["pessoa"]] if c.get("pessoa") else pessoas
            self._cadastro(c, [p for p in alvo if self._pessoa_valida(p)], m.fonte)
        if m.texto_atendente:
            for n in saudacoes_atendente(m.texto_atendente):
                for p in pessoas:
                    if p[0] == "tel" and (nn := T.nome_de_pessoa(n, permitir_um=True)):
                        self._ev(p, "nome", T.sem_acento(nn), nn, "saudacao_atendente", m.fonte, m.msg_id, f"atendente: Olá {nn}")
        if not m.texto and not m.nome_perfil:
            return
        texto = T.html_para_texto(m.texto) if m.html else m.texto
        if m.fonte == "bitrix_email":
            for nome, email in T.cabecalhos_remetente(texto):
                p = ("email", email)
                if self._pessoa_valida(p) and not CAIXA_SISTEMA.match(email):
                    self._ev(p, "nome", T.sem_acento(nome), nome, "cabecalho", m.fonte, m.msg_id, f"De: {nome}")
                    if p not in pessoas:
                        self.fontes_pessoa[p]["cabecalho_citado"] += 1
            if not m.autor_cliente:
                topo, _ = T.separar_citacao(texto)
                for c in T.achar_cnpjs(topo):
                    self.cnpj_saida[c] += 1
                return
            if MASSA.search(texto) or all(CAIXA_SISTEMA.match(p[1]) for p in pessoas if p[0] == "email"):
                self.cont["email_massa_ou_sistema"] += 1
                return
            self._email_cliente(m, texto, pessoas)
        else:
            self._chat_cliente(m, texto, pessoas)

    def _cadastro(self, c, pessoas, fonte):
        tipo = "cadastro_zapp" if c.get("tipo") == "zapp" else "cadastro_bitrix"
        msg = f"cad:{c.get('tipo')}:{c.get('id')}"
        for p in pessoas:
            if c.get("tipo") in ("lead", "contato") and c.get("id"):
                self.bitrix_ids[p].add(f"{c['tipo']}:{c['id']}")
            if (n := T.nome_de_pessoa(c.get("nome"), permitir_um=True)) and not (p[0] == "email" and CAIXA_SISTEMA.match(p[1])):
                self._ev(p, "nome", T.sem_acento(n), n, tipo, fonte, msg, f"cadastro: {n}")
            if (cid := self.ind.por_bitrix_id(c.get("bitrix_company_id"))):
                self._ev(p, "empresa", cid, self.ind.emp[cid]["nome_crm"] or "", tipo, fonte, msg, "cadastro: empresa do Bitrix")
            elif c.get("empresa"):
                self._empresa_txt(p, c["empresa"], tipo, fonte, msg, f"cadastro: {c['empresa']}")
            if (cg := T.detectar_cargo(c.get("cargo"))):
                self._ev(p, "cargo", T.sem_acento(cg), cg, tipo, fonte, msg, f"cadastro: {cg}")

    def _remetente(self, pessoas, sig):
        emails = [p for p in pessoas if p[0] == "email"]
        if len(emails) == 1:
            return emails[0]
        hit = [p for p in emails if p[1] in sig["emails"]]
        if len(hit) == 1:
            return hit[0]
        if sig["nome"]:
            toks = set(T.sem_acento(sig["nome"]).split()) - T.CONECTORES
            hit = [p for p in emails if toks & set(re.split(r"[._-]", p[1].split("@")[0]))]
            if len(hit) == 1:
                return hit[0]
        return None

    def _email_cliente(self, m, texto, pessoas):
        topo, _ = T.separar_citacao(texto)
        topo = T.tirar_rodape_legal(topo)
        sig = T.ler_assinatura(T.bloco_assinatura(topo))
        rem = self._remetente(pessoas, sig)
        self.cont["email_cliente"] += 1
        self.cont["email_com_remetente"] += bool(rem)
        alvos = [rem] if rem else []
        if rem:
            self.texto_cliente[rem] = max(self.texto_cliente.get(rem, 0), min(len(topo), 1200))
            if len(topo) > len(self.trechos.get(rem, "")):
                self.trechos[rem] = topo[-1200:]  # fim da parte nova: onde fica a assinatura
        dom_sig = {T.dominio(x) for x in sig["emails"] + sig["sites"]}
        mesmos_dom = [p for p in pessoas if p[0] == "email" and T.dominio(p[1]) in dom_sig]
        for p in alvos:
            if not CAIXA_SISTEMA.match(p[1]):
                if sig["nome"]:
                    self._ev(p, "nome", T.sem_acento(sig["nome"]), sig["nome"], "assinatura", m.fonte, m.msg_id, sig["prova"].get("nome"))
                if sig["cargo"]:
                    self._ev(p, "cargo", T.sem_acento(sig["cargo"]), sig["cargo"], "assinatura", m.fonte, m.msg_id, sig["prova"].get("cargo"))
        for p in alvos or mesmos_dom:
            for txt in sig["empresas"]:
                self._empresa_txt(p, txt, "assinatura", m.fonte, m.msg_id, sig["prova"].get("empresas", {}).get(txt))
            for s in sig["sites"]:
                cid, q = self.ind.por_dominio_txt(s)
                if cid:
                    self._ev(p, "empresa", cid, self.ind.emp[cid]["nome_crm"] or "", "site_assinatura", m.fonte, m.msg_id, s, q)
            for c in T.achar_cnpjs(topo):
                cid, q = self.ind.por_cnpj_txt(c)
                if cid:
                    self._ev(p, "empresa", cid, self.ind.emp[cid]["nome_crm"] or "", "cnpj", m.fonte, m.msg_id, f"CNPJ {c}", q)
                else:
                    self.cont["cnpj_fora_do_singu"] += 1
            for a in T.autoapresentacoes(topo, lambda t: self.ind.casar_nome(t)[0] is not None):
                self._auto(p, a, m)
        if rem:  # telefone na assinatura do remetente: liga e-mail <-> telefone
            for tel in sig["telefones"]:
                pt = ("tel", T.chave_tel(tel))
                self.ligacoes[rem].add(pt)
                self.ligacoes[pt].add(rem)
                self.cont["tel_assinatura"] += 1
                self._ligar_tel(pt, rem, sig, m, celular=T.eh_celular(tel))

    def _ligar_tel(self, pt, rem, sig, m, celular):
        self.fontes_pessoa[pt]["assinatura_email"] += 1
        if celular and sig["nome"] and not CAIXA_SISTEMA.match(rem[1]):
            self._ev(pt, "nome", T.sem_acento(sig["nome"]), sig["nome"], "assinatura_email", m.fonte, m.msg_id, sig["prova"].get("nome"))
            if sig["cargo"]:
                self._ev(pt, "cargo", T.sem_acento(sig["cargo"]), sig["cargo"], "assinatura_email", m.fonte, m.msg_id, sig["prova"].get("cargo"))
        for txt in sig["empresas"]:
            self._empresa_txt(pt, txt, "assinatura_email", m.fonte, m.msg_id, sig["prova"].get("empresas", {}).get(txt))
        cid, q = self.ind.por_dominio_txt(rem[1])
        if cid:
            self._ev(pt, "empresa", cid, self.ind.emp[cid]["nome_crm"] or "", "assinatura_email", m.fonte, m.msg_id,
                     f"telefone na assinatura de @{T.dominio(rem[1])}", q)

    def _auto(self, p, a, m):
        if a["nome"]:
            self._ev(p, "nome", T.sem_acento(a["nome"]), a["nome"], "autoapresentacao", m.fonte, m.msg_id, a["prova"])
        if a["cargo"]:
            self._ev(p, "cargo", T.sem_acento(a["cargo"]), a["cargo"], "autoapresentacao", m.fonte, m.msg_id, a["prova"])
        if a["empresa"]:
            self._empresa_txt(p, a["empresa"], "autoapresentacao", m.fonte, m.msg_id, a["prova"])

    def _chat_cliente(self, m, texto, pessoas):
        if m.nome_perfil:
            perf, tp = T.separar_nome_perfil(m.nome_perfil), m.tipo_perfil
            for p in pessoas:
                if perf["nome"]:
                    self._ev(p, "nome", T.sem_acento(perf["nome"]), perf["nome"], tp, m.fonte, m.msg_id, f"perfil: {m.nome_perfil}")
                if perf["cargo"]:
                    self._ev(p, "cargo", T.sem_acento(perf["cargo"]), perf["cargo"], tp, m.fonte, m.msg_id, f"perfil: {m.nome_perfil}")
                for txt in perf["empresas"]:
                    self._empresa_txt(p, txt, tp, m.fonte, m.msg_id, f"perfil: {m.nome_perfil}")
        if not m.texto:
            return
        for p in pessoas:
            self.texto_cliente[p] = max(self.texto_cliente.get(p, 0), min(len(texto), 1200))
            if len(texto) > len(self.trechos.get(p, "")):
                self.trechos[p] = texto[:1200]  # começo da conversa: onde o cliente se apresenta
            for a in T.autoapresentacoes(texto, lambda t: self.ind.casar_nome(t)[0] is not None):
                self._auto(p, a, m)
            for c in T.achar_cnpjs(texto):
                cid, q = self.ind.por_cnpj_txt(c)
                if cid:
                    self._ev(p, "empresa", cid, self.ind.emp[cid]["nome_crm"] or "", "cnpj", m.fonte, m.msg_id, f"CNPJ {c}", q)
            for e in {x for x in (T.normalizar_email(y) for y in T.RE_EMAIL.findall(texto)) if x}:
                if T.dominio(e) in NOSSOS_DOMINIOS:
                    continue
                self.ligacoes[p].add(("email", e))
                cid, q = self.ind.por_dominio_txt(e)
                if cid:
                    self._ev(p, "empresa", cid, self.ind.emp[cid]["nome_crm"] or "", "email_citado", m.fonte, m.msg_id, f"e-mail @{T.dominio(e)}", q)

    def finalizar(self) -> dict[tuple, dict]:
        nossos = {c for c, n in self.cnpj_saida.items() if n >= 3}
        pessoas = set(self.fontes_pessoa) | set(self.evs)
        res = {}
        for p in pessoas:
            if p[0] == "email" and not CAIXA_SISTEMA.match(p[1]):
                cid, q = self.ind.por_dominio_txt(p[1])
                if cid:
                    self.evs[p].append(Evidencia("empresa", cid, self.ind.emp[cid]["nome_crm"] or "", "dominio", "endereco_email",
                                                 "dominio", T.prova(f"e-mail @{T.dominio(p[1])}"), q))
            evs = [e for e in self.evs.get(p, []) if not (e.tipo == "cnpj" and re.sub(r"\D", "", e.prova) in nossos)]
            res[p] = consolidar_pessoa(evs)
        self.cont["cnpj_nossos_descartados"] = len(nossos)
        return res


def main() -> int:
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("--saida", type=Path, default=TMP / "extrator-conversas/simulacao")
    ap.add_argument("--cache-bitrix", type=Path, default=TMP / "bitrix-atividades/cache")
    ap.add_argument("--cache-chats", type=Path, default=TMP / "extrator-conversas/cache/chats_bitrix.jsonl.gz")
    ap.add_argument("--baixar-chats", action="store_true", help="baixa (só leitura) o texto dos chats do Bitrix antes")
    ap.add_argument("--cache-zapp", type=Path, default=TMP / "extrator-conversas/cache/zapp")
    ap.add_argument("--cache-whaticket", type=Path, default=TMP / "extrator-conversas/cache/whaticket")
    ap.add_argument("--baixar-whaticket", action="store_true", help="baixa (só GET) atendimentos e mensagens do WhaTicket antes")
    ap.add_argument("--whaticket-json", type=Path, default=TMP / "whaticket/whaticket_contacts_raw.json")
    ap.add_argument("--whaticket-acoes", type=Path, default=TMP / "whaticket/simulacao/acoes.csv")
    ap.add_argument("--ia", action="store_true", help="só estima casos/tokens da etapa de IA (nunca chama IA)")
    ap.add_argument("--ia-executar", action="store_true",
                    help="roda a IA (Haiku em todos os casos sem resposta; Sonnet nos difíceis) via Message Batches; exige ANTHROPIC_API_KEY")
    ap.add_argument("--ia-teto-usd", type=float, default=15.0)
    ap.add_argument("--ia-provedor", choices=["anthropic", "copilot"], default="anthropic",
                    help="copilot: portão local do Copilot, só DeepSeek-V4.1-Flash, um nível só (ia_copilot.py)")
    ap.add_argument("--pasta-ia", type=Path, default=TMP / "extrator-conversas/ia")
    ap.add_argument("--aplicar", action="store_true", help="grava no Singu (só alta, só vazio)")
    ap.add_argument("--ia-alvo", choices=["whaticket-sem-empresa"], help="IA nos contatos do WhaTicket sem empresa/nome válido")
    ap.add_argument("--arquivo-whaticket", type=Path, default=Path.home() / "projetos/_arquivos/whaticket")
    ap.add_argument("--ia-max-chars", type=int, default=4000, help="tamanho máximo do trecho por contato (modo --ia-alvo)")
    ap.add_argument("--aplicar-media", action="store_true", help="grava --candidatos (alta + média, só vazio); não extrai")
    ap.add_argument("--candidatos", type=Path, help="candidatos.csv para --aplicar-media (padrão: --saida/candidatos.csv)")
    a = ap.parse_args()
    url_db = os.environ.get("SINGU_DB_URL")
    if not url_db:
        print("SINGU_DB_URL ausente", file=sys.stderr)
        return 2
    if a.aplicar_media:
        import psycopg

        linhas = CW.ler_candidatos(a.candidatos or a.saida / "candidatos.csv")
        with psycopg.connect(url_db) as conn:
            print(aplicar_candidatos(conn, linhas), file=sys.stderr)
        return 0
    if a.baixar_chats:
        url_b = os.environ.get("BITRIX_MCP_URL") or os.environ.get("BITRIX_WEBHOOK_URL")
        if not url_b:
            print("--baixar-chats exige BITRIX_MCP_URL ou BITRIX_WEBHOOK_URL", file=sys.stderr)
            return 2
        print(baixar_chats(url_b, a.cache_bitrix, a.cache_chats), file=sys.stderr)
    if a.baixar_whaticket:
        print(baixar_whaticket(a.cache_whaticket), file=sys.stderr)
    import psycopg

    with psycopg.connect(url_db) as conn:
        conn.execute("set default_transaction_read_only = on" if not a.aplicar else "select 1")
        singu = carregar_singu(conn)
        alvos = carregar_alvos(conn) if a.ia_alvo else []
    ind = IndiceEmpresas(singu["empresas"], singu["emails_empresa"], singu["cidades"])
    fontes = [FonteBitrixAtividades(a.cache_bitrix, a.cache_chats), FonteZapp(cache=a.cache_zapp), FonteWhaticket(a.cache_whaticket)]
    ex = Extrator(ind)
    for f in fontes:
        for m in f.mensagens():
            ex.processar(m)
    resultados = ex.finalizar()
    if a.ia_alvo:
        return modo_whaticket(a, ex, ind, singu, alvos)
    ia_info = None
    if a.ia_executar:
        ia_info = etapa_ia(ex, resultados, ind, a)
        resultados = ex.finalizar()
        ia_info["depois"] = _contagem(resultados)
    a.saida.mkdir(parents=True, exist_ok=True)
    linhas = montar_linhas(resultados, ex, singu, ind)
    escrever_csv(a.saida / "pessoas.csv", linhas)
    wt = cruzar_whaticket(linhas, a.whaticket_json, a.whaticket_acoes, a.saida / "descobertas_whaticket.csv")
    plano = [ln for ln in linhas if ln["aplicavel"]]
    gravados = None
    if a.aplicar:
        with psycopg.connect(url_db) as conn:
            gravados = aplicar(conn, plano)
    escrever_relatorio(a.saida / "RELATORIO.md", linhas, ex, fontes, wt, plano, gravados, a.ia, ind, ia_info)
    print(f"pessoas: {len(linhas)} · relatório: {a.saida / 'RELATORIO.md'}", file=sys.stderr)
    return 0


def modo_whaticket(a, ex: Extrator, ind: IndiceEmpresas, singu: dict, alvos: list[dict]) -> int:
    arquivo = ArquivoWhaticket(a.arquivo_whaticket)
    cliente = None
    if a.ia_executar:
        from ia_copilot import cliente_ia
        cliente = cliente_ia(a.ia_provedor)
    r = etapa_whaticket(ex, ind, alvos, arquivo, a, cliente)
    linhas, cont = CW.montar_candidatos(alvos, ex.finalizar(), r["extra"], singu, ind)
    a.saida.mkdir(parents=True, exist_ok=True)
    os.chmod(a.saida, 0o700)
    CW.escrever_csv(a.saida / "candidatos.csv", linhas)
    am = CW.amostra(linhas, alvos, arquivo)
    CW.escrever_csv(a.saida / "amostra_revisao.csv", am, list(am[0]) if am else CW.COLS)
    CW.escrever_relatorio(a.saida / "RELATORIO.md", cont, r["info"], len(alvos))
    print(f"alvos: {len(alvos)} · candidatos: {len(linhas)} · relatório: {a.saida / 'RELATORIO.md'}", file=sys.stderr)
    return 0


def _contagem(resultados) -> dict:
    return {c: dict(Counter((r.get(c) or {}).get("conf") or "nenhuma" for r in resultados.values())) for c in ("empresa", "nome", "cargo")}


def etapa_ia(ex: Extrator, resultados: dict, ind: IndiceEmpresas, a) -> dict:
    """Haiku em todos os casos sem empresa alta/média; Sonnet nos difíceis. Respostas viram evidência fraca."""
    from ia_conversas import EtapaIA, TetoExcedido, custo_estimado
    from ia_copilot import cliente_ia

    antes = _contagem(resultados)
    etapa = EtapaIA(cliente_ia(a.ia_provedor), a.pasta_ia, a.ia_teto_usd)
    casos = {p: t for p, t in ex.trechos.items() if t.strip() and p in resultados
             and (resultados[p].get("empresa") or {}).get("conf") not in ("alta", "média")}
    info = {"casos_haiku": len(casos), "antes": antes}

    def evidencias(respostas, nivel):
        tipo, n = f"ia_{nivel}", Counter()
        for p, r in respostas.items():
            prova = T.prova(r.get("prova") or "")
            if (nome := T.nome_de_pessoa(r.get("nome"), permitir_um=True)):
                ex._ev(p, "nome", T.sem_acento(nome), nome, tipo, "ia", f"ia:{nivel}", prova)
                n["nome"] += 1
            if r.get("empresa") and ex._empresa_txt(p, r["empresa"], tipo, "ia", f"ia:{nivel}", prova):
                n["empresa"] += 1
            if (cargo := T.detectar_cargo(r.get("cargo"))):
                ex._ev(p, "cargo", T.sem_acento(cargo), cargo, tipo, "ia", f"ia:{nivel}", prova)
                n["cargo"] += 1
        return dict(n)

    try:
        haiku = etapa.rodar("haiku", casos)
        info["evidencias_haiku"] = evidencias(haiku, "haiku")
        dificeis = {}
        for p, t in casos.items():
            r = haiku.get(p)
            det = resultados.get(p) or {}
            conflito = any((det.get(c) or {}).get("conflito") for c in ("empresa", "nome"))
            ambigua = bool(r and r.get("empresa") and ind.casar_nome(r["empresa"])[1] != "exata")
            if not r or r.get("confianca") in ("baixa", "nenhuma") or conflito or ambigua:
                dificeis[p] = t
        # se não couber no teto, corta os casos com menos texto (menos chance de resposta)
        ordem = sorted(dificeis, key=lambda p: -len(dificeis[p]))
        restante = a.ia_teto_usd - etapa.total_gasto()
        while ordem and custo_estimado("claude-sonnet-5-5", [dificeis[p] for p in ordem]) > restante * 0.95:
            ordem = ordem[: int(len(ordem) * 0.9)]
        info["casos_sonnet_dificeis"], info["casos_sonnet_enviados"] = len(dificeis), len(ordem)
        sonnet = etapa.rodar("sonnet", {p: dificeis[p] for p in ordem}) if ordem else {}
        info["evidencias_sonnet"] = evidencias(sonnet, "sonnet")
    except TetoExcedido as e:
        info["abortado"] = str(e)
    info["gasto"] = etapa.gasto
    info["gasto_total_usd"] = round(etapa.total_gasto(), 4)
    return info


def montar_linhas(resultados, ex, singu, ind) -> list[dict]:
    linhas = []
    for p, r in resultados.items():
        contatos = set()
        if p[0] == "email":
            contatos |= singu["contato_por_email"].get(p[1], set())
        elif p[0] == "tel":
            contatos |= singu["contato_por_tel"].get(p[1], set())
        for b in ex.bitrix_ids.get(p, ()):
            if b.startswith("contato:") and (c := singu["contato_por_bitrix"].get(b.split(":")[1])):
                contatos.add(c)
        contato = singu["contatos"][next(iter(contatos))] if len(contatos) == 1 else None
        ln = {"chave_tipo": p[0], "chave": p[1], "fontes": "+".join(sorted(ex.fontes_pessoa.get(p, {}))),
              "n_mensagens": sum(ex.fontes_pessoa.get(p, Counter()).values()),
              "contato_singu": next(iter(contatos)) if len(contatos) == 1 else ("varios" if contatos else ""),
              "bitrix": " ".join(sorted(ex.bitrix_ids.get(p, ()))),
              "ligado_a": " ".join(sorted(f"{t}:{v}" for t, v in ex.ligacoes.get(p, ()))),
              "texto_cliente": ex.texto_cliente.get(p, 0)}
        aplic = {}
        for campo in ("nome", "empresa", "cargo"):
            pr = r.get(campo)
            st = comparar(campo, pr, contato, ind.raiz)
            ln.update({f"{campo}": (pr or {}).get("exibir", ""), f"{campo}_conf": (pr or {}).get("conf", ""),
                       f"{campo}_tipo": (pr or {}).get("tipos", ""), f"{campo}_fontes": (pr or {}).get("fontes", ""),
                       f"{campo}_n": (pr or {}).get("n", 0), f"{campo}_prova": (pr or {}).get("prova", ""),
                       f"{campo}_conflito": "sim" if (pr or {}).get("conflito") else "", f"{campo}_status": st})
            if campo == "empresa":
                ln["company_id"] = (pr or {}).get("valor", "")
            if contato and pr and pr["conf"] == ALTA and st == "preenche_vazio":
                aplic[campo] = {"valor": pr["valor"] if campo == "empresa" else pr["exibir"], "tipo": pr["tipos"],
                                "n": pr["n"], "prova": pr["prova"]}
        ln["aplicavel"] = aplic
        linhas.append(ln)
    linhas.sort(key=lambda x: (x["chave_tipo"], x["chave"]))
    return linhas


def escrever_csv(arq: Path, linhas: list[dict]) -> None:
    cols = [k for k in linhas[0] if k != "aplicavel"] + ["aplicar"] if linhas else []
    with arq.open("w", newline="", encoding="utf-8") as f:
        w = csv.DictWriter(f, fieldnames=cols)
        w.writeheader()
        for ln in linhas:
            w.writerow({**{k: v for k, v in ln.items() if k != "aplicavel"}, "aplicar": "+".join(sorted(ln["aplicavel"]))})


def cruzar_whaticket(linhas, arq_json: Path, arq_acoes: Path, destino: Path) -> dict:
    """Números do WhaTicket que ganham empresa/nome/cargo por esta via + arquivo de descobertas."""
    if not arq_json.exists():
        return {"situacao": "sem export do WhaTicket"}
    contatos = json.loads(arq_json.read_text(encoding="utf-8"))
    grupo_por_id = {}
    if arq_acoes.exists():
        with arq_acoes.open(encoding="utf-8") as f:
            grupo_por_id = {r["whaticket_id"]: r["grupo"] for r in csv.DictReader(f)}
    chaves, grupo_chave = set(), {}
    for c in contatos:
        if c.get("isGroup") or not (k := T.chave_tel(c.get("number"))):
            continue
        chaves.add(k)
        if g := grupo_por_id.get(str(c.get("id"))):
            grupo_chave.setdefault(k, g)
    por_tel = {ln["chave"]: ln for ln in linhas if ln["chave_tipo"] == "tel"}
    cont, saida = Counter(), []
    for k in sorted(chaves):
        ln = por_tel.get(k)
        if not ln:
            continue
        cont["com_conversa_ou_assinatura"] += 1
        for campo in ("empresa", "nome", "cargo"):
            if ln[f"{campo}_conf"]:
                cont[f"{campo}_{ln[f'{campo}_conf']}"] += 1
                if campo == "empresa" and ORDEM[ln["empresa_conf"]] >= ORDEM[MEDIA]:
                    cont[f"empresa_media+_grupo_{grupo_chave.get(k, 'sem_simulacao')}"] += 1
        if ln["empresa_conf"] or ln["nome_conf"] or ln["cargo_conf"]:
            saida.append({"chave": k, "company_id": ln["company_id"], "empresa_conf": ln["empresa_conf"],
                          "empresa_fonte": ln["empresa_tipo"], "empresa_n": ln["empresa_n"], "empresa_prova": ln["empresa_prova"],
                          "nome": ln["nome"], "nome_conf": ln["nome_conf"], "nome_fonte": ln["nome_tipo"],
                          "cargo": ln["cargo"], "cargo_conf": ln["cargo_conf"], "cargo_fonte": ln["cargo_tipo"],
                          "contato_singu": ln["contato_singu"]})
    with destino.open("w", newline="", encoding="utf-8") as f:
        w = csv.DictWriter(f, fieldnames=list(saida[0]) if saida else ["chave"])
        w.writeheader()
        w.writerows(saida)
    return {"situacao": "ok", "numeros": len(chaves), "linhas_arquivo": len(saida), **cont}


if __name__ == "__main__":
    sys.exit(main())
