#!/usr/bin/env python3
"""Corrige o pai das cooperativas no Singu: PA ligado à singular errada (singular_id) e singular com central errada (central_id).

Entrada (--correcoes): correcoes_pai.csv, separado por ';', com empresa_id, tipo, campo_a_corrigir, pai_atual_id, pai_correto_id,
motivo e confianca (análise de 26/12/2026 contra o Banco Central). Regras:
- só confiança alta; o motivo "pai é cadastro repetido da mesma cooperativa" fica de fora, porque depende de escolher qual
  dos cadastros repetidos fica (--com-repetidas inclui);
- só grava se o pai no banco ainda é o que a análise viu: se alguém mudou, fica como está e sai no relatório;
- o pai correto precisa existir, estar ativo e ser do nível certo (SINGULAR para PA; CENTRAL ou CONFEDERACAO para singular);
- a central do PA acompanha a da singular nova, quando ela tem uma. Singular sem central: a do PA não muda;
- primeiro as singulares, depois os PAs, para a central já sair certa. Nome, carteira e grupo econômico não mudam.

Retoma sozinho (o que já está certo não é tocado). --desfazer <retrato.jsonl> devolve o pai anterior de quem ainda está como a
correção deixou. Não apaga nada e não publica aviso para os outros sistemas (o pai não faz parte do aviso de empresa).
Sem --aplicar é só simulação. Banco: SINGU_DB_URL; produção exige também --confirmo-producao (só com o ok do dono).
RELATORIO.md só tem contagens; acoes.csv e retrato têm nome de cliente: não vão para o GitHub.
"""
from __future__ import annotations

import argparse
import csv
import datetime as dt
import json
import os
import sys
from collections import Counter
from pathlib import Path

REF_PRODUCAO = "pgxfvjmuubtbowutlide"
REPETIDA = "pai é cadastro repetido da mesma cooperativa"
NIVEL = {"singular_id": ("PAC", {"SINGULAR"}), "central_id": ("SINGULAR", {"CENTRAL", "CONFEDERACAO"})}


def ler(arq: Path, com_repetidas: bool) -> tuple[list[dict], Counter]:
    fora, ok, vistos = Counter(), [], set()
    with arq.open(encoding="utf-8-sig", newline="") as f:
        for r in csv.DictReader(f, delimiter=";"):
            chave = (r["empresa_id"], r["campo_a_corrigir"])
            if r["campo_a_corrigir"] not in NIVEL or chave in vistos:
                raise ValueError(f"linha inválida ou repetida: {chave}")
            vistos.add(chave)
            if r["confianca"] != "alta":
                fora["confiança média: fica para revisão"] += 1
            elif r["motivo"] == REPETIDA and not com_repetidas:
                fora["depende de escolher entre cadastros repetidos"] += 1
            else:
                ok.append(r)
    return ok, fora


def avaliar(r: dict, emp: dict) -> str:
    """'aplicar', 'já certa' ou o motivo de não mexer."""
    campo, e, p = r["campo_a_corrigir"], emp.get(r["empresa_id"]), emp.get(r["pai_correto_id"] or "")
    tipo, pais = NIVEL[campo]
    if not e or e["arquivada"]:
        return "empresa arquivada ou inexistente"
    if e["tipo"] != tipo:
        return f"deixou de ser {tipo}"
    if not p or p["arquivada"]:
        return "pai correto não existe no Singu"
    if p["tipo"] not in pais or r["pai_correto_id"] == r["empresa_id"]:
        return "pai correto não é do nível certo"
    if e[campo] == r["pai_correto_id"]:
        return "já certa"
    if (e[campo] or "") != (r["pai_atual_id"] or ""):
        return "o pai mudou depois da análise"
    return "aplicar"


def desfazer(conn, retrato: Path) -> Counter:
    n = Counter()
    linhas = [json.loads(ln) for ln in retrato.read_text(encoding="utf-8").splitlines()]
    with conn.transaction():
        for x in reversed(linhas):
            cur = conn.execute("update public.companies set singular_id = %s, central_id = %s where id = %s and deleted_at is null "
                               "and singular_id is not distinct from %s and central_id is not distinct from %s",
                               (*x["antes"], x["id"], *x["depois"]))
            n["devolvidas" if cur.rowcount else "mantidas (alguém mudou depois)"] += 1
    return n


def main() -> int:
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("--correcoes", type=Path); ap.add_argument("--saida", type=Path)
    ap.add_argument("--aplicar", action="store_true"); ap.add_argument("--confirmo-producao", action="store_true")
    ap.add_argument("--com-repetidas", action="store_true"); ap.add_argument("--lote", type=int, default=100)
    ap.add_argument("--desfazer", type=Path, help="retrato-*.jsonl de uma correção anterior")
    a = ap.parse_args()
    dsn, grava = os.environ.get("SINGU_DB_URL"), a.aplicar or bool(a.desfazer)
    if not dsn or not (a.desfazer or (a.correcoes and a.saida)):
        print("defina SINGU_DB_URL e use --correcoes/--saida ou --desfazer", file=sys.stderr)
        return 2
    if grava and REF_PRODUCAO in dsn and not a.confirmo_producao:
        print("RECUSADO: é o banco de produção do Singu; só com o ok do dono e --confirmo-producao", file=sys.stderr)
        return 3
    import psycopg  # noqa: PLC0415

    with psycopg.connect(dsn, autocommit=True, connect_timeout=30) as conn:
        conn.execute("set statement_timeout = '60s'"); conn.execute("set lock_timeout = '10s'")
        if a.desfazer:
            for k, v in desfazer(conn, a.desfazer).items():
                print(f"{k}: {v}")
            return 0
        if not grava:
            conn.execute("set default_transaction_read_only = on")
        linhas, cont = ler(a.correcoes, a.com_repetidas)
        ids = list({r["empresa_id"] for r in linhas} | {r["pai_correto_id"] for r in linhas if r["pai_correto_id"]})

        def carregar() -> dict:
            return {i: {"tipo": t, "singular_id": s, "central_id": c, "arquivada": d, "nome": n} for i, t, s, c, d, n in conn.execute(
                "select id::text, tipo_cooperativa, singular_id::text, central_id::text, deleted_at is not null, nome_crm from public.companies "
                "where id = any(%s::uuid[])", (ids,))}
        emp, acoes, fotos, agora = carregar(), [], [], dt.datetime.now(dt.timezone.utc)
        a.saida.mkdir(parents=True, exist_ok=True); a.saida.chmod(0o700)
        retrato = a.saida / f"retrato-{agora:%Y%m%d-%H%M%S}.jsonl"
        for campo in ("central_id", "singular_id"):  # singulares antes dos PAs
            plano = []
            for r in (x for x in linhas if x["campo_a_corrigir"] == campo):
                o_que = avaliar(r, emp); e = emp.get(r["empresa_id"], {})
                rotulo = "central da singular" if campo == "central_id" else "singular do PA"
                cont[f"{rotulo}: {'corrige' if o_que == 'aplicar' else o_que}"] += 1
                acoes.append([r["empresa_id"], e.get("nome"), campo, o_que, r["pai_atual_id"], r["pai_correto_id"], emp.get(r["pai_correto_id"], {}).get("nome"), r["motivo"]])
                if o_que != "aplicar":
                    continue
                antes = (e["singular_id"], e["central_id"])
                if campo == "central_id":
                    depois = (e["singular_id"], r["pai_correto_id"])
                else:
                    nova = emp[r["pai_correto_id"]]["central_id"]
                    cont["central do PA: " + ("já era a da singular nova" if nova == antes[1] and nova else "acompanha a da singular nova" if nova else "não muda (singular nova sem central)")] += 1
                    depois = (r["pai_correto_id"], nova or antes[1])
                plano.append({"id": r["empresa_id"], "antes": antes, "depois": depois})
                e["singular_id"], e["central_id"] = depois
            if not a.aplicar:
                continue
            for ini in range(0, len(plano), a.lote):
                feitos = []
                with conn.transaction():
                    for x in plano[ini:ini + a.lote]:
                        cur = conn.execute("update public.companies set singular_id = %s, central_id = %s where id = %s and deleted_at is null "
                                           "and singular_id is not distinct from %s and central_id is not distinct from %s",
                                           (*x["depois"], x["id"], *x["antes"]))
                        if cur.rowcount:
                            feitos.append(x)
                        else:
                            cont["não gravada: mudou durante a correção"] += 1
                    with retrato.open("a", encoding="utf-8") as f:  # dentro da transação: não existe gravação sem retrato
                        f.writelines(json.dumps(x) + "\n" for x in feitos); f.flush(); os.fsync(f.fileno())
                fotos += feitos
                print(f"{campo}: {min(ini + a.lote, len(plano))}/{len(plano)}", file=sys.stderr)
    with (a.saida / "acoes.csv").open("w", newline="", encoding="utf-8") as f:
        w = csv.writer(f); w.writerow("empresa_id nome campo o_que pai_atual_id pai_correto_id pai_correto motivo".split()); w.writerows(acoes)
    md = ["# Correção da hierarquia das cooperativas", "", f"- Modo: **{'APLICADO' if a.aplicar else 'SIMULAÇÃO'}** · {agora:%d/%m/%Y %H:%M} UTC", "", "| o quê | n |", "|---|---|"]
    md += [f"| {k} | {v} |" for k, v in sorted(cont.items())] + ([f"\n- Empresas gravadas: {len(fotos)}"] if a.aplicar else [])
    (a.saida / "RELATORIO.md").write_text("\n".join(md) + "\n", encoding="utf-8")
    print("\n".join(md))
    return 0


if __name__ == "__main__":
    sys.exit(main())
