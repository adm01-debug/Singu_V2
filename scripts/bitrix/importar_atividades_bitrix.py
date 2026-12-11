#!/usr/bin/env python3
"""Importa as atividades do Bitrix24 (crm.activity: ligações, e-mails, reuniões, tarefas, chats)
para public.interactions do Singu.

Etapas:
  --baixar   lê o Bitrix e grava o cache local (JSONL.gz), retomável; não toca no Singu.
  (padrão)   SIMULAÇÃO: lê o cache e o Singu (só SELECT) e escreve RELATORIO.md + acoes.csv.
  --aplicar  grava em lotes (uma transação por lote). Exige o índice único parcial em
             interactions(bitrix_activity_id) (migration 20261208150100); sem ele recusa.

Regras:
- Idempotente pela chave bitrix_activity_id: o que já existe no Singu é pulado.
- Vínculo: dono direto (contato/empresa); lead/negócio pelo CONTACT_ID/COMPANY_ID convertido;
  COMMUNICATIONS; por último, o contato/empresa do lead já ligado no Singu (public.leads.contact_id/company_id,
  ligar_leads_bitrix.py). Contato achado herda a empresa dele. Sem contato e sem empresa = órfã, não entra
  (CHECK chk_interaction_target). Lead/negócio ficam em metadata.bitrix (lead_id) e metadata.lead_singu_id.
- Os 15 triggers de interactions NÃO disparam: cada lote roda com
  SET LOCAL session_replication_role = replica (só nesta sessão). Por isso o script preenche os
  pares que os triggers espelhariam (type/channel, direction/initiated_by, title/assunto,
  content/conteudo, duration/duracao_segundos) e valida as FKs antes (contato, empresa, usuário).
- created_at = data da atividade (o app ordena a linha do tempo por created_at).
- status: "concluido", exceto tarefa/nota em aberto no Bitrix ("pendente" + data_agendada = prazo).
  Nada entra com follow-up ligado (follow_up_required/requer_followup ficam no padrão false).
- Anexos: só a referência (id do arquivo) em anexos/metadata; nada é baixado.
- Rastro: metadata.importacao_bitrix = {em, versao}. Relatório e CSV não levam conteúdo.

Variáveis: SINGU_DB_URL; para --baixar, BITRIX_MCP_URL (ou BITRIX_WEBHOOK_URL).
"""
from __future__ import annotations

import argparse
import csv
import datetime as dt
import gzip
import json
import os
import sys
import threading
import time
from collections import Counter, defaultdict
from pathlib import Path

import atividades_bitrix_mapa as mapa
from importar_ficha_pessoal_bitrix import b24  # cliente do Bitrix (webhook ou servidor MCP)

USUARIO_IMPORTACAO = "0b7c504d-b3d9-4144-b6b5-40a57b84feef"  # profile "Admin Promo Brindes"
VERSAO = 1
SELECT = ["ID", "OWNER_TYPE_ID", "OWNER_ID", "TYPE_ID", "PROVIDER_ID", "PROVIDER_TYPE_ID", "SUBJECT",
          "DESCRIPTION", "DESCRIPTION_TYPE", "DIRECTION", "START_TIME", "END_TIME", "CREATED",
          "DEADLINE", "COMPLETED", "STATUS", "RESPONSIBLE_ID", "AUTHOR_ID", "COMMUNICATIONS", "FILES",
          "WEBDAV_ELEMENTS", "ORIGIN_ID", "ASSOCIATED_ENTITY_ID", "PRIORITY"]
COLUNAS = ["contact_id", "company_id", "user_id", "channel", "direction", "initiated_by", "type", "status",
           "assunto", "title", "conteudo", "content", "data_interacao", "data_agendada", "created_at",
           "updated_at", "duracao_segundos", "duration", "usuario_responsavel_id", "metadata", "anexos",
           "external_id", "source_system", "bitrix_activity_id"]


# ── Bitrix -> cache ──────────────────────────────────────────────────────────
def _gz_linhas(arq: Path):
    if arq.exists():
        with gzip.open(arq, "rt", encoding="utf-8") as f:
            for ln in f:
                if ln.strip():
                    yield json.loads(ln)


def _baixar_faixa(url: str, cache: Path, n: int, lo: int, hi: int, log) -> None:
    estado = cache / f"atividades_{n:02d}.estado"
    ultimo = int(estado.read_text()) if estado.exists() else lo
    while True:
        r = b24(url, "crm.activity.list", {"order": {"ID": "ASC"}, "select": SELECT, "start": -1,
                                           "filter": {">ID": ultimo, "<=ID": hi}})["result"]
        if not r:
            log(f"faixa {n}: fim em {ultimo}")
            return
        with gzip.open(cache / f"atividades_{n:02d}.jsonl.gz", "at", encoding="utf-8") as f:
            f.writelines(json.dumps(x, ensure_ascii=False) + "\n" for x in r)
        ultimo = int(r[-1]["ID"])
        estado.write_text(str(ultimo))
        log(f"faixa {n}: até {ultimo}/{hi}")


def _baixar_simples(url: str, metodo: str, params: dict, arq: Path) -> int:
    """Lista paginada por ID (crm.lead/crm.deal) ou por start (user.get) para um JSONL.gz."""
    itens, ultimo, start = [], 0, 0
    while True:
        if metodo == "user.get":
            r = b24(url, metodo, {**params, "start": start})
            itens += r["result"]
            start = r.get("next")
            if not start:
                break
        else:
            r = b24(url, metodo, {**params, "order": {"ID": "ASC"}, "filter": {">ID": ultimo}, "start": -1})["result"]
            if not r:
                break
            itens += r
            ultimo = int(r[-1]["ID"])
    with gzip.open(arq, "wt", encoding="utf-8") as f:
        f.writelines(json.dumps(x, ensure_ascii=False) + "\n" for x in itens)
    return len(itens)


def baixar(url: str, cache: Path, paralelo: int) -> None:
    cache.mkdir(parents=True, exist_ok=True)
    trava = threading.Lock()

    def log(msg):
        with trava:
            print(f"{time.strftime('%H:%M:%S')} {msg}", file=sys.stderr, flush=True)

    t0 = time.time()
    for metodo, params, nome in (
            ("crm.lead.list", {"select": ["ID", "CONTACT_ID", "COMPANY_ID", "STATUS_ID"]}, "leads"),
            ("crm.deal.list", {"select": ["ID", "CONTACT_ID", "COMPANY_ID"]}, "negocios"),
            ("user.get", {"FILTER": {}}, "usuarios_bruto")):
        log(f"{nome}: {_baixar_simples(url, metodo, params, cache / f'{nome}.jsonl.gz')}")
    # usuários: só ID, e-mail e ativo (o resto é dado pessoal que o importador não usa)
    us = [{"ID": u.get("ID"), "EMAIL": (u.get("EMAIL") or "").strip().lower(), "ACTIVE": u.get("ACTIVE")}
          for u in _gz_linhas(cache / "usuarios_bruto.jsonl.gz")]
    with gzip.open(cache / "usuarios.jsonl.gz", "wt", encoding="utf-8") as f:
        f.writelines(json.dumps(u) + "\n" for u in us)
    (cache / "usuarios_bruto.jsonl.gz").unlink()

    topo = b24(url, "crm.activity.list", {"order": {"ID": "DESC"}, "select": ["ID"], "start": 0})
    max_id, total = int(topo["result"][0]["ID"]), topo.get("total")
    (cache / "fonte.json").write_text(json.dumps({"total_bitrix": total, "max_id": max_id,
                                                   "inicio": dt.datetime.now(dt.timezone.utc).isoformat()}))
    passo = max_id // paralelo + 1
    ths = [threading.Thread(target=_baixar_faixa, args=(url, cache, n, n * passo, min((n + 1) * passo, max_id), log))
           for n in range(paralelo)]
    for t in ths:
        t.start()
    for t in ths:
        t.join()
    log(f"baixado em {time.time() - t0:.0f}s (total no Bitrix: {total})")


def ler_cache(cache: Path) -> tuple[dict, dict, dict, dict]:
    atividades = {}
    for arq in sorted(cache.glob("atividades_*.jsonl.gz")):
        for a in _gz_linhas(arq):
            atividades[int(a["ID"])] = a  # retomada pode repetir a última página: o dict deduplica
    leads = {int(x["ID"]): x for x in _gz_linhas(cache / "leads.jsonl.gz")}
    negocios = {int(x["ID"]): x for x in _gz_linhas(cache / "negocios.jsonl.gz")}
    usuarios = {int(x["ID"]): x for x in _gz_linhas(cache / "usuarios.jsonl.gz")}
    return atividades, leads, negocios, usuarios


# ── Bitrix -> linha de interactions ──────────────────────────────────────────
def montar(atv: dict, cid, comp, resp_singu, agora: str, lead_singu_id: str | None = None) -> dict:
    """Linha pronta para o INSERT (já com os pares que os triggers espelhariam). interactions não tem coluna de
    lead: o lead do Bitrix fica em metadata.bitrix.lead_id e o public.leads.id em metadata.lead_singu_id."""
    tipo, canal = mapa.tipo_canal(atv)
    direction, iniciado = mapa.direcao(atv)
    quando = mapa.data_interacao(atv)
    texto = mapa.texto_simples(atv.get("DESCRIPTION"), atv.get("DESCRIPTION_TYPE"))
    dur = mapa.duracao_segundos(atv, tipo)
    # Só tarefa/nota em aberto continua "pendente". E-mail recebido não lido, ligação perdida e chat
    # sem fechamento no Bitrix (COMPLETED=N) são histórico, não pendência: entram "concluido" e o
    # COMPLETED original fica em metadata.bitrix.completed.
    concluida = atv.get("COMPLETED") == "Y" or tipo != "note"
    tit = mapa.assunto(atv, tipo)
    arqs = mapa.anexos(atv)
    meta = {
        "importacao_bitrix": {"em": agora, "versao": VERSAO},
        "bitrix": {k: v for k, v in {
            "activity_id": int(atv["ID"]), "dono": mapa.DONO.get(str(atv.get("OWNER_TYPE_ID")), str(atv.get("OWNER_TYPE_ID"))),
            "dono_id": mapa._int(atv.get("OWNER_ID")), "type_id": atv.get("TYPE_ID"),
            "provider_id": atv.get("PROVIDER_ID"), "provider_type_id": atv.get("PROVIDER_TYPE_ID"),
            "direction": atv.get("DIRECTION"), "completed": atv.get("COMPLETED"), "status": atv.get("STATUS"),
            "responsavel_id": mapa._int(atv.get("RESPONSIBLE_ID")), "autor_id": mapa._int(atv.get("AUTHOR_ID")),
            "criado": atv.get("CREATED"), "fim": atv.get("END_TIME"), "prazo": atv.get("DEADLINE"),
            "origin_id": atv.get("ORIGIN_ID") or None, "comunicacoes": mapa.comunicacoes(atv) or None,
            "anexos": len(arqs) or None, "lead_id": (mapa.leads_da_atividade(atv) or [None])[0]}.items() if v not in (None, "")},
    }
    if lead_singu_id:
        meta["lead_singu_id"] = lead_singu_id
    return {
        "contact_id": cid, "company_id": comp, "user_id": USUARIO_IMPORTACAO,
        "channel": canal, "direction": direction, "initiated_by": iniciado, "type": tipo,
        "status": "concluido" if concluida else "pendente",
        "assunto": tit, "title": tit, "conteudo": texto or None, "content": texto or None,
        "data_interacao": quando, "data_agendada": None if concluida else mapa.data(atv.get("DEADLINE")),
        "created_at": quando, "updated_at": agora,
        "duracao_segundos": dur, "duration": dur,
        "usuario_responsavel_id": resp_singu, "metadata": meta, "anexos": arqs,
        "external_id": f"bitrix24:activity:{atv['ID']}", "source_system": mapa.FONTE,
        "bitrix_activity_id": int(atv["ID"]),
    }


# ── Singu (só leitura, exceto --aplicar) ─────────────────────────────────────
def mapas_singu(conn) -> tuple[dict, dict, dict, set, bool]:
    contato = {}
    for bid, cid, comp in conn.execute(
            "select bitrix_contact_id, id::text, company_id::text from public.contacts "
            "where deleted_at is null and coalesce(is_duplicate,false)=false and bitrix_contact_id is not null "
            "order by created_at"):
        contato.setdefault(int(bid), (cid, comp))
    empresa = {}
    for bid, cid in conn.execute(
            "select bitrix_company_id, id::text from public.companies where deleted_at is null "
            "and bitrix_company_id is not null order by created_at"):
        empresa.setdefault(int(bid), cid)
    usuario = {e.strip().lower(): i for i, e in conn.execute(
        "select id, email from public.users where email is not null")}
    existentes = {r[0] for r in conn.execute(
        "select bitrix_activity_id from public.interactions where bitrix_activity_id is not null")}
    unico = conn.execute(
        "select exists (select 1 from pg_index i join pg_attribute a on a.attrelid=i.indrelid "
        "and a.attnum = any(i.indkey) where i.indrelid='public.interactions'::regclass and i.indisunique "
        "and i.indnatts=1 and a.attname='bitrix_activity_id')").fetchone()[0]
    return contato, empresa, usuario, existentes, unico


def leads_singu(conn) -> tuple[dict, dict]:
    """Leads do Bitrix já ligados no Singu: bitrix_lead_id -> (contact_id, company_id) e -> leads.id.
    Só contato/empresa vivos (com replica a FK não é checada); empresa vazia herda a do contato."""
    vinculo, ids = {}, {}
    for bid, lid, cid, comp in conn.execute(
            "select l.bitrix_lead_id, l.id::text, c.id::text, coalesce(e.id, ec.id)::text from public.leads l "
            "left join public.contacts c on c.id = l.contact_id and c.deleted_at is null "
            "left join public.companies e on e.id = l.company_id and e.deleted_at is null "
            "left join public.companies ec on ec.id = c.company_id and ec.deleted_at is null "
            "where l.bitrix_lead_id is not null and l.deleted_at is null"):
        ids[int(bid)] = lid
        if cid or comp:
            vinculo[int(bid)] = (cid, comp)
    return vinculo, ids


SQL_INSERT = (f"insert into public.interactions ({', '.join(COLUNAS)}) values "
              f"({', '.join(['%s'] * len(COLUNAS))}) "
              "on conflict (bitrix_activity_id) where bitrix_activity_id is not null do nothing")


def gravar(conn, linhas: list[dict], lote: int) -> int:
    from psycopg.types.json import Jsonb  # noqa: PLC0415
    feitos = 0
    for ini in range(0, len(linhas), lote):
        parte = linhas[ini:ini + lote]
        with conn.transaction():
            # Só nesta transação: nenhum trigger de interactions (score, auditoria, fila de IA,
            # cadência, feed) dispara para o histórico. FKs já validadas em memória.
            conn.execute("set local session_replication_role = replica")
            with conn.cursor() as cur:
                cur.executemany(SQL_INSERT, [tuple(Jsonb(ln[c]) if c in ("metadata", "anexos") else ln[c]
                                                   for c in COLUNAS) for ln in parte])
        feitos += len(parte)
        print(f"lote {ini // lote + 1}: {feitos}/{len(linhas)}", file=sys.stderr, flush=True)
    return feitos


# ── relatório ────────────────────────────────────────────────────────────────
def _tabela(titulo: str, cont: Counter, total: int) -> list[str]:
    md = ["", f"## {titulo}", "", "| item | atividades | % |", "|---|---:|---:|"]
    md += [f"| {k} | {v} | {100 * v / max(total, 1):.1f}% |" for k, v in cont.most_common()]
    return md


def relatorio(est: dict, saida: Path, aplicado: bool) -> str:
    c = est["cont"]
    total = est["no_cache"]
    md = ["# Importação das atividades do Bitrix (crm.activity -> interactions)", "",
          f"- Modo: **{'APLICADO' if aplicado else 'SIMULAÇÃO (nada gravado)'}** — {est['agora']}",
          f"- Atividades no Bitrix (total da API): **{est['total_bitrix']}**; no cache: **{total}**",
          f"- Já no Singu (bitrix_activity_id): **{c['acao']['pula: já existe']}**",
          f"- Entrariam: **{c['acao']['importa']}**; órfãs (sem contato nem empresa no Singu): "
          f"**{c['acao']['pula: órfã']}**; sem data: **{c['acao']['pula: sem data']}**",
          f"- Contatos distintos tocados: **{len(est['contatos'])}**; empresas distintas: **{len(est['empresas'])}**",
          f"- Datas: **{est['min']}** a **{est['max']}**",
          f"- Texto (conteudo): **{est['chars'] / 1e6:.1f} mi caracteres**; média {est['chars'] // max(c['acao']['importa'], 1)}; "
          f"maior {est['maior']}; acima de 100 mil: {est['grandes']}; sem texto: {est['sem_texto']}",
          f"- Anexos (só referência, nada baixado): **{est['com_anexo']}** atividades, **{est['arquivos']}** arquivos",
          f"- Ligações com duração: {est['com_duracao']} ({est['seg'] / 3600:.0f} h no total)",
          f"- Responsável achado em users (pelo e-mail do Bitrix): {c['resp']['achado']}; sem par: "
          f"{c['resp']['sem par']} ({len(est['resp_sem_par'])} usuários do Bitrix) — fica em metadata.bitrix.responsavel_id",
          f"- Índice único em bitrix_activity_id: **{'existe' if est['unico'] else 'NÃO existe (migration pendente; --aplicar recusa)'}**"]
    md += _tabela("Por type / channel do Singu", c["tipo"], total)
    md += _tabela("Por provedor do Bitrix (PROVIDER_ID)", c["provedor"], total)
    md += _tabela("Por dono no Bitrix (OWNER_TYPE_ID)", c["dono"], total)
    md += _tabela("Vínculo no Singu", c["como"], total)
    md += _tabela("Dono no Bitrix x resultado", c["dono_como"], total)
    md += _tabela("Status", c["status"], total)
    md += _tabela("Por ano (data da atividade)", Counter(dict(sorted(c["ano"].items()))), total)
    texto = "\n".join(md) + "\n"
    (saida / "RELATORIO.md").write_text(texto, encoding="utf-8")
    return texto


def main() -> int:
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("--cache", required=True, type=Path, help="pasta do cache JSONL.gz do Bitrix")
    ap.add_argument("--saida", required=True, type=Path, help="pasta do RELATORIO.md e do acoes.csv")
    ap.add_argument("--baixar", action="store_true", help="lê o Bitrix e (re)preenche o cache; retomável")
    ap.add_argument("--paralelo", type=int, default=4, help="faixas de ID lidas ao mesmo tempo no --baixar")
    ap.add_argument("--aplicar", action="store_true", help="grava (sem isto é só simulação)")
    ap.add_argument("--lote", type=int, default=500)
    ap.add_argument("--limite", type=int, default=0, help="só as N primeiras atividades (teste)")
    a = ap.parse_args()
    dsn = os.environ.get("SINGU_DB_URL")
    if a.baixar:
        url = os.environ.get("BITRIX_MCP_URL") or os.environ.get("BITRIX_WEBHOOK_URL")
        if not url:
            print("defina BITRIX_MCP_URL (ou BITRIX_WEBHOOK_URL)", file=sys.stderr)
            return 2
        baixar(url, a.cache, a.paralelo)
    if not dsn:
        print("defina SINGU_DB_URL", file=sys.stderr)
        return 2
    import psycopg  # noqa: PLC0415 — só quando roda de verdade (os testes não precisam)

    atividades, leads, negocios, usuarios = ler_cache(a.cache)
    fonte = json.loads((a.cache / "fonte.json").read_text()) if (a.cache / "fonte.json").exists() else {}
    ids = sorted(atividades)[: a.limite or None]
    agora = dt.datetime.now(dt.timezone.utc).isoformat(timespec="seconds")
    a.saida.mkdir(parents=True, exist_ok=True)
    est = {"agora": agora, "total_bitrix": fonte.get("total_bitrix", "?"), "no_cache": len(ids),
           "cont": defaultdict(Counter), "contatos": set(), "empresas": set(), "resp_sem_par": set(),
           "chars": 0, "maior": 0, "grandes": 0, "sem_texto": 0, "com_anexo": 0, "arquivos": 0,
           "com_duracao": 0, "seg": 0, "min": None, "max": None}
    c = est["cont"]
    linhas = []
    # autocommit no --aplicar: cada lote (`with conn.transaction()`) é uma transação própria, salva ao terminar
    with psycopg.connect(dsn, autocommit=a.aplicar) as conn:
        conn.execute("set statement_timeout = '15min'")
        contato, empresa, usuario_por_email, existentes, est["unico"] = mapas_singu(conn)
        lead_vinc, lead_ids = leads_singu(conn)
        with (a.saida / "acoes.csv").open("w", newline="", encoding="utf-8") as f:
            w = csv.writer(f)
            w.writerow(["bitrix_activity_id", "type", "channel", "dono_bitrix", "dono_bitrix_id",
                        "contact_id", "company_id", "vinculo", "acao"])
            for i in ids:
                atv = atividades[i]
                tipo, canal = mapa.tipo_canal(atv)
                dono = mapa.DONO.get(str(atv.get("OWNER_TYPE_ID")), f"outro ({atv.get('OWNER_TYPE_ID')})")
                cid, comp, como = mapa.vincular(atv, leads, negocios, contato, empresa, lead_vinc)
                c["tipo"][f"{tipo} / {canal}"] += 1
                c["provedor"][str(atv.get("PROVIDER_ID"))] += 1
                c["dono"][dono] += 1
                c["como"][como] += 1
                c["dono_como"][f"{dono} -> {como}"] += 1
                quando = mapa.data_interacao(atv)
                if i in existentes:
                    acao = "pula: já existe"
                elif not (cid or comp):
                    acao = "pula: órfã"
                elif quando is None:
                    acao = "pula: sem data"
                else:
                    acao = "importa"
                c["acao"][acao] += 1
                w.writerow([i, tipo, canal, dono, atv.get("OWNER_ID"), cid or "", comp or "", como, acao])
                if acao != "importa":
                    continue
                bresp = mapa._int(atv.get("RESPONSIBLE_ID"))
                email = (usuarios.get(bresp) or {}).get("EMAIL") or ""
                resp = usuario_por_email.get(email) if email else None
                c["resp"]["achado" if resp else "sem par"] += 1
                if not resp and bresp:
                    est["resp_sem_par"].add(bresp)
                ln = montar(atv, cid, comp, resp, agora, lead_ids.get((mapa.leads_da_atividade(atv) or [0])[0]))
                linhas.append(ln)
                est["contatos"].update([cid] if cid else [])
                est["empresas"].update([comp] if comp else [])
                n = len(ln["conteudo"] or "")
                est["chars"] += n
                est["maior"] = max(est["maior"], n)
                est["grandes"] += n > 100_000
                est["sem_texto"] += n == 0
                est["com_anexo"] += bool(ln["anexos"])
                est["arquivos"] += len(ln["anexos"])
                if ln["duracao_segundos"]:
                    est["com_duracao"] += 1
                    est["seg"] += ln["duracao_segundos"]
                d = quando.date().isoformat()
                est["min"] = min(est["min"] or d, d)
                est["max"] = max(est["max"] or d, d)
                c["ano"][d[:4]] += 1
                c["status"][ln["status"]] += 1
        if a.aplicar:
            if not est["unico"]:
                print("recusado: falta o índice único em interactions(bitrix_activity_id) "
                      "(migration 20261208150100)", file=sys.stderr)
                return 3
            gravar(conn, linhas, a.lote)
    print(relatorio(est, a.saida, a.aplicar))
    return 0


if __name__ == "__main__":
    sys.exit(main())
