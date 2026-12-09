#!/usr/bin/env python3
"""Liga os leads do Bitrix (public.leads) aos contatos e às empresas do Singu; propõe criar a empresa (Receita) e o
contato que faltam; mede quantas atividades de lead do Bitrix passariam a entrar em interactions.

Simulação (padrão; Singu só leitura): regras em ligar_leads_regras.py (fonte + confiança por vínculo, só vínculo vazio,
ambíguo vai para revisão), Receita em ligar_leads_receita.py (BigQuery, teto --bq-teto-gb), contatos a criar
deduplicados por telefone/e-mail (dono = vendedor do lead mapeado em profiles.bitrix_user_id, senão admin). Escreve em
--saida (chmod 700): RELATORIO.md (só contagens), amostra_revisao.csv (50 sorteadas, semente fixa, coluna `conferido`),
revisao.csv e plano.jsonl (o que o --aplicar grava; só confiança alta e média).
--aplicar: grava o plano.jsonl (gravar_ligar_leads.py), em lotes com autocommit; não consulta o Bitrix nem a Receita.
Depois do --aplicar, as atividades de lead entram com importar_atividades_bitrix.py --aplicar (usa o vínculo do lead).

Variáveis: SINGU_DB_URL; GOOGLE_APPLICATION_CREDENTIALS (Receita na simulação).
"""
from __future__ import annotations

import argparse
import csv
import json
import os
import random
import re
import sys
from collections import Counter, defaultdict
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
import ligar_leads_regras as R  # noqa: E402

TMP = Path.home() / "projetos/_tmp/claude"
ADMIN = "0b7c504d-b3d9-4144-b6b5-40a57b84feef"  # profile "Admin Promo Brindes"
SEMENTE = 20261209
COLS_AMOSTRA = ["tipo", "bitrix_lead_id", "lead_nome", "lead_empresa", "lead_emails", "lead_fones", "status_lead", "proposta",
                "alvo", "alvo_id_ou_cnpj", "fonte", "confianca", "prova", "conferido"]
COLS_REV = ["bitrix_lead_id", "lead_id", "motivo", "lead_nome", "lead_empresa", "lead_emails", "lead_fones", "detalhe"]


def carregar(conn) -> dict:
    """Tudo o que a simulação lê do Singu (só leitura)."""
    from criar_empresas_conversas import singu_por_cnpj  # noqa: PLC0415
    from gravar_conversas import carregar_singu  # noqa: PLC0415
    from importar_atividades_bitrix import mapas_singu  # noqa: PLC0415

    cols = ["id", "bitrix_lead_id", "status", "company_id", "contact_id", "contato_nome", "empresa_nome", "contato_cargo",
            "contato_email", "contato_telefone", "empresa_cnpj"]
    leads = [dict(zip(cols, r)) for r in conn.execute(
        "select id::text, bitrix_lead_id, status::text, company_id::text, contact_id::text, contato_nome, empresa_nome, "
        "contato_cargo, contato_email, contato_telefone, empresa_cnpj from public.leads where deleted_at is null "
        "and bitrix_lead_id is not null")]
    fones = conn.execute("select cp.company_id::text, cp.numero_normalizado from public.company_phones cp join public.companies c "
                         "on c.id = cp.company_id where c.deleted_at is null and cp.numero_normalizado is not null").fetchall()
    por_cnpj, por_raiz = singu_por_cnpj(conn)
    perfis = dict(conn.execute("select bitrix_user_id, id::text from public.profiles where bitrix_user_id is not null").fetchall())
    contato_bx, empresa_bx, _, existentes, _ = mapas_singu(conn)
    return {"singu": carregar_singu(conn), "fones_empresa": fones, "leads": leads, "por_cnpj": por_cnpj, "por_raiz": por_raiz,
            "perfis": perfis, "contato_bx": contato_bx, "empresa_bx": empresa_bx, "atv_existentes": existentes}


def ler_bitrix(arq: Path) -> dict[int, dict]:
    with arq.open(encoding="utf-8") as f:
        return {int(d["ID"]): d for d in map(json.loads, f) if d.get("ID")}


def escrever(arq: Path, cols: list[str], linhas: list[dict]) -> None:
    with arq.open("w", newline="", encoding="utf-8") as f:
        w = csv.DictWriter(f, fieldnames=cols, extrasaction="ignore")
        w.writeheader()
        w.writerows(linhas)
    arq.chmod(0o600)


def contatos_a_criar(cands: list[R.Lead], empresa_do_lead: dict, perfis: dict) -> tuple[list[dict], list[tuple], dict]:
    """Leads sem contato -> contatos novos deduplicados (mesmo telefone/e-mail = um contato). -> (itens, revisão, chave por lead)."""
    por_chave: dict[str, list[R.Lead]] = defaultdict(list)
    for ld in cands:
        por_chave[R.chave_contato(ld)].append(ld)
    itens, revisao, chave_do_lead = [], [], {}
    for ch, lds in por_chave.items():
        nomes = {R.primeiro_nome(ld.nome) for ld in lds}
        if len(nomes) > 1:
            revisao += [(ld, "contato novo: mesmo telefone/e-mail em leads com nomes diferentes", ch) for ld in lds]
            continue
        emps = {json.dumps(empresa_do_lead[ld.id], sort_keys=True) for ld in lds if empresa_do_lead.get(ld.id)}
        emp = json.loads(next(iter(emps))) if len(emps) == 1 else {}
        donos = Counter(perfis.get(ld.responsavel_bitrix) for ld in lds if perfis.get(ld.responsavel_bitrix))
        recente = max(lds, key=lambda x: x.bitrix_id)
        itens.append({"tipo": "contato", "chave": ch, "nome": R.nome_para_contato(recente), "cargo": recente.cargo,
                      "fones": list(dict.fromkeys(f for ld in lds for f in ld.fones)),
                      "emails": list(dict.fromkeys(e for ld in lds for e in ld.emails)),
                      "dono": donos.most_common(1)[0][0] if donos else ADMIN, "dono_fonte": "vendedor_do_lead" if donos else "admin",
                      "company_id": emp.get("company_id"), "empresa_cnpj": emp.get("cnpj_novo"),
                      "leads": [ld.id for ld in lds], "bitrix_lead_ids": [ld.bitrix_id for ld in lds], "_status": [ld.status for ld in lds]})
        for ld in lds:
            chave_do_lead[ld.id] = ch
    return itens, revisao, chave_do_lead


def atividades(cache: Path, dados: dict, lead_vinc: dict) -> Counter:
    """Atividades do cache que ainda não estão no Singu: órfãs hoje x entrariam com o lead ligado (existente ou novo)."""
    import atividades_bitrix_mapa as mapa  # noqa: PLC0415
    from importar_atividades_bitrix import ler_cache  # noqa: PLC0415

    ativ, leads_bx, negocios, _ = ler_cache(cache)
    c: Counter = Counter()
    for i, atv in ativ.items():
        if i in dados["atv_existentes"] or mapa.data_interacao(atv) is None:
            continue
        cid, comp, _ = mapa.vincular(atv, leads_bx, negocios, dados["contato_bx"], dados["empresa_bx"])
        if cid or comp:
            c["já entraria sem o lead (importador atual)"] += 1
            continue
        dono = mapa.DONO.get(str(atv.get("OWNER_TYPE_ID")), "outro")
        c[f"órfã hoje (dono {dono})"] += 1
        for b in mapa.leads_da_atividade(atv):
            if b in lead_vinc:
                c[f"entraria pelo lead: {lead_vinc[b]}"] += 1
                c["entraria pelo lead (total)"] += 1
                break
    return c


def simular(a, dados: dict | None = None) -> int:
    """dados: o que carregar() devolve (lido do Singu quando não vem pronto)."""
    a.saida.mkdir(parents=True, exist_ok=True)
    a.saida.chmod(0o700)
    if dados is None:
        import psycopg  # noqa: PLC0415
        with psycopg.connect(os.environ["SINGU_DB_URL"], autocommit=True) as conn:
            conn.execute("set default_transaction_read_only = on; set statement_timeout = '30min'")
            dados = carregar(conn)
    bitrix = ler_bitrix(a.leads_bitrix)
    ref = R.Referencia.de_singu(dados["singu"], dados["fones_empresa"])
    leads = [R.montar_lead(ln, bitrix.get(ln["bitrix_lead_id"])) for ln in dados["leads"]]
    cont, revisao = Counter(total=len(leads)), []
    emp_do_lead, sem_emp, sem_ct = {}, [], []
    vincs = {}
    for ld in leads:
        v = vincs[ld.id] = R.vincular(ld, ref)
        cont["já tinha contato"] += bool(ld.contact_id)
        cont["já tinha empresa"] += bool(ld.company_id)
        for m in v.revisao:
            revisao.append((ld, m, ""))
        if v.contact_id:
            cont[f"contato|{v.contato_fonte}|{v.contato_conf}"] += 1
        if v.company_id:
            cont[f"empresa|{v.empresa_fonte}|{v.empresa_conf}"] += 1
            emp_do_lead[ld.id] = {"company_id": v.company_id}
        elif ld.company_id:
            emp_do_lead[ld.id] = {"company_id": ld.company_id}
        elif not any(m.startswith("empresa") for m in v.revisao):
            sem_emp.append(ld)
        if not (ld.contact_id or v.contact_id or any(m.startswith("contato") for m in v.revisao)):
            sem_ct.append(ld)

    rf_info = "Receita não consultada (--sem-receita)"
    novas, fora = [], Counter()
    if not a.sem_receita:
        from google.cloud import bigquery  # noqa: PLC0415

        import ligar_leads_receita as LR  # noqa: PLC0415
        from receita_conversas import Receita  # noqa: PLC0415
        grupos, fora = LR.grupos_dos_leads(sem_emp)
        (a.saida / "receita_chaves.json").write_text(json.dumps(sorted(grupos), ensure_ascii=False), encoding="utf-8")
        if a.receita_chaves:  # reusa o cache do BigQuery: só os nomes já consultados (o resto vai para a revisão)
            antes = set(json.loads(a.receita_chaves.read_text(encoding="utf-8")))
            for ch in [ch for ch in grupos if ch not in antes]:
                revisao += [(next(ld for ld in sem_emp if ld.id == c.contact_id), "receita: nome não consultado nesta rodada "
                             "(teto do BigQuery)", "") for c in grupos.pop(ch).contatos]
        rf = Receita(bigquery.Client(project=a.projeto_bq), a.bq_teto_gb, a.saida / "receita")
        res, rev_rf, c_rf = LR.resolver(rf, grupos, a.data_base, dados["por_cnpj"], dados["por_raiz"], a.receita_endereco)
        cont.update(c_rf)
        por_id = {ld.id: ld for ld in leads}
        revisao += [(por_id[lid], m, x) for lid, m, x in rev_rf]
        for lid, r in res["por_lead"].items():
            vincs[lid].company_id, vincs[lid].empresa_fonte, vincs[lid].empresa_conf = r.get("company_id"), r["fonte"], r["conf"]
            vincs[lid].prova.append(f"Receita {r.get('cnpj_novo') or 'CNPJ já no Singu'}")
            emp_do_lead[lid] = {k: r[k] for k in ("company_id", "cnpj_novo") if r.get(k)}
            cont[f"empresa|{r['fonte']}|{r['conf']}{'|nova' if r.get('cnpj_novo') else ''}"] += 1
        novas = res["novas"]
        for n in novas:
            cont[f"receita|situação das novas: {n['receita']['situacao_rf'] or 'sem situação'}"] += 1
        rf_info = (f"Receita: partição {a.data_base}; BigQuery {rf.gb:.2f} GB nesta rodada ({rf.gb_acumulado():.2f} GB na pasta); "
                   f"{len(grupos)} nomes de empresa consultados; fora antes da Receita: "
                   + ", ".join(f"{k}: {v}" for k, v in fora.most_common()))

    cands = [ld for ld in sem_ct if R.pode_criar_contato(ld)]
    cont["sem contato: sem nome de pessoa ou sem telefone/e-mail pessoal (não cria)"] = len(sem_ct) - len(cands)
    contatos, rev_ct, chave_do_lead = contatos_a_criar(cands, emp_do_lead, dados["perfis"])
    revisao += rev_ct
    for it in contatos:
        cont[f"contato_novo|{'com empresa' if it['company_id'] or it['empresa_cnpj'] else 'sem empresa'}|{it['dono_fonte']}"] += 1
        for st in it.pop("_status"):
            cont[f"contato_novo_status|{st}"] += 1

    linhas_lead, lead_vinc = [], {}
    for ld in leads:
        v = vincs[ld.id]
        cnpj_novo = None if ld.company_id else emp_do_lead.get(ld.id, {}).get("cnpj_novo")
        ch = chave_do_lead.get(ld.id)
        it = {"tipo": "lead", "lead_id": ld.id, "bitrix_lead_id": ld.bitrix_id,
              "contact_id": v.contact_id, "contato_chave": ch, "contato_fonte": v.contato_fonte or ("criado" if ch else None),
              "contato_conf": v.contato_conf or ("alta" if ch else None), "contato_novo": bool(ch),
              "company_id": v.company_id, "empresa_cnpj": cnpj_novo,
              "empresa_fonte": v.empresa_fonte, "empresa_conf": v.empresa_conf, "empresa_novo": bool(cnpj_novo)}
        if any(it[k] for k in ("contact_id", "contato_chave", "company_id", "empresa_cnpj")):
            linhas_lead.append(it)
            cont["leads que ganham vínculo"] += 1
        tem_ct = ld.contact_id or it["contact_id"] or ch
        tem_emp = ld.company_id or it["company_id"] or it["empresa_cnpj"]
        if tem_ct or tem_emp:
            lead_vinc[ld.bitrix_id] = ("existente" if (ld.contact_id or ld.company_id) else
                                       "novo vínculo, contato/empresa já no Singu" if not (ch or it["empresa_cnpj"]) else
                                       "novo vínculo com contato/empresa criados")
    cont["leads sem vínculo depois"] = len(leads) - len(lead_vinc)
    plano = novas + contatos + linhas_lead
    with (a.saida / "plano.jsonl").open("w", encoding="utf-8") as f:
        f.writelines(json.dumps(x, ensure_ascii=False, default=str) + "\n" for x in plano)
    (a.saida / "plano.jsonl").chmod(0o600)

    c_atv = atividades(a.cache_atividades, dados, lead_vinc) if a.cache_atividades.exists() else Counter()
    saidas(a, leads, vincs, revisao, novas, contatos, linhas_lead, ref)
    relatorio(a.saida / "RELATORIO.md", cont, revisao, c_atv, rf_info, len(novas), len(contatos))
    print((a.saida / "RELATORIO.md").read_text(encoding="utf-8"))
    return 0


def _lead_cols(ld: R.Lead) -> dict:
    return {"bitrix_lead_id": ld.bitrix_id, "lead_id": ld.id, "lead_nome": ld.nome or "", "lead_empresa": ld.empresa or "",
            "lead_emails": " ".join(ld.emails), "lead_fones": " ".join(ld.fones), "status_lead": ld.status}


def saidas(a, leads, vincs, revisao, novas, contatos, linhas_lead, ref) -> None:
    escrever(a.saida / "revisao.csv", COLS_REV, [{**_lead_cols(ld), "motivo": m, "detalhe": x} for ld, m, x in revisao])
    por_id = {ld.id: ld for ld in leads}
    nome_emp = {i: e.get("nome_crm") or e.get("razao_social") or "" for i, e in ref.empresas.emp.items()}
    novas_cnpj = {n["cnpj"]: n for n in novas}
    amostra = []
    for it in linhas_lead:
        ld, v = por_id[it["lead_id"]], vincs[it["lead_id"]]
        if it["contact_id"] or it["contato_chave"]:
            alvo = (ref.contatos.get(it["contact_id"]) or {}).get("nome") if it["contact_id"] else "(contato novo)"
            amostra.append({**_lead_cols(ld), "tipo": "contato", "proposta": "criar contato" if it["contato_novo"] else "ligar contato",
                            "alvo": alvo, "alvo_id_ou_cnpj": it["contact_id"] or it["contato_chave"], "fonte": it["contato_fonte"],
                            "confianca": it["contato_conf"], "prova": "; ".join(v.prova)})
        if it["company_id"] or it["empresa_cnpj"]:
            nova = novas_cnpj.get(it["empresa_cnpj"] or "")
            amostra.append({**_lead_cols(ld), "tipo": "empresa", "proposta": "criar empresa (Receita)" if nova else "ligar empresa",
                            "alvo": (nova["receita"]["razao_social"] if nova else nome_emp.get(it["company_id"], "")),
                            "alvo_id_ou_cnpj": it["empresa_cnpj"] or it["company_id"], "fonte": it["empresa_fonte"],
                            "confianca": it["empresa_conf"], "prova": "; ".join(v.prova)})
    rnd = random.Random(SEMENTE)
    escrever(a.saida / "amostra_revisao.csv", COLS_AMOSTRA,
             [{**x, "conferido": ""} for x in rnd.sample(amostra, min(a.amostra, len(amostra)))])
    escrever(a.saida / "vinculos_propostos.csv", COLS_AMOSTRA, amostra)


def relatorio(arq: Path, cont: Counter, revisao: list, c_atv: Counter, rf_info: str, n_novas: int, n_contatos: int) -> None:
    c = cont.get
    md = ["# Ligar leads do Bitrix a contatos e empresas do Singu — SIMULAÇÃO (só contagens)", "",
          f"- Leads do Bitrix no Singu: {c('total', 0)}; já tinham contato: {c('já tinha contato', 0)}; já tinham empresa: "
          f"{c('já tinha empresa', 0)}", f"- Leads que ganham algum vínculo: **{c('leads que ganham vínculo', 0)}**; "
          f"sem vínculo depois: {c('leads sem vínculo depois', 0)}", f"- {rf_info}",
          f"- Empresas a criar (Receita, papel cliente, sem dono): **{n_novas}**; contatos a criar: **{n_contatos}**",
          "- Custo de IA: US$ 0 (nenhuma IA usada)", "", "## Vínculos propostos", "", "| vínculo | fonte | confiança | leads |", "|---|---|---|---:|"]
    md += [f"| {k.split('|')[0]} | {k.split('|')[1]} | {'|'.join(k.split('|')[2:]).replace('|', ' ')} | {v} |"
           for k, v in sorted(cont.items()) if k.startswith(("contato|", "empresa|"))]
    md += ["", "## Receita (por nome de empresa)", "", "| status | origem | confiança | nomes |", "|---|---|---|---:|"]
    md += [f"| {k.split('|')[1]} | {k.split('|')[2]} | {k.split('|')[3]} | {v} |" for k, v in sorted(cont.items()) if k.startswith("cnpj|")]
    md += [f"- {k.split('|')[1].replace('_', ' ')}: {v}" for k, v in sorted(cont.items()) if k.startswith("receita|")]
    md += ["", "## Contatos a criar", "", "| empresa | dono | contatos |", "|---|---|---:|"]
    md += [f"| {k.split('|')[1]} | {k.split('|')[2]} | {v} |" for k, v in sorted(cont.items()) if k.startswith("contato_novo|")]
    md += ["", "| status dos leads desses contatos | leads |", "|---|---:|"]
    md += [f"| {k.split('|')[1]} | {v} |" for k, v in sorted(cont.items()) if k.startswith("contato_novo_status|")]
    md += [f"- Leads sem contato que não geram contato (sem nome de pessoa, ou sem telefone e só com e-mail de setor/robô): "
           f"{c('sem contato: sem nome de pessoa ou sem telefone/e-mail pessoal (não cria)', 0)}"]
    md += ["", "## Atividades do Bitrix ainda fora do Singu", "", "| situação | atividades |", "|---|---:|"]
    md += [f"| {k} | {v} |" for k, v in sorted(c_atv.items())]
    mot = Counter(re.sub(r"casa com \d+ empresas", "casa com várias empresas", m) for _, m, _ in revisao)
    md += ["", "## Revisão (revisao.csv; um lead pode ter um motivo de contato e outro de empresa)", "", "| motivo | leads |",
           "|---|---:|"] + [f"| {m} | {n} |" for m, n in mot.most_common()]
    md += ["", "O --aplicar grava só confiança alta e média, só preenche vínculo vazio e não muda etapa, status nem dono do lead."]
    arq.write_text("\n".join(md) + "\n", encoding="utf-8")
    arq.chmod(0o600)


def main() -> int:
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("--saida", type=Path, default=TMP / "ligar-leads")
    ap.add_argument("--leads-bitrix", type=Path, default=TMP / "bitrix-leads-spas/cache/leads.jsonl")
    ap.add_argument("--cache-atividades", type=Path, default=TMP / "bitrix-atividades/cache")
    ap.add_argument("--sem-receita", action="store_true", help="não consulta a Receita (BigQuery)")
    ap.add_argument("--projeto-bq", default="cnpj-matching")
    ap.add_argument("--bq-teto-gb", type=float, default=30.0)
    ap.add_argument("--receita-endereco", action="store_true", help="traz o endereço da Receita (+6,8 GB no BigQuery)")
    ap.add_argument("--receita-chaves", type=Path, help="receita_chaves.json de uma rodada anterior: consulta só esses nomes "
                    "(cache do BigQuery, sem custo)")
    ap.add_argument("--data-base", default="2026-01-11", help="partição da Receita (a mais recente legível)")
    ap.add_argument("--amostra", type=int, default=50)
    ap.add_argument("--aplicar", action="store_true", help="grava --plano no Singu (não roda a simulação)")
    ap.add_argument("--plano", type=Path, help="plano.jsonl para --aplicar (padrão: --saida/plano.jsonl)")
    ap.add_argument("--lote", type=int, default=200)
    a = ap.parse_args()
    sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "conversas"))
    if not os.environ.get("SINGU_DB_URL"):
        print("defina SINGU_DB_URL", file=sys.stderr)
        return 2
    if not a.aplicar:
        return simular(a)
    import psycopg  # noqa: PLC0415

    from gravar_ligar_leads import aplicar_plano  # noqa: PLC0415
    plano = [json.loads(x) for x in (a.plano or a.saida / "plano.jsonl").read_text(encoding="utf-8").splitlines() if x.strip()]
    with psycopg.connect(os.environ["SINGU_DB_URL"], autocommit=a.aplicar) as conn:
        conn.execute("set statement_timeout = '15min'")
        res = aplicar_plano(conn, plano, a.lote, log=lambda m: print(m, file=sys.stderr, flush=True))
    print(json.dumps(res, ensure_ascii=False))
    (a.saida / "aplicacao.json").write_text(json.dumps(res, ensure_ascii=False) + "\n", encoding="utf-8")
    return 0


if __name__ == "__main__":
    sys.exit(main())
