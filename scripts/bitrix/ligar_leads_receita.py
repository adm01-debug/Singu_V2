"""Etapa da Receita do ligar-leads: lead sem empresa no Singu -> CNPJ na Receita (mesma máquina do PR #625:
receita_conversas.Receita + empresas_novas.decidir_cnpj; casamento ÚNICO por CNPJ escrito no lead, telefone do lead
igual ao do estabelecimento com nome compatível, ou nome) -> liga a uma empresa que já existe no Singu com esse CNPJ
(ou a mesma raiz, única), ou propõe criar (cliente sem dono, fora do rodízio). Lead tende a ser cliente (prospect):
CNAE ou nome com pista de fornecedor/transportadora vai para revisão em vez de virar cliente.
"""
from __future__ import annotations

import sys
from collections import Counter
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "conversas"))
import empresas_novas as E  # noqa: E402
from conversas_texto import chave_tel  # noqa: E402

from ligar_leads_regras import Lead  # noqa: E402


def grupos_dos_leads(leads: list[Lead]) -> tuple[dict[str, E.Grupo], Counter]:
    """Leads sem empresa -> grupos por nome normalizado (o 'contato' do grupo é o lead)."""
    grupos: dict[str, E.Grupo] = {}
    fora: Counter = Counter()
    for ld in leads:
        if not ld.empresa:
            fora["sem nome de empresa"] += 1
            continue
        ch = E.chave_grupo(ld.empresa)
        if m := E.motivo_fora(ch):
            fora[m] += 1
            continue
        g = grupos.setdefault(ch, E.Grupo(ch))
        g.nomes[ld.empresa] += 1
        tel = chave_tel(ld.fones[0]) if ld.fones else ""
        g.contatos.append(E.Contato(ld.id, tel or "", ld.empresa, "média", f"lead {ld.bitrix_id}", list(ld.cnpjs)))
    return grupos, fora


def pista_nao_cliente(cnae: str | None, chave: str) -> str | None:
    p, _ = E.papel_por_cnae(cnae)
    nomes = E.papel_por_nome(chave)
    if p or nomes:
        return "lead com pista de " + "/".join(sorted({x for x in (p, *nomes) if x})) + " (CNAE ou nome): papel a conferir"
    return None


SQL_ESTAB_DATAS = """
select cnpj, data_situacao_cadastral, data_inicio_atividade, cnae_fiscal_secundaria from `basedosdados.br_me_cnpj.estabelecimentos`
where data = @data_base and cnpj in unnest(@cnpjs)
"""


def detalhes(rf, cnpjs: list[str], data_base: str, endereco: bool) -> tuple[dict, dict]:
    """Datas e CNAEs secundários (4,8 GB) em vez do detalhe com endereço (11,6 GB) do PR #625, para caber no teto;
    com endereco=True usa o detalhe completo (Receita.detalhes)."""
    if not cnpjs or endereco:
        return rf.detalhes(cnpjs, data_base) if cnpjs else ({}, {})
    from receita_conversas import SQL_SIMPLES  # noqa: PLC0415
    B = rf.bigquery
    d = B.ScalarQueryParameter("data_base", "DATE", data_base)
    det = {r["cnpj"]: r for r in rf._rodar("datas e CNAEs dos escolhidos", SQL_ESTAB_DATAS, [d, rf._p("cnpjs", "STRING", cnpjs)])}
    sim = {r["cnpj_basico"]: r for r in rf._rodar("simples", SQL_SIMPLES, [rf._p("basicos", "STRING", sorted({c[:8] for c in cnpjs}))])}
    return det, sim


def resolver(rf, grupos: dict[str, E.Grupo], data_base: str, por_cnpj: dict, por_raiz: dict,
             endereco: bool = False) -> tuple[dict, list, Counter]:
    """-> (por lead: {company_id | cnpj_novo, fonte, conf}, revisão [(lead_id, motivo, extra)], contagens).
    Empresas novas saem com o item no formato de gravar_empresas_novas.criar (montado pelo chamador com os detalhes)."""
    from criar_empresas_conversas import receita_do_estab  # noqa: PLC0415
    from receita_conversas import regime  # noqa: PLC0415

    cont: Counter = Counter()
    cand, muitos = rf.candidatos(grupos, data_base)
    dec = {ch: E.decidir_cnpj(g, cand.get(ch, []), ch in muitos) for ch, g in grupos.items()}
    revisao, aceitos = [], {}
    for ch, d in dec.items():
        g = grupos[ch]
        cont[f"cnpj|{d.status}|{d.origem or '-'}|{d.confianca or '-'}"] += 1
        motivo = None if d.status == "aceito" else d.motivo
        vivas = [c for c, viva in por_cnpj.get(d.cnpj or "", []) if viva]
        if not motivo and por_cnpj.get(d.cnpj) and not vivas:
            motivo = "empresa excluída no Singu com este CNPJ (não recria)"
        raiz = por_raiz.get((d.cnpj or "")[:8], [])
        if not motivo and not vivas and len(raiz) > 1:
            motivo = "mesma raiz de CNPJ em várias empresas do Singu"
        if motivo:
            revisao += [(c.contact_id, f"receita: {motivo}", d.cnpj or "") for c in g.contatos]
            continue
        aceitos[ch] = (d, (vivas or raiz or [None])[0])
    ufs = rf.ufs_das_raizes(sorted({d.cnpj[:8] for d, _ in aceitos.values()}), data_base)
    escolhidos = {}
    for ch, (d, existente) in aceitos.items():
        g = grupos[ch]
        if not existente and (p := pista_nao_cliente(d.estab.get("cnae_fiscal_principal"), ch)):
            revisao += [(c.contact_id, f"receita: {p}", d.cnpj) for c in g.contatos]
            continue
        evid = d.origem in ("cnpj_citado", "telefone")
        uf_ok = ufs.get(d.cnpj[:8], set())
        for c in g.contatos:
            if c.uf and c.uf not in uf_ok and not (evid and (d.cnpj in c.cnpjs or c.chave_tel in {d.estab.get("_f1"), d.estab.get("_f2")})):
                revisao.append((c.contact_id, "receita: lead de UF onde a empresa não tem estabelecimento", d.cnpj))
                continue
            escolhidos.setdefault(ch, (d, existente, []))[2].append(c.contact_id)
    det, sim = detalhes(rf, sorted({d.cnpj for d, ex, _ in escolhidos.values() if not ex}), data_base, endereco)
    por_lead, novas = {}, {}
    for ch, (d, existente, leads) in escolhidos.items():
        fonte = f"receita_{d.origem}"
        if existente:
            cont["receita|ligar_existente"] += 1
            for lid in leads:
                por_lead[lid] = {"company_id": existente, "fonte": fonte, "conf": d.confianca}
            continue
        if d.cnpj not in novas:
            receita, reg = receita_do_estab(d.estab, det.get(d.cnpj, {}), sim, regime)
            novas[d.cnpj] = {"tipo": "empresa", "acao": "criar", "fonte": "leads_bitrix", "grupo": ch, "nome_citado": g_nome(ch, grupos),
                             "cnpj": d.cnpj, "company_id": None, "data_base": data_base, "cnpj_origem": d.origem,
                             "cnpj_confianca": d.confianca, "papeis": ["cliente"], "papel_fonte": "cliente:lead_bitrix",
                             "papel_confianca": "média", "categoria": None, "tipo_atuacao": None, "prova_papel": "",
                             "receita": receita, "regime": reg, "contatos": [], "leads": []}
        novas[d.cnpj]["leads"] += leads
        for lid in leads:
            por_lead[lid] = {"cnpj_novo": d.cnpj, "fonte": fonte, "conf": d.confianca}
    cont["receita|criar"] = len(novas)
    return {"por_lead": por_lead, "novas": list(novas.values())}, revisao, cont


def g_nome(ch: str, grupos: dict[str, E.Grupo]) -> str:
    return grupos[ch].nome
