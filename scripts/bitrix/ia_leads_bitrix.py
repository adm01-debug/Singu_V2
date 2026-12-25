#!/usr/bin/env python3
"""Etapa de IA do ligar-leads: os leads do Bitrix que continuam SEM contato e SEM empresa no Singu depois do
ligar_leads_bitrix.py. Claude Haiku 5.5 (Message Batches, metade do preço, prefixo fixo em cache) lê os dados do lead e
trechos curtos (até 600 caracteres) das atividades dele e extrai empresa, CNPJ, domínio, cidade/UF, pessoa, categoria
(cliente, fornecedor, spam...) com prova; ia_leads_regras.py confere o que veio contra o texto e casa com o Singu.

Só SIMULAÇÃO (Singu só leitura). Escreve em --saida (chmod 700): plano.jsonl no MESMO formato do ligar_leads_bitrix.py
(aplicar com `ligar_leads_bitrix.py --aplicar --plano <saida>/plano.jsonl --saida <saida>`), RELATORIO.md (só contagens),
amostra_revisao.csv (60 linhas, semente fixa, coluna `conferido`), revisao.csv e vinculos_propostos.csv.
Sem --ia-executar: monta os textos, mede os tokens (count_tokens, grátis) e só estima o custo.
Teto duro de IA (--teto-usd, padrão US$ 5) somando o que a pasta já pagou; teto do BigQuery (--bq-teto-gb, padrão 15).

Variáveis: SINGU_DB_URL; ANTHROPIC_API_KEY (só com --ia-executar ou para contar tokens); GOOGLE_APPLICATION_CREDENTIALS.
"""
from __future__ import annotations

import argparse
import json
import os
import random
import sys
from collections import Counter, defaultdict
from contextlib import contextmanager
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "conversas"))
import ia_leads_regras as IR  # noqa: E402
import ligar_leads_bitrix as L  # noqa: E402
import ligar_leads_regras as R  # noqa: E402
from conversas_empresas import norm_empresa  # noqa: E402

TMP = Path.home() / "projetos/_tmp/claude"
MODELO = "claude-haiku-5-5"
PRECO_LOTE = (0.10 / 2, 0.50 / 2)  # US$/milhão de tokens (entrada, saída) na Batch API
SAIDA_POR_CASO = 450  # tokens de saída esperados (JSON + raciocínio em esforço baixo)
COLS_AMOSTRA = ["tipo", "bitrix_lead_id", "lead_nome", "lead_empresa", "lead_emails", "lead_fones", "status_lead", "ia_empresa",
                "ia_cnpj", "ia_dominio", "ia_cidade_uf", "ia_pessoa", "ia_categoria", "ia_confianca", "ia_prova", "proposta",
                "alvo", "alvo_id_ou_cnpj", "fonte", "confianca", "prova", "conferido"]
COLS_REV = ["bitrix_lead_id", "lead_id", "motivo", "lead_nome", "lead_empresa", "lead_emails", "lead_fones", "ia_empresa",
            "ia_cnpj", "ia_categoria", "ia_confianca", "ia_prova", "detalhe"]

SQL_LOCAL = """select distinct on (company_id) company_id::text, cidade, upper(trim(estado)) from public.company_addresses
  where cidade is not null or estado is not null order by company_id, is_primary desc nulls last"""
SQL_PROPRIAS = """select id::text, regexp_replace(coalesce(cnpj, ''), '\\D', '', 'g') from public.companies
  where deleted_at is null and (nome_crm ~* %(re)s or razao_social ~* %(re)s or nome_fantasia ~* %(re)s)"""
SQL_ESTAB_CNPJ = """select cnpj, cnpj_basico, identificador_matriz_filial, nome_fantasia, situacao_cadastral, cnae_fiscal_principal,
  sigla_uf, id_municipio, data_situacao_cadastral, data_inicio_atividade, cnae_fiscal_secundaria
from `basedosdados.br_me_cnpj.estabelecimentos` where data = @data_base and cnpj in unnest(@cnpjs)"""


def log(m: str) -> None:
    print(f"ia-leads: {m}", file=sys.stderr, flush=True)


def conectar(tentativas: int = 4):
    """Pool de sessão do Singu às vezes segura a conexão sem responder: timeout curto e nova tentativa."""
    import psycopg  # noqa: PLC0415
    for n in range(1, tentativas + 1):
        try:
            return psycopg.connect(os.environ["SINGU_DB_URL"], autocommit=True, connect_timeout=30)
        except psycopg.OperationalError as e:
            if n == tentativas:
                raise
            log(f"conexão ao Singu falhou ({type(e).__name__}); tentativa {n + 1}")


def carregar(conn) -> dict:
    dados = L.carregar(conn)
    dados["local"] = {cid: (norm_empresa(c) if c else None, uf if uf in IR.UFS else None) for cid, c, uf in conn.execute(SQL_LOCAL)}
    re_p = r"promo\s*brindes|brindes\s*web|brasil\s*marcas|promo\s*gifts"
    prop = conn.execute(SQL_PROPRIAS, {"re": re_p}).fetchall()
    dados["proprias"] = {i for i, _ in prop}
    dados["cnpjs_proprios"] = {c for _, c in prop if len(c) == 14}
    return dados


def atividades_por_lead(ativ: dict, alvos: set[int]) -> dict[int, list[dict]]:
    import atividades_bitrix_mapa as M  # noqa: PLC0415
    por = defaultdict(list)
    for a in ativ.values():
        for b in M.leads_da_atividade(a):
            if b in alvos:
                por[b].append(a)
    for b in por:
        por[b].sort(key=lambda a: str(a.get("CREATED") or ""), reverse=True)
    return por


@contextmanager
def prefixo_em_cache(iac):
    """A instrução (igual em todos os pedidos) vai com cache_control: leitura a 0,1x do preço. Envolve a requisicao do
    ia_conversas só durante este lote (sem mexer no módulo compartilhado com as PRs #623/#625)."""
    original = iac.requisicao

    def com_cache(*args, **kw):
        r = original(*args, **kw)
        r["params"]["system"] = [{"type": "text", "text": r["params"]["system"], "cache_control": {"type": "ephemeral"}}]
        return r
    iac.requisicao = com_cache
    try:
        yield
    finally:
        iac.requisicao = original


def tokens_cache(cli, pasta: Path) -> tuple[int, int]:
    """Tokens do cache de prompt (gravados, lidos) do lote — o gasto.json do EtapaIA só soma input/output sem cache."""
    arq = pasta / "lote_haiku.json"
    if not arq.exists():
        return 0, 0
    cw = cr = 0
    for r in cli.messages.batches.results(json.loads(arq.read_text())["id"]):
        if r.result.type == "succeeded":
            u = r.result.message.usage
            cw += u.cache_creation_input_tokens or 0
            cr += u.cache_read_input_tokens or 0
    return cw, cr


def contar_tokens(cli, casos: dict, n: int = 40) -> tuple[float, int]:
    """count_tokens (grátis) numa amostra fixa -> (caracteres por token, tokens do prefixo fixo)."""
    from ia_conversas import requisicao  # noqa: PLC0415
    amostra = random.Random(L.SEMENTE).sample(sorted(casos), min(n, len(casos)))
    chars = toks = 0
    for k in amostra:
        p = requisicao("x", MODELO, casos[k], IR.INSTRUCAO, IR.ESQUEMA)["params"]
        r = cli.messages.count_tokens(model=MODELO, system=p["system"], messages=p["messages"])
        chars += len(casos[k]) + len(IR.INSTRUCAO)
        toks += r.input_tokens
    vazio = cli.messages.count_tokens(model=MODELO, system=IR.INSTRUCAO, messages=[{"role": "user", "content": "x"}]).input_tokens
    return chars / toks, vazio


def receita_cnpjs(a, cnpjs: list[str]) -> tuple[dict, str]:
    """CNPJs citados que não estão no Singu -> dados da Receita (estabelecimento sem endereço + empresa + Simples)."""
    if not cnpjs or a.sem_receita:
        return {}, "Receita não consultada" + (" (--sem-receita)" if a.sem_receita else " (nenhum CNPJ novo)")
    from google.cloud import bigquery  # noqa: PLC0415

    from criar_empresas_conversas import receita_do_estab  # noqa: PLC0415
    from receita_conversas import SQL_EMPRESAS_RAIZ, SQL_SIMPLES, Receita, regime  # noqa: PLC0415
    rf = Receita(bigquery.Client(project=a.projeto_bq), a.bq_teto_gb, a.saida / "receita")
    rf.gb = rf.gb_acumulado() if (a.saida / "receita" / "gasto.json").exists() else 0.0  # teto vale para a pasta toda, não por rodada
    d = bigquery.ScalarQueryParameter("data_base", "DATE", a.data_base)
    est = {r["cnpj"]: r for r in rf._rodar("estabelecimentos dos CNPJs citados", SQL_ESTAB_CNPJ, [d, rf._p("cnpjs", "STRING", cnpjs)])}
    basicos = sorted({c[:8] for c in est})
    emp = {r["cnpj_basico"]: r for r in rf._rodar("empresas das raízes", SQL_EMPRESAS_RAIZ, [d, rf._p("basicos", "STRING", basicos)])} if basicos else {}
    sim, nota_sim = {}, ""
    try:  # o regime (Simples) é só informativo: sem espaço no teto, segue sem ele em vez de estourar
        sim = {r["cnpj_basico"]: r for r in rf._rodar("simples", SQL_SIMPLES, [rf._p("basicos", "STRING", basicos)])} if basicos else {}
    except RuntimeError as e:
        nota_sim = f"; Simples NÃO consultado ({e})"
        print(f"  {nota_sim[2:]}", flush=True)
    out = {}
    for c, e in est.items():
        x = {**e, **{k: (emp.get(e["cnpj_basico"]) or {}).get(k) for k in ("razao_social", "natureza_juridica", "capital_social", "porte")}}
        out[c] = {"estab": x, **dict(zip(("receita", "regime"), receita_do_estab(x, e, sim, regime)))}
    return out, (f"Receita: partição {a.data_base}; BigQuery {rf.gb_acumulado():.2f} GB acumulados na pasta "
                 f"{a.saida / 'receita'}); {len(cnpjs)} CNPJs consultados, {len(est)} achados{nota_sim}")


def simular(a) -> int:
    a.saida.mkdir(parents=True, exist_ok=True)
    a.saida.chmod(0o700)
    with conectar() as conn:  # uma conexão, só leitura, fechada aqui
        conn.execute("set default_transaction_read_only = on; set statement_timeout = '30min'")
        dados = carregar(conn)
    log(f"Singu lido: {len(dados['leads'])} leads")
    bitrix = L.ler_bitrix(a.leads_bitrix)
    ref = R.Referencia.de_singu(dados["singu"], dados["fones_empresa"])
    linhas = [ln for ln in dados["leads"] if not ln["contact_id"] and not ln["company_id"]]
    if a.limite:
        linhas = random.Random(L.SEMENTE).sample(linhas, min(a.limite, len(linhas)))
    leads = {ln["id"]: R.montar_lead(ln, bitrix.get(ln["bitrix_lead_id"])) for ln in linhas}
    cont: Counter = Counter({"alvo": len(linhas)})
    revisao: list[tuple] = []

    from importar_atividades_bitrix import ler_cache  # noqa: PLC0415
    ativ, _, _, _ = ler_cache(a.cache_atividades)
    log(f"cache de atividades lido: {len(ativ)} atividades")
    por_lead = atividades_por_lead(ativ, {ld.bitrix_id for ld in leads.values()})
    cont["alvo com atividade"] = sum(1 for ld in leads.values() if por_lead.get(ld.bitrix_id))
    textos, casos = {}, {}
    for ln in linhas:
        ld = leads[ln["id"]]
        t, sinal = IR.texto_lead(bitrix.get(ld.bitrix_id) or {}, ln, por_lead.get(ld.bitrix_id, []))
        textos[ld.id] = t
        if sinal:
            casos[ld.id] = t
    cont["sem sinal (só nome/telefone): não vai para a IA"] = len(linhas) - len(casos)
    cont["vai para a IA"] = len(casos)

    from ia_copilot import cliente_ia  # noqa: PLC0415
    cli = cliente_ia(a.ia_provedor)
    cpt, prefixo = contar_tokens(cli, casos)
    t_in = sum(len(t) + len(IR.INSTRUCAO) for t in casos.values()) / cpt
    est = (t_in * PRECO_LOTE[0] + len(casos) * SAIDA_POR_CASO * PRECO_LOTE[1]) / 1e6
    via = f"{cli.modelo_real} (portão do Copilot)" if getattr(cli, "um_nivel", False) else f"{MODELO} (Batch API)"
    info_ia = (f"IA {via}: {len(casos)} leads, ~{t_in / 1e6:.2f} M tokens de entrada medidos por count_tokens "
               f"({cpt:.2f} caracteres/token; prefixo fixo {prefixo} tokens, em cache); estimativa sem cache US$ {est:.2f}; "
               f"teto US$ {a.teto_usd:.2f}")
    print(info_ia, file=sys.stderr, flush=True)
    if est > a.teto_usd:
        print(f"PARADO: estimativa acima do teto ({info_ia})", file=sys.stderr)
        return 3
    if not a.ia_executar:
        print("sem --ia-executar: só estimativa", file=sys.stderr)
        return 0
    import ia_conversas as IAC  # noqa: PLC0415
    etapa = IAC.EtapaIA(cli, a.pasta_ia or a.saida / "ia", a.teto_usd, instrucao=IR.INSTRUCAO, esquema=IR.ESQUEMA,
                        saida={MODELO: SAIDA_POR_CASO})
    with prefixo_em_cache(IAC):
        resp = {k[1]: v for k, v in etapa.rodar("haiku", {("lead", i): t for i, t in casos.items()}).items()}
    g = etapa.gasto["haiku"]
    cw, cr = tokens_cache(cli, etapa.pasta)
    real = etapa.total_gasto() + (cw * 1.25 + cr * 0.1) * PRECO_LOTE[0] / 1e6
    info_ia += (f". Real: US$ {real:.4f} na pasta ({g['in']} tokens de entrada sem cache, {cw} gravados e {cr} lidos do "
                f"cache de prompt, {g['out']} de saída; {g['do_cache']} respostas do cache local; {g['erros']} sem JSON; "
                f"{g['nao_vieram']} não vieram)")
    cont["IA respondeu"] = len(resp)

    # CNPJ citado em muitos leads = assinatura da Promo/plataforma: não vale
    cnpj_lead = {i: c for i, r in resp.items() if (c := IR.cnpj_citado(r, textos[i], dados["cnpjs_proprios"]))}
    proprios = dados["cnpjs_proprios"] | IR.repetidos(cnpj_lead)
    cont["CNPJ repetido em muitos leads (ignorado)"] = sum(1 for c in cnpj_lead.values() if c in proprios)
    ctx = IR.Ctx(ref, dados["local"], dados["por_cnpj"], dados["por_raiz"], proprios, dados["proprias"])

    vincs, decs, emp_do_lead = {}, {}, {}
    for i, ld in leads.items():
        v = vincs[i] = R.vincular(ld, ref)  # determinístico de novo (o Singu mudou desde a 1ª rodada)
        r = resp.get(i)
        if r:
            cont[f"ia_categoria|{r.get('categoria')}"] += 1
            cont[f"ia_confianca|{r.get('confianca')}"] += 1
            cont["ia_pessoa_fisica"] += bool(r.get("pessoa_fisica"))
        if v.company_id:
            emp_do_lead[i] = {"company_id": v.company_id}
            cont[f"empresa|{v.empresa_fonte}|{v.empresa_conf}"] += 1
        elif r:
            d = decs[i] = IR.decidir(r, ld, bitrix.get(ld.bitrix_id) or {}, textos[i], ctx)
            if d.revisao:
                revisao.append((ld, d.revisao, d.prova))
            elif d.company_id:
                emp_do_lead[i] = {"company_id": d.company_id}
                cont[f"empresa|{d.fonte}|{d.conf}"] += 1
            elif d.cnpj_novo:
                emp_do_lead[i] = {"cnpj_novo": d.cnpj_novo}
        revisao += [(ld, m, "") for m in v.revisao if m.startswith("contato")]

    # CNPJs novos -> Receita; criação SÓ por CNPJ e com o nome da IA batendo com a Receita
    novos = sorted({e["cnpj_novo"] for e in emp_do_lead.values() if e.get("cnpj_novo")})
    rf, info_rf = receita_cnpjs(a, novos)
    import empresas_novas as E  # noqa: PLC0415
    from ligar_leads_receita import pista_nao_cliente  # noqa: PLC0415
    novas: dict[str, dict] = {}
    for i, e in list(emp_do_lead.items()):
        c = e.get("cnpj_novo")
        if not c:
            continue
        ld, r, d = leads[i], resp[i], decs[i]
        x = rf.get(c)
        motivo = None
        if not x:
            motivo = "IA: CNPJ citado não achado na Receita" if not a.sem_receita else "IA: CNPJ novo (Receita não consultada)"
        elif any(k in E.norm_receita(x["receita"]["razao_social"]) for k in E.COOPERATIVAS):
            motivo = "IA: CNPJ de cooperativa de crédito (cadastro vem do Banco Central)"
        elif not IR.nome_confere_receita(r.get("empresa"), x["receita"]):
            motivo = "IA: nome da empresa não bate com a razão social/fantasia da Receita"
        elif p := pista_nao_cliente(x["estab"].get("cnae_fiscal_principal"), E.chave_grupo(x["receita"]["razao_social"])):
            motivo = f"IA: {p}"
        if motivo:
            revisao.append((ld, motivo, c))
            del emp_do_lead[i]
            continue
        cont[f"empresa|{d.fonte}|{d.conf}|nova"] += 1
        novas.setdefault(c, {"tipo": "empresa", "acao": "criar", "fonte": "leads_bitrix_ia", "grupo": E.chave_grupo(r.get("empresa")),
                             "nome_citado": r.get("empresa") or "", "cnpj": c, "company_id": None, "data_base": a.data_base,
                             "cnpj_origem": "cnpj_citado_ia", "cnpj_confianca": d.conf, "papeis": ["cliente"],
                             "papel_fonte": "cliente:lead_bitrix_ia", "papel_confianca": "média", "categoria": None,
                             "tipo_atuacao": None, "prova_papel": "", "receita": x["receita"], "regime": x["regime"],
                             "contatos": [], "leads": []})["leads"].append(i)
    for n in novas.values():
        cont[f"receita|situação das novas: {n['receita']['situacao_rf'] or 'sem situação'}"] += 1

    # contatos: existente (determinístico) ou novo só com telefone válido / e-mail corporativo pessoal
    cands = []
    for i, ld in leads.items():
        r = resp.get(i) or {}
        if vincs[i].contact_id or any(m.startswith("contato") for m in vincs[i].revisao):
            continue
        if r.get("categoria") in IR.SEM_EMPRESA | IR.PAPEL_REVISAR:
            continue
        if not R.nome_para_contato(ld) and (pn := R.nome_para_contato(R.Lead(id="", bitrix_id=0, status="", nome=r.get("pessoa_nome")))):
            if all(f" {t} " in IR.norm_txt(textos[i]) for t in norm_empresa(pn).split()):
                ld.nome, ld.cargo = pn, ld.cargo or (r.get("pessoa_cargo") or None)
                cont["nome da pessoa vindo da IA (escrito no lead)"] += 1
        if IR.pode_criar_contato(ld):
            cands.append(ld)
    contatos, rev_ct, chave_do_lead = L.contatos_a_criar(cands, emp_do_lead, dados["perfis"])
    revisao += rev_ct
    for it in contatos:
        it["so_email"] = not it["fones"]
        cont[f"contato_novo|{'com empresa' if it['company_id'] or it['empresa_cnpj'] else 'sem empresa'}|"
             f"{'só e-mail corporativo' if it['so_email'] else 'telefone'}"] += 1
        it.pop("_status")

    linhas_lead, lead_vinc = [], {}
    for i, ld in leads.items():
        v, e = vincs[i], emp_do_lead.get(i, {})
        d = decs.get(i)
        ch = chave_do_lead.get(i)
        comp = v.company_id or e.get("company_id")
        fonte, conf = (v.empresa_fonte, v.empresa_conf) if v.company_id else ((d.fonte, d.conf) if d and e else (None, None))
        it = {"tipo": "lead", "lead_id": i, "bitrix_lead_id": ld.bitrix_id, "contact_id": v.contact_id, "contato_chave": ch,
              "contato_fonte": v.contato_fonte or ("criado" if ch else None), "contato_conf": v.contato_conf or ("alta" if ch else None),
              "contato_novo": bool(ch), "company_id": comp, "empresa_cnpj": e.get("cnpj_novo"), "empresa_fonte": fonte,
              "empresa_conf": conf, "empresa_novo": bool(e.get("cnpj_novo"))}
        if any(it[k] for k in ("contact_id", "contato_chave", "company_id", "empresa_cnpj")):
            linhas_lead.append(it)
            cont["leads que ganham vínculo"] += 1
            cont[f"ganha|{'empresa' if comp or it['empresa_cnpj'] else '-'}|{'contato' if v.contact_id or ch else '-'}"] += 1
            lead_vinc[ld.bitrix_id] = "novo vínculo (IA/regra), contato/empresa já no Singu" if not (ch or it["empresa_cnpj"]) \
                else "novo vínculo com contato/empresa criados"
        if v.contact_id:
            cont[f"contato|{v.contato_fonte}|{v.contato_conf}"] += 1
    cont["leads sem vínculo depois"] = len(leads) - len(lead_vinc)
    plano = list(novas.values()) + contatos + linhas_lead
    with (a.saida / "plano.jsonl").open("w", encoding="utf-8") as f:
        f.writelines(json.dumps(x, ensure_ascii=False, default=str) + "\n" for x in plano)
    (a.saida / "plano.jsonl").chmod(0o600)

    c_atv = contar_atividades(ativ, dados, lead_vinc)
    saidas(a, leads, resp, decs, vincs, revisao, novas, linhas_lead, ref)
    relatorio(a.saida / "RELATORIO.md", cont, revisao, c_atv, info_ia, info_rf, len(novas), len(contatos))
    print((a.saida / "RELATORIO.md").read_text(encoding="utf-8"))
    return 0


def contar_atividades(ativ: dict, dados: dict, lead_vinc: dict) -> Counter:
    """Atividades do Bitrix ainda fora do Singu que passariam a entrar pelo lead recém-ligado."""
    import atividades_bitrix_mapa as M  # noqa: PLC0415
    c: Counter = Counter()
    for i, atv in ativ.items():
        if i in dados["atv_existentes"] or M.data_interacao(atv) is None:
            continue
        lds = M.leads_da_atividade(atv)
        if not lds:
            continue
        c["atividades de lead ainda fora do Singu"] += 1
        if b := next((b for b in lds if b in lead_vinc), None):
            c[f"entraria pelo lead: {lead_vinc[b]}"] += 1
            c["entraria pelo lead (total)"] += 1
    return c


def _lead_cols(ld: R.Lead, r: dict | None) -> dict:
    r = r or {}
    return {"bitrix_lead_id": ld.bitrix_id, "lead_id": ld.id, "lead_nome": ld.nome or "", "lead_empresa": ld.empresa or "",
            "lead_emails": " ".join(ld.emails), "lead_fones": " ".join(ld.fones), "status_lead": ld.status,
            "ia_empresa": r.get("empresa", ""), "ia_cnpj": r.get("cnpj", ""), "ia_dominio": r.get("dominio", ""),
            "ia_cidade_uf": "/".join(x for x in (r.get("cidade"), r.get("uf")) if x), "ia_pessoa": r.get("pessoa_nome", ""),
            "ia_categoria": r.get("categoria", ""), "ia_confianca": r.get("confianca", ""), "ia_prova": r.get("prova", "")}


def saidas(a, leads, resp, decs, vincs, revisao, novas, linhas_lead, ref) -> None:
    L.escrever(a.saida / "revisao.csv", COLS_REV, [{**_lead_cols(ld, resp.get(ld.id)), "motivo": m, "detalhe": x} for ld, m, x in revisao])
    nome_emp = {i: e.get("nome_crm") or e.get("razao_social") or "" for i, e in ref.empresas.emp.items()}
    amostra = []
    for it in linhas_lead:
        ld, v, d = leads[it["lead_id"]], vincs[it["lead_id"]], decs.get(it["lead_id"])
        base = _lead_cols(ld, resp.get(ld.id))
        if it["contact_id"] or it["contato_chave"]:
            alvo = (ref.contatos.get(it["contact_id"]) or {}).get("nome") if it["contact_id"] else "(contato novo)"
            amostra.append({**base, "tipo": "contato", "proposta": "criar contato" if it["contato_novo"] else "ligar contato", "alvo": alvo,
                            "alvo_id_ou_cnpj": it["contact_id"] or it["contato_chave"], "fonte": it["contato_fonte"],
                            "confianca": it["contato_conf"], "prova": "; ".join(v.prova)})
        if it["company_id"] or it["empresa_cnpj"]:
            nova = novas.get(it["empresa_cnpj"] or "")
            amostra.append({**base, "tipo": "empresa", "proposta": "criar empresa (Receita)" if nova else "ligar empresa",
                            "alvo": nova["receita"]["razao_social"] if nova else nome_emp.get(it["company_id"], ""),
                            "alvo_id_ou_cnpj": it["empresa_cnpj"] or it["company_id"], "fonte": it["empresa_fonte"],
                            "confianca": it["empresa_conf"], "prova": (d.prova if d and not v.company_id else "; ".join(v.prova))})
    L.escrever(a.saida / "vinculos_propostos.csv", COLS_AMOSTRA, amostra)
    # amostra estratificada: empresas (o que a IA decide) primeiro, depois contatos
    rnd = random.Random(L.SEMENTE)
    emp = [x for x in amostra if x["tipo"] == "empresa"]
    ct = [x for x in amostra if x["tipo"] == "contato"]
    n_emp = min(len(emp), max(a.amostra * 2 // 3, a.amostra - len(ct)))
    escolha = rnd.sample(emp, n_emp) + rnd.sample(ct, min(len(ct), a.amostra - n_emp))
    L.escrever(a.saida / "amostra_revisao.csv", COLS_AMOSTRA, [{**x, "conferido": ""} for x in escolha])


def relatorio(arq: Path, cont: Counter, revisao: list, c_atv: Counter, info_ia: str, info_rf: str, n_novas: int, n_ct: int) -> None:
    c = cont.get
    md = ["# Leads do Bitrix sem vínculo — etapa de IA — SIMULAÇÃO (só contagens)", "",
          f"- Leads sem contato e sem empresa no Singu (alvo): {c('alvo', 0)}; com atividade no Bitrix: {c('alvo com atividade', 0)}",
          f"- Foram para a IA: {c('vai para a IA', 0)}; sem sinal (só nome/telefone): {c('sem sinal (só nome/telefone): não vai para a IA', 0)}; "
          f"a IA respondeu: {c('IA respondeu', 0)}",
          f"- Leads que ganham algum vínculo: **{c('leads que ganham vínculo', 0)}**; continuam sem vínculo: {c('leads sem vínculo depois', 0)}",
          f"- Empresas a criar (Receita, só por CNPJ citado; cliente sem dono): **{n_novas}**; contatos a criar: **{n_ct}**",
          f"- {info_ia}", f"- {info_rf}", "", "## O que ganham", "", "| empresa | contato | leads |", "|---|---|---:|"]
    md += [f"| {k.split('|')[1]} | {k.split('|')[2]} | {v} |" for k, v in sorted(cont.items()) if k.startswith("ganha|")]
    md += ["", "## Vínculos propostos por fonte", "", "| vínculo | fonte | confiança | leads |", "|---|---|---|---:|"]
    md += [f"| {k.split('|')[0]} | {k.split('|')[1]} | {' '.join(k.split('|')[2:])} | {v} |"
           for k, v in sorted(cont.items()) if k.startswith(("contato|", "empresa|"))]
    md += ["", "## Classificação da IA", "", "| categoria | leads |", "|---|---:|"]
    md += [f"| {k.split('|')[1]} | {v} |" for k, v in sorted(cont.items(), key=lambda kv: -kv[1]) if k.startswith("ia_categoria|")]
    md += ["", "| confiança da IA | leads |", "|---|---:|"]
    md += [f"| {k.split('|')[1]} | {v} |" for k, v in sorted(cont.items()) if k.startswith("ia_confianca|")]
    md += [f"- Pessoa física (segundo a IA): {c('ia_pessoa_fisica', 0)}",
           f"- CNPJ ignorado por aparecer em muitos leads (Promo/plataforma): {c('CNPJ repetido em muitos leads (ignorado)', 0)}"]
    md += [f"- {k.split('|')[1]}: {v}" for k, v in sorted(cont.items()) if k.startswith("receita|")]
    md += ["", "## Contatos a criar", "", "| empresa | identificação | contatos |", "|---|---|---:|"]
    md += [f"| {k.split('|')[1]} | {k.split('|')[2]} | {v} |" for k, v in sorted(cont.items()) if k.startswith("contato_novo|")]
    md += [f"- Nome da pessoa tirado pela IA (e escrito no lead): {c('nome da pessoa vindo da IA (escrito no lead)', 0)}",
           "- Contato só com e-mail corporativo leva `\"so_email\": true` no plano.jsonl (para filtrar antes de aplicar, se quiser)."]
    md += ["", "## Atividades do Bitrix ainda fora do Singu", "", "| situação | atividades |", "|---|---:|"]
    md += [f"| {k} | {v} |" for k, v in sorted(c_atv.items())]
    mot = Counter(m for _, m, _ in revisao)
    md += ["", "## Revisão (revisao.csv)", "", "| motivo | leads |", "|---|---:|"] + [f"| {m} | {n} |" for m, n in mot.most_common()]
    md += ["", "Aplicar (depois de conferir): `ligar_leads_bitrix.py --aplicar --plano <esta pasta>/plano.jsonl --saida <esta pasta>`. "
           "Só preenche vínculo vazio; não muda etapa, status nem dono do lead. Depois, `importar_atividades_bitrix.py --aplicar`."]
    arq.write_text("\n".join(md) + "\n", encoding="utf-8")
    arq.chmod(0o600)


def main() -> int:
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("--saida", type=Path, default=TMP / "ligar-leads-ia")
    ap.add_argument("--leads-bitrix", type=Path, default=TMP / "bitrix-leads-spas/cache/leads.jsonl")
    ap.add_argument("--cache-atividades", type=Path, default=TMP / "bitrix-atividades/cache")
    ap.add_argument("--ia-executar", action="store_true", help="envia os lotes à IA (sem isto: só mede tokens e estima)")
    ap.add_argument("--teto-usd", type=float, default=5.0)
    ap.add_argument("--ia-provedor", choices=["anthropic", "copilot"], default="anthropic",
                    help="copilot: portão local do Copilot, só DeepSeek-V4.1-Flash (ia_copilot.py); conta tokens por caracteres")
    ap.add_argument("--pasta-ia", type=Path, help="cache das respostas e gasto (padrão: --saida/ia)")
    ap.add_argument("--sem-receita", action="store_true", help="não consulta a Receita (BigQuery)")
    ap.add_argument("--projeto-bq", default="cnpj-matching")
    ap.add_argument("--bq-teto-gb", type=float, default=15.0)
    ap.add_argument("--data-base", default="2026-01-11", help="partição da Receita")
    ap.add_argument("--amostra", type=int, default=60)
    ap.add_argument("--limite", type=int, help="só N leads sorteados (teste)")
    a = ap.parse_args()
    if not os.environ.get("SINGU_DB_URL"):
        print("defina SINGU_DB_URL", file=sys.stderr)
        return 2
    return simular(a)


if __name__ == "__main__":
    sys.exit(main())
