#!/usr/bin/env python3
"""Padroniza o nome dos PAs no CRM: "Sicoob X | PA Cidade/UF - NN" (regra do dono, 06/12/2026).

Vale para qualquer sistema de cooperativa de crédito (Sicoob, Sicredi, Cresol, Unicred, Ailos...):
o nome da singular, " | PA ", a cidade, "/", a UF, " - " e o número do PA com 2 dígitos.

Grupos (só `companies` com tipo_cooperativa = 'PAC' e não excluídas):
- A: nome no padrão de outubro ("… | PA Cidade - NN", sem UF). Recebe a UF do endereço do próprio PA
  (company_addresses/cidades, extra_data_rf, IBGE do BCB em merge_notes). A cidade do nome tem de bater
  com a cidade de uma dessas fontes (sem acento e sem caixa). Não bateu ou UF ambígua: vira exceção.
- B: nome fora de padrão. O nome novo é montado com a singular, a cidade/UF e o número do PA e cada
  parte é conferida em fontes independentes. CONFIÁVEL = as 3 partes confirmadas por 2 fontes, sem
  divergência; PROVÁVEL = alguma parte com 1 fonte só ou com divergência; SEM DADOS = falta alguma parte.
- Unimed, agro e bancos não são PA de cooperativa de crédito: vão para a lista à parte, sem renomear.

Com --aplicar grava só A (UF) e B CONFIÁVEL, um lote por transação. Cada linha só é alterada se o nome e
o extra_data_rf ainda forem os lidos (trava otimista). O nome antigo fica em
extra_data_rf.nome_pa_padrao.anterior (merge_notes não serve: é texto livre separado por "|", o mesmo
caractere do nome). Rodar de novo não muda nada: o nome já está no padrão novo. --reverter desfaz.

Uso (a conexão vem SÓ da variável SINGU_DB_URL):
  python3 renomear_pa_padrao.py --planilhas DIR --saida DIR             # simulação (padrão)
  python3 renomear_pa_padrao.py --planilhas DIR --saida DIR --aplicar   # grava
  python3 renomear_pa_padrao.py --saida DIR --reverter [--aplicar]      # desfaz o que este script gravou
Dependências: psycopg 3, openpyxl (só para --planilhas).
"""
from __future__ import annotations

import argparse
import csv
import datetime as dt
import json
import os
import re
import sys
import unicodedata
from collections import Counter, defaultdict
from pathlib import Path

import psycopg
from psycopg.types.json import Jsonb

CHAVE = "nome_pa_padrao"
UFS = set("AC AL AM AP BA CE DF ES GO MA MG MS MT PA PB PE PI PR RJ RN RO RR RS SC SE SP TO".split())
CEP_UF = [(1000, 19999, "SP"), (20000, 28999, "RJ"), (29000, 29999, "ES"), (30000, 39999, "MG"),
          (40000, 48999, "BA"), (49000, 49999, "SE"), (50000, 56999, "PE"), (57000, 57999, "AL"),
          (58000, 58999, "PB"), (59000, 59999, "RN"), (60000, 63999, "CE"), (64000, 64999, "PI"),
          (65000, 65999, "MA"), (66000, 68899, "PA"), (68900, 68999, "AP"), (69000, 69299, "AM"),
          (69300, 69399, "RR"), (69400, 69899, "AM"), (69900, 69999, "AC"), (70000, 72799, "DF"),
          (72800, 72999, "GO"), (73000, 73699, "DF"), (73700, 76799, "GO"), (76800, 76999, "RO"),
          (77000, 77999, "TO"), (78000, 78899, "MT"), (79000, 79999, "MS"), (80000, 87999, "PR"),
          (88000, 89999, "SC"), (90000, 99999, "RS")]
RX_NOVO = re.compile(r" \| PA .+/[A-Z]{2} - \d{2,3}$")
RX_FORA = re.compile(r"\b(unimed|uniodonto|rabobank|banco|bank|agroindustrial|agropecuari\w*|cooperativa agr\w*|veiling|florestal)\b")
RX_SUFIXO_COOP = re.compile(r"\s*-\s*\d{3,4}(-\d)?\s*$")
RX_CREDITO = re.compile(r"cred|sicoob|sicredi|cresol|ailos|sisprime|uniprime")
GENERICOS = {"sicoob", "sicredi", "cresol", "unicred", "ailos", "cooperativa", "coop", "de", "do", "da", "dos", "das",
             "credito", "e", "livre", "admissao", "mutuo", "economia", "ltda", "central", "singular"}
SISTEMAS = {"sicoob", "sicredi", "cresol", "unicred", "ailos", "credisis", "sisprime", "uniprime"}
RX_NUM_NOME = [re.compile(r"\bpac?\s*(?:n[o°º]?\.?\s*)?(\d{1,3})\b", re.I), re.compile(r"^\s*(\d{1,3})\s*[-–]\s"),
               re.compile(r"[-–]\s*(\d{1,3})\s*$")]

SQL_PA = r"""
select c.id::text, c.nome_crm, regexp_replace(coalesce(c.cnpj, ''), '\D', '', 'g'), c.numero_cooperativa,
       c.merge_notes, c.extra_data_rf, s.id::text, s.nome_crm, s.tipo_cooperativa,
       (select x.cnae_codigo from public.company_cnaes x where x.company_id = s.id and x.is_principal limit 1),
       (select x.cnae_codigo from public.company_cnaes x where x.company_id = c.id and x.is_principal limit 1),
       s.numero_cooperativa, c.numero_cooperativa_singular
from public.companies c left join public.companies s on s.id = c.singular_id
where c.tipo_cooperativa = 'PAC' and c.deleted_at is null order by c.id"""
SQL_END = r"""
select a.company_id::text, a.cidade, a.estado, a.cidade_ibge, a.cep from public.company_addresses a
join public.companies c on c.id = a.company_id where c.tipo_cooperativa = 'PAC' and c.deleted_at is null"""
SQL_SING = r"""
select left(regexp_replace(c.cnpj, '\D', '', 'g'), 8), c.id::text, c.nome_crm,
       (select x.cnae_codigo from public.company_cnaes x where x.company_id = c.id and x.is_principal limit 1)
from public.companies c where c.tipo_cooperativa = 'SINGULAR' and c.deleted_at is null
  and length(regexp_replace(coalesce(c.cnpj, ''), '\D', '', 'g')) = 14"""
SQL_UPD = """
update public.companies set nome_crm = %(novo)s, nome_crm_atualizado_em = now(), extra_data_rf = %(extra)s
where id = %(id)s and deleted_at is null and nome_crm = %(antigo)s
  and extra_data_rf is not distinct from %(extra_lido)s::jsonb"""


def norm(s) -> str:
    s = unicodedata.normalize("NFKD", str(s or ""))
    return re.sub(r"[^a-z0-9]+", " ", "".join(c for c in s if not unicodedata.combining(c)).lower()).strip()


def inteiro(v):
    v = str(v or "").strip()
    return int(v) if re.fullmatch(r"\d{1,7}", v) else None


def uf_do_cep(cep):
    d = re.sub(r"\D", "", str(cep or ""))
    return next((uf for a, b, uf in CEP_UF if len(d) == 8 and a <= int(d[:5]) <= b), None)


def como_dict(v):
    """extra_data_rf/merge_notes podem ser objeto, texto com JSON dentro, texto livre ou lista desses."""
    if isinstance(v, dict):
        return v
    if isinstance(v, list):  # lista: o preencher_receita_bigquery.py acrescenta o rastro como novo item
        d = {}
        for item in v:
            d.update(como_dict(item))
        return d
    if isinstance(v, str) and v.lstrip().startswith("{"):
        try:
            d = json.loads(v)
            return d if isinstance(d, dict) else {}
        except ValueError:
            return {}
    return {}


class Base:
    def __init__(self, conn, pasta_planilhas):
        self.cid, self.por_nome = {}, defaultdict(set)
        for ibge, nome, uf in conn.execute("select ibge_code, nome, uf from public.cidades"):
            self.cid[ibge] = (nome, uf.strip())
            self.por_nome[norm(nome)].add(ibge)
        self.pas = conn.execute(SQL_PA).fetchall()
        self.ends = defaultdict(list)
        for cid_, cidade, estado, ibge, cep in conn.execute(SQL_END):
            self.ends[cid_].append((cidade, estado, ibge, cep))
        self.sing_raiz = defaultdict(list)
        for raiz, sid, nome, cnae in conn.execute(SQL_SING):
            self.sing_raiz[raiz].append((sid, nome, cnae))
        self.prefixos = defaultdict(Counter)  # grafia já usada nos nomes " | PA " de cada singular
        for p in self.pas:
            if " | PA " in p[1]:
                pre = p[1].split(" | PA ")[0]
                self.prefixos[norm(pre)][pre] += 1
        self.planilha, self.plan_coop = carregar_planilhas(pasta_planilhas) if pasta_planilhas else ({}, {})

    def ibge(self, cidade, uf):
        uf = (uf or "").strip().upper()
        ach = [i for i in self.por_nome.get(norm(cidade), ()) if not uf or self.cid[i][1] == uf]
        return ach[0] if len(ach) == 1 else None

    def prefixo(self, nome_singular):
        base = limpar_singular(nome_singular)
        usados = self.prefixos.get(norm(base))
        return usados.most_common(1)[0][0] if usados else base


def limpar_singular(nome):
    """'Sicoob Credivar - 3180' -> 'Sicoob Credivar'; 'Ailos Civia - São Bento do Sul/sc' -> 'Ailos Civia';
    'Cooperativa de Crédito ... - Credifoz' -> 'Credifoz'; 'Unicred - Florianópolis/sc' -> 'Unicred Florianópolis'."""
    s = RX_SUFIXO_COOP.sub("", nome).strip()
    m = re.search(r"\s*-\s*([^-]+)/[A-Za-z]{2}$", s)
    if m:
        s = s[:m.start()].strip()
        if norm(s) in SISTEMAS:
            s = f"{s} {m.group(1).strip()}"
    s = RX_SUFIXO_COOP.sub("", s).strip()
    partes = [p.strip() for p in s.split(" - ")]
    if len(partes) == 2:
        coop = [p for p in partes if re.match(r"(?i)coop(erativa|\.)", p)]
        marca = [p for p in partes if p not in coop]
        if len(coop) == 1 and marca and len(marca[0].split()) <= 4:
            s = marca[0]
    if not re.match(r"(?i)coop(erativa|\.)", s):
        s = re.sub(r"\s+Cooperativa de .*$", "", s)
    s = re.sub(r"(?i)^(\w+)(\s+\1)+\b", r"\1", s)  # "Sicoob Sicoob Imob.vc"
    return re.sub(r"(?i)^(sicoob|sicredi|cresol|unicred|ailos|credisis|sisprime|uniprime)\s*-\s*", r"\1 ", s)


def carregar_planilhas(pasta):
    """Índices: CNPJ filial -> [(ibge, nº PA, cooperativa)] e (sistema, nº coop, nº PA) -> {ibge} (Sicoob/Sicredi)."""
    import openpyxl  # só quando há planilhas
    idx, por_coop = defaultdict(list), defaultdict(set)
    for arq in sorted(Path(pasta).rglob("*_AGENCIAS_AUDITADAS_*.xlsx")):
        ws = openpyxl.load_workbook(arq, read_only=True, data_only=True).worksheets[2]
        linhas = ws.iter_rows(values_only=True)
        cab = [str(h or "").strip() for h in next(linhas)]
        col = lambda *ns: next((cab.index(n) for n in ns if n in cab), None)  # noqa: E731
        c_cnpj = next((i for i, h in enumerate(cab) if h.startswith("CNPJ filial")), None)
        c_ibge, c_num = col("Cód. IBGE"), col("Nº PA", "Cód. Posto", "Nº do PA (Ailos)")
        c_coop, c_ncoop = col("Cooperativa"), col("Nº Cooperativa", "Cód. Cooperativa")
        sistema = arq.name.split("_")[0].lower()
        if c_cnpj is None or c_ibge is None:
            continue
        for r in linhas:
            cnpj = re.sub(r"\D", "", str(r[c_cnpj] or ""))
            num = str(r[c_num] or "").strip() if c_num is not None else ""
            num = int(num) if re.fullmatch(r"\d{1,3}", num) else None
            ibge = inteiro(r[c_ibge])
            if len(cnpj) == 14:
                idx[cnpj].append((ibge, num, str(r[c_coop] or "") if c_coop is not None else ""))
            ncoop = inteiro(r[c_ncoop]) if c_ncoop is not None else None
            if ncoop and num is not None and ibge:
                por_coop[(sistema, ncoop, num)].add(ibge)
    return idx, por_coop


def fontes_cidade(b, pa):
    """ibge -> conjunto de fontes que apontam aquela cidade."""
    pid, merge_notes, extra = pa[0], pa[4], como_dict(pa[5])
    f = defaultdict(set)
    for cidade, estado, ibge, cep in b.ends.get(pid, ()):
        i = ibge if ibge in b.cid else b.ibge(cidade, estado or uf_do_cep(cep))
        if i:
            f[i].add("endereco")
    i = inteiro(extra.get("ibge_rfb"))
    for cand in (i if i in b.cid else None,
                 b.ibge(extra.get("cidade_rfb"), extra.get("uf_rfb") or uf_do_cep(extra.get("cep_rfb")))
                 if extra.get("cidade_rfb") else None,
                 b.ibge(extra.get("municipio"), extra.get("uf")) if extra.get("municipio") else None):
        if cand:
            f[cand].add("receita")
    m = re.search(r"IBGE:(\d{7})", json.dumps(merge_notes, ensure_ascii=False) if merge_notes else "")
    if m and int(m.group(1)) in b.cid:
        f[int(m.group(1))].add("bcb")
    for ibge, _, _ in b.planilha.get(pa[2], ()):
        if ibge in b.cid:
            f[ibge].add("planilha")
    return f


def sistema_coop(nome_singular, pa):
    """(sistema, nº da cooperativa) para Sicoob/Sicredi: sufixo '- 3180' do nome ou campos de número."""
    sis = next((x for x in ("sicoob", "sicredi") if norm(nome_singular).startswith(x)), None)
    m = re.search(r"-\s*(\d{4})(?:-\d)?\s*$", nome_singular or "")
    nums = {int(v) for v in (m.group(1) if m else None, pa[11], pa[12]) if re.fullmatch(r"\d{4}", str(v or "").strip())}
    return (sis, nums.pop()) if sis and len(nums) == 1 else None


def fora_de_credito(pa, sing_cnpj):
    """Unimed, agro e bancos. Olha o 1º trecho do nome (a singular), não o local: "PA Hospital Unimed" de um
    Sicoob continua sendo crédito. O CNAE da dona do CNPJ só vale se o nome do PA não indicar crédito; o do
    vínculo singular_id não vale (há muitos vínculos errados)."""
    seg = norm(re.split(r" \| | - ", pa[1])[0])
    m = RX_FORA.search(seg)
    if m and not RX_CREDITO.search(seg):
        return f"nome: {m.group(1)}"
    cnae = sing_cnpj[2] if sing_cnpj else None
    if cnae and not str(cnae).startswith("6424") and not RX_CREDITO.search(norm(pa[1])):
        return f"CNAE {cnae} da singular dona do CNPJ"
    return None


def nome_final(prefixo, b, ibge, num):
    nome, uf = b.cid[ibge]
    return f"{prefixo} | PA {nome}/{uf} - {num:02d}"


def grupo_a(b, pa, fontes):
    """Padrão de outubro: só acrescenta a UF (cidade com a grafia oficial do IBGE)."""
    pre, resto = pa[1].split(" | PA ", 1)
    m = re.search(r"\s+-\s+(\d{1,3}|S/N)\s*$", resto, re.I)
    if not m:
        return None, "sem número do PA no fim do nome"
    if not m.group(1).isdigit():
        return None, "número do PA ausente (S/N)"
    cidade = resto[:m.start()].strip()
    uf_nome = None
    mu = re.search(r"\s*(?:/|-|\s)\s*([A-Za-z]{2})$", cidade)
    if mu and mu.group(1).upper() in UFS:
        uf_nome, cidade_sem_uf = mu.group(1).upper(), cidade[:mu.start()].strip()
    else:
        cidade_sem_uf = cidade
    variantes = {norm(cidade), norm(cidade_sem_uf), re.sub(r"^(de|do|da|dos|das) ", "", norm(cidade_sem_uf))}
    bate = {i for i in fontes if norm(b.cid[i][0]) in variantes}
    if not fontes:
        return None, "PA sem endereço com cidade/UF"
    if not bate:
        vistos = ", ".join(f"{b.cid[i][0]}/{b.cid[i][1]}" for i in fontes)
        nomes = [norm(b.cid[i][0]) for i in fontes]
        n = norm(cidade_sem_uf)
        if any(n.startswith(c + " ") for c in nomes):
            tipo = "nome tem bairro/complemento além da cidade"
        elif any(set(n.split()) <= set(c.split()) for c in nomes):
            tipo = "cidade abreviada no nome"
        else:
            tipo = "cidade do nome não é a do endereço"
        return None, f"{tipo} ({cidade} × {vistos})"
    if all(fontes[i] == {"planilha"} for i in bate):
        return None, f"cidade só na planilha auditada, sem endereço do PA no CRM ({cidade})"
    bate = {i for i in bate if fontes[i] != {"planilha"}}
    ufs = {b.cid[i][1] for i in bate}
    if len(ufs) > 1:
        return None, f"UF ambígua ({', '.join(sorted(ufs))})"
    if uf_nome and uf_nome not in ufs:
        return None, f"UF escrita no nome ({uf_nome}) difere do endereço ({ufs.pop()})"
    ibge = max(bate, key=lambda i: len(fontes[i]))
    return nome_final(pre, b, ibge, int(m.group(1))), ibge


def escolher(cands):
    """cands: valor -> fontes. Devolve (valor, nº de fontes, divergência?)."""
    if not cands:
        return None, 0, False
    valor = max(cands, key=lambda v: len(cands[v]))
    return valor, len(cands[valor]), len(cands) > 1


def grupo_b(b, pa, fontes, sing_vinc, sing_cnpj):
    nome = pa[1]
    # singular: vínculo singular_id x dona do CNPJ (raiz do CNPJ do PA)
    sing = defaultdict(set)
    if sing_vinc:
        sing[sing_vinc[0]].add("vinculo")
    if sing_cnpj:
        sing[sing_cnpj[0]].add("cnpj")
    for x in (sing_vinc, sing_cnpj):
        for _, _, coop in b.planilha.get(pa[2], ()):
            marca = set(norm(coop).split()) - GENERICOS
            if x and marca and marca <= set(norm(x[1]).split()):
                sing[x[0]].add("planilha")
    s_id, s_n, s_div = escolher(sing)
    s_nome = next((x[1] for x in (sing_vinc, sing_cnpj) if x and x[0] == s_id), None)
    # cidade/UF: o nome atual só confirma uma cidade que outra fonte já trouxe
    cid = {i: set(f) for i, f in fontes.items()}
    for i in cid:
        if re.search(rf"\b{re.escape(norm(b.cid[i][0]))}\b", norm(nome)):
            cid[i].add("nome")
    c_ibge, c_n, c_div = escolher(cid)
    # número do PA: campo numero_cooperativa, nome atual, planilha auditada
    num = defaultdict(set)
    campo = int(pa[3]) if re.fullmatch(r"\d{1,3}", str(pa[3] or "").strip()) else None
    if campo is not None:
        num[campo].add("campo")
    achados = {int(m.group(1)) for rx in RX_NUM_NOME for m in rx.finditer(nome)}
    if len(achados) == 1:
        num[achados.pop()].add("nome")
    plan = {n for _, n, _ in b.planilha.get(pa[2], ()) if n is not None}
    if len(plan) == 1:
        num[plan.pop()].add("planilha")
    chave = sistema_coop(s_nome, pa) if s_id else None
    if chave:
        for n in list(num) or [None]:
            if n is None:  # sem número: a planilha da cooperativa tem um único PA nesta cidade?
                achou = [k[2] for k, v in b.plan_coop.items() if k[:2] == chave and set(cid) & v]
                if len(achou) != 1:
                    continue
                n = achou[0]
            bate = b.plan_coop.get((*chave, n), set()) & set(cid)
            if bate:
                num[n].add("planilha")
                sing[s_id].add("planilha")
                for i in bate:
                    cid[i].add("planilha")
        s_id, s_n, s_div = escolher(sing)
        c_ibge, c_n, c_div = escolher(cid)
    n_val, n_n, n_div = escolher(num)
    falta = [p for p, v in (("singular", s_id), ("cidade/UF", c_ibge), ("número", n_val)) if v is None]
    if falta:
        classe, novo = "SEM DADOS", ""
    else:
        novo = nome_final(b.prefixo(s_nome), b, c_ibge, n_val)
        ok = min(s_n, c_n, n_n) >= 2 and not (s_div or c_div or n_div)
        classe = "CONFIÁVEL" if ok else "PROVÁVEL"
    det = {"singular": f"{s_nome or ''} [{'+'.join(sorted(sing.get(s_id, ())))}]{' DIVERGE' if s_div else ''}",
           "cidade": (f"{b.cid[c_ibge][0]}/{b.cid[c_ibge][1]} [{'+'.join(sorted(cid[c_ibge]))}]"
                      f"{' DIVERGE' if c_div else ''}") if c_ibge else "",
           "numero": f"{n_val if n_val is not None else ''} [{'+'.join(sorted(num.get(n_val, ())))}]"
                     f"{' DIVERGE' if n_div else ''}",
           "falta": ", ".join(falta)}
    return classe, novo, det


def analisar(b):
    res = {"novo": [], "A": [], "A_exc": [], "B": [], "fora": [], "vinculo_errado": 0}
    for pa in b.pas:
        nome = pa[1]
        if RX_NOVO.search(nome):
            res["novo"].append(pa)
            continue
        raiz = pa[2][:8] if len(pa[2]) == 14 else ""
        donos = b.sing_raiz.get(raiz, [])
        sing_cnpj = donos[0] if len({norm(RX_SUFIXO_COOP.sub("", d[1])) for d in donos}) == 1 else None
        sing_vinc = (pa[6], pa[7], pa[9]) if pa[8] == "SINGULAR" else None
        motivo = fora_de_credito(pa, sing_cnpj)
        # singular que não é de crédito (Unimed, banco) num PA de crédito = vínculo/CNPJ errado: não vale como fonte
        if not motivo and sing_vinc and sing_vinc[2] and not str(sing_vinc[2]).startswith("6424"):
            res["vinculo_errado"] += 1
        sing_vinc, sing_cnpj = (x if x and (not x[2] or str(x[2]).startswith("6424")) else None
                                for x in (sing_vinc, sing_cnpj))
        grupo = "A" if " | PA " in nome else "B"
        if motivo:
            res["fora"].append((pa, grupo, motivo))
            continue
        fontes = fontes_cidade(b, pa)
        if grupo == "A":
            novo, info = grupo_a(b, pa, fontes)
            if novo:
                res["A"].append((pa, novo, info, "+".join(sorted(fontes[info]))))
            else:
                res["A_exc"].append((pa, info, "; ".join(f"{b.cid[i][0]}/{b.cid[i][1]} [{'+'.join(sorted(f))}]"
                                                         for i, f in fontes.items())))
        else:
            res["B"].append((pa, *grupo_b(b, pa, fontes, sing_vinc, sing_cnpj)))
    # nome novo repetido em mais de um PA (provável duplicata no CRM): não grava nenhum deles
    usados = Counter([x[1] for x in res["A"]] + [p[1] for p in res["novo"]])
    for x in list(res["A"]):
        if usados[x[1]] > 1:
            res["A"].remove(x)
            res["A_exc"].append((x[0], f"nome novo repetido em outro PA (possível duplicata): {x[1]}", ""))
    usados.update(x[2] for x in res["B"] if x[1] == "CONFIÁVEL")
    for k, x in enumerate(res["B"]):
        if x[1] == "CONFIÁVEL" and usados[x[2]] > 1:
            res["B"][k] = (x[0], "PROVÁVEL", x[2], {**x[3], "falta": "nome igual ao de outro PA (cadastro duplicado?)"})
    return res


def gravar_csv(caminho, cab, linhas):
    with open(caminho, "w", newline="", encoding="utf-8") as f:
        w = csv.writer(f)
        w.writerow(cab)
        w.writerows(linhas)


def relatorio(res, saida):
    cls = Counter(x[1] for x in res["B"])
    gravar_csv(saida / "A_recebem_uf.csv", ["id", "antes", "depois", "fontes_da_cidade"],
               [(p[0], p[1], novo, f) for p, novo, _, f in res["A"]])
    gravar_csv(saida / "A_excecoes.csv", ["id", "nome_atual", "motivo", "cidades_nas_fontes"],
               [(p[0], p[1], m, c) for p, m, c in res["A_exc"]])
    gravar_csv(saida / "B_simulacao.csv", ["id", "antes", "depois", "classe", "singular", "cidade_uf", "numero", "falta"],
               [(p[0], p[1], novo, c, d["singular"], d["cidade"], d["numero"], d["falta"]) for p, c, novo, d in res["B"]])
    gravar_csv(saida / "fora_de_credito.csv", ["id", "nome_atual", "grupo", "motivo"],
               [(p[0], p[1], g, m) for p, g, m in res["fora"]])
    mot = Counter(re.sub(r" \(.*", "", m) for _, m, _ in res["A_exc"])
    fora = Counter(re.sub(r"CNAE \d+", "CNAE não crédito", m) for _, _, m in res["fora"])
    ex = lambda linhas: "\n".join(f"- `{a}` → `{d}`" for a, d in linhas[:10]) or "- (nenhum)"  # noqa: E731
    md = [f"# Nome do PA no padrão \"Singular | PA Cidade/UF - NN\" — {dt.date.today():%d/%m/%Y}", "",
          f"PAs ativos: {sum(len(res[k]) for k in ('novo', 'A', 'A_exc', 'B', 'fora'))} · já no padrão novo: "
          f"{len(res['novo'])} · fora de crédito (sem renomear): {len(res['fora'])}", "",
          f"## A — padrão de outubro ({len(res['A']) + len(res['A_exc']) + sum(g == 'A' for _, g, _ in res['fora'])} PAs)",
          f"- recebem a UF: **{len(res['A'])}**\n- exceções (não alterar): **{len(res['A_exc'])}**"]
    md += [f"  - {m}: {n}" for m, n in mot.most_common()]
    md += ["", "Exemplos:", ex([(p[1], n) for p, n, _, _ in res["A"]]), "",
           f"## B — fora de padrão ({len(res['B']) + sum(g == 'B' for _, g, _ in res['fora'])} PAs, simulação)"]
    md += [f"- {c}: **{cls.get(c, 0)}**" for c in ("CONFIÁVEL", "PROVÁVEL", "SEM DADOS")]
    fraco = Counter()
    for _, c, _, d in res["B"]:
        if c == "PROVÁVEL":
            fraco.update(f"{k} {'com fontes divergentes' if 'DIVERGE' in d[k] else 'com 1 fonte só'}"
                         for k in ("singular", "cidade", "numero") if "DIVERGE" in d[k] or "+" not in d[k])
            fraco.update([d["falta"]] if d["falta"] else [])
    md += ["", "PROVÁVEL — o que impede de ser CONFIÁVEL (um PA pode ter mais de um motivo):"]
    md += [f"  - {m}: {n}" for m, n in fraco.most_common()]
    md += ["", "SEM DADOS — o que falta:"]
    md += [f"  - {m}: {n}" for m, n in Counter(d["falta"] for _, c, _, d in res["B"] if c == "SEM DADOS").most_common()]
    md += ["", f"PAs cujo vínculo singular_id aponta para Unimed/banco (vínculo ignorado): {res['vinculo_errado']}"]
    for c in ("CONFIÁVEL", "PROVÁVEL", "SEM DADOS"):
        linhas = [(p[1], novo or f"(falta: {d['falta']})") for p, cc, novo, d in res["B"] if cc == c]
        md += ["", f"### {c}", ex(linhas)]
    md += ["", "## Fora de crédito (Unimed, agro, bancos) — relatado, sem renomear"]
    md += [f"- {m}: {n}" for m, n in fora.most_common(15)]
    md += ["", "Exemplos:", "\n".join(f"- `{p[1]}` ({g}, {m})" for p, g, m in res["fora"][:10]) or "- (nenhum)"]
    md += ["", "Arquivos: A_recebem_uf.csv, A_excecoes.csv, B_simulacao.csv, fora_de_credito.csv"]
    (saida / "RELATORIO.md").write_text("\n".join(md) + "\n", encoding="utf-8")
    return "\n".join(md)


def extra_com_registro(atual, registro):
    """Acrescenta o registro sem mudar a forma do campo (objeto continua objeto, texto JSON continua texto)."""
    if atual is None:
        return {CHAVE: registro}
    if isinstance(atual, list):  # lista continua lista: atualiza o item do registro ou acrescenta um
        for i, item in enumerate(atual):
            if isinstance(item, dict) and CHAVE in item:
                return [*atual[:i], {**item, CHAVE: {**registro, "registro_anterior": item[CHAVE]}}, *atual[i + 1:]]
        return [*atual, {CHAVE: registro}]
    d = como_dict(atual)
    if not d and not (isinstance(atual, dict) or str(atual).strip() == "{}"):
        raise ValueError("extra_data_rf em formato desconhecido")
    if CHAVE in d:
        registro = {**registro, "registro_anterior": d[CHAVE]}
    d = {**d, CHAVE: registro}
    return d if isinstance(atual, dict) else json.dumps(d, ensure_ascii=False)


def aplicar(conn, alvos, lote, regra_por_id):
    agora = dt.datetime.now(dt.timezone.utc).isoformat(timespec="seconds")
    feitos = pulados = 0
    for ini in range(0, len(alvos), lote):
        with conn.transaction():
            for pid, antigo, novo, extra in alvos[ini:ini + lote]:
                try:
                    reg = {"anterior": antigo, "novo": novo, "regra": regra_por_id[pid], "em": agora}
                    novo_extra = extra_com_registro(extra, reg)
                except ValueError:
                    pulados += 1
                    continue
                cur = conn.execute(SQL_UPD, {"novo": novo, "extra": Jsonb(novo_extra), "id": pid, "antigo": antigo,
                                             "extra_lido": Jsonb(extra) if extra is not None else None})
                feitos += cur.rowcount
                pulados += 1 - cur.rowcount
        print(f"lote {ini // lote + 1}: {feitos} gravados até agora", file=sys.stderr)
    return feitos, pulados


def reverter(conn, aplicar_de_fato, lote):
    alvos = []
    for pid, nome, extra in conn.execute(
            "select id::text, nome_crm, extra_data_rf from public.companies "
            "where tipo_cooperativa = 'PAC' and deleted_at is null and extra_data_rf::text like %s", (f"%{CHAVE}%",)):
        reg = como_dict(extra).get(CHAVE) or {}
        if reg.get("novo") == nome and "anterior" in reg:
            alvos.append((pid, nome, reg["anterior"], extra))
    print(f"reverter: {len(alvos)} PAs com nome gravado por este script")
    if not aplicar_de_fato:
        return
    feitos, agora = 0, dt.datetime.now(dt.timezone.utc).isoformat(timespec="seconds")
    for ini in range(0, len(alvos), lote):
        with conn.transaction():
            for pid, nome, anterior, extra in alvos[ini:ini + lote]:
                if isinstance(extra, list):
                    novo_extra = [{**i, CHAVE: {**i[CHAVE], "revertido_em": agora}}
                                  if isinstance(i, dict) and CHAVE in i else i for i in extra]
                else:
                    d = dict(como_dict(extra))  # cópia: o valor lido segue intacto para a trava otimista
                    d[CHAVE] = {**d[CHAVE], "revertido_em": agora}
                    novo_extra = d if isinstance(extra, dict) else json.dumps(d, ensure_ascii=False)
                feitos += conn.execute(SQL_UPD, {
                    "novo": anterior, "id": pid, "antigo": nome, "extra_lido": Jsonb(extra),
                    "extra": Jsonb(novo_extra)}).rowcount
    print(f"revertidos: {feitos}")


def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("--saida", required=True, type=Path, help="pasta dos CSVs e do RELATORIO.md")
    ap.add_argument("--planilhas", type=Path, help="pasta com *_AGENCIAS_AUDITADAS_*.xlsx (fonte do grupo B)")
    ap.add_argument("--aplicar", action="store_true", help="grava (sem isto é só simulação)")
    ap.add_argument("--reverter", action="store_true", help="devolve o nome anterior gravado por este script")
    ap.add_argument("--lote", type=int, default=500)
    a = ap.parse_args()
    url = os.environ.get("SINGU_DB_URL")
    if not url:
        sys.exit("defina SINGU_DB_URL")
    a.saida.mkdir(parents=True, exist_ok=True)
    with psycopg.connect(url, autocommit=True) as conn:
        if not a.aplicar:
            conn.execute("set default_transaction_read_only = on")  # simulação não grava nem por engano
        if a.reverter:
            return reverter(conn, a.aplicar, a.lote)
        res = analisar(Base(conn, a.planilhas))
        print(relatorio(res, a.saida))
        if not a.aplicar:
            print("\nSIMULAÇÃO: nada foi gravado. Use --aplicar para gravar A (UF) e B CONFIÁVEL.")
            return
        alvos = [(p[0], p[1], novo, p[5]) for p, novo, _, _ in res["A"]]
        alvos += [(p[0], p[1], novo, p[5]) for p, c, novo, _ in res["B"] if c == "CONFIÁVEL"]
        regra = {p[0]: "A-uf" for p, *_ in res["A"]}
        regra |= {p[0]: "B-confiavel" for p, c, *_ in res["B"] if c == "CONFIÁVEL"}
        feitos, pulados = aplicar(conn, alvos, a.lote, regra)
        print(f"\nGRAVADO: {feitos} PAs · pulados (mudaram desde a leitura ou extra_data_rf ilegível): {pulados}")


if __name__ == "__main__":
    main()
