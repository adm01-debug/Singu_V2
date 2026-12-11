"""Gravação (só com --aplicar) do plano da etapa de criar empresas: plano.jsonl -> Singu.

Uma linha do plano por empresa:
- acao 'criar': INSERT em companies só se NENHUMA empresa (viva ou excluída) tem o mesmo CNPJ; dados da Receita
  (razão, fantasia, situação e data, natureza, porte, capital, fundação, regime pelo Simples), papel nas flags
  is_customer/is_supplier/is_carrier (as triggers trg_company_insert_sync_* criam a linha em suppliers/carriers;
  aqui só se preenche categoria e tipo de atuação do fornecedor, se vazios), CNAEs em company_cnaes e endereço em
  company_addresses. Cliente entra SEM dono: nenhuma linha em customers (fora do rodízio, o gestor distribui).
  Situação baixada/inapta/nula/suspensa fica em situacao_rf + situacao_rf_data (regra "Empresa encerrada na Receita").
  Rastro: companies.extra_data_rf.importacao_conversas. Rodar de novo não duplica: achou a empresa criada por esta
  etapa (mesmo CNPJ e rastro) -> só liga os contatos que faltam.
- acao 'ligar_existente': a empresa já está no Singu (mesmo CNPJ ou mesma raiz, única, viva): liga o papel se ainda
  estiver falso (com confiança alta/média) e liga os contatos.
Contatos: company_id só se vazio, conferido de novo no UPDATE (SQL_APLICAR_MEDIA do gravar_conversas: rastro em
extra_data.descoberta_conversas, o anterior guardado em .anterior); a trigger detect_contact_intel_changes grava
'company_change' em people_intelligence_events, como no --aplicar-media.
"""
from __future__ import annotations

import datetime as dt
import json

from gravar_conversas import SQL_APLICAR_MEDIA

FLAG = {"cliente": "is_customer", "fornecedor": "is_supplier", "transportadora": "is_carrier"}
MINUSCULAS = {"de", "da", "do", "das", "dos", "e", "em", "ltda", "me", "sa", "s/a", "eireli", "epp"}

SQL_CRIAR = """
insert into public.companies (nome_crm, razao_social, nome_fantasia, cnpj, cnpj_base, is_matriz, is_customer, is_supplier,
  is_carrier, data_fundacao, capital_social, natureza_juridica, natureza_juridica_desc, porte_rf, situacao_rf,
  situacao_rf_data, regime_tributario, extra_data_rf)
select %(nome_crm)s, %(razao_social)s, %(nome_fantasia)s, %(cnpj_fmt)s, %(cnpj_base)s, %(is_matriz)s, %(is_customer)s,
  %(is_supplier)s, %(is_carrier)s, %(data_fundacao)s, %(capital_social)s, %(natureza_juridica)s::varchar,
  (select trim(natureza_juridica_desc) from public.companies where natureza_juridica = %(natureza_juridica)s::varchar
     and nullif(trim(natureza_juridica_desc), '') is not null group by 1 order by count(*) desc limit 1),
  %(porte_rf)s, %(situacao_rf)s, %(situacao_rf_data)s, %(regime_tributario)s,
  jsonb_build_object('importacao_conversas', %(rastro)s::jsonb)
where not exists (select 1 from public.companies where regexp_replace(cnpj, '\\D', '', 'g') = %(cnpj)s)
returning id::text"""

SQL_JA_CRIADA = """select id::text from public.companies where regexp_replace(cnpj, '\\D', '', 'g') = %s and deleted_at is null
  and jsonb_typeof(extra_data_rf) = 'object' and extra_data_rf ? 'importacao_conversas'"""

SQL_CNAE = """insert into public.company_cnaes (company_id, cnae_codigo, is_principal, origem)
select %(id)s::uuid, x.c, x.c = %(principal)s, %(origem)s from unnest(%(cnaes)s::text[]) x(c)
where exists (select 1 from public.cnaes k where k.codigo = x.c)  -- FK company_cnaes -> cnaes: código fora da tabela não entra
on conflict (company_id, cnae_codigo) do nothing"""

SQL_ENDERECO = """insert into public.company_addresses (company_id, tipo, is_primary, cep, tipo_logradouro, logradouro, numero,
  complemento, bairro, cidade, estado, cidade_ibge, origem)
select %(id)s::uuid, 'comercial', true, %(cep)s, %(tipo_logradouro)s, %(logradouro)s, %(numero)s, %(complemento)s, %(bairro)s,
  (select nome from public.cidades where ibge_code = %(ibge)s), %(uf)s, (select ibge_code from public.cidades where ibge_code = %(ibge)s),
  %(origem)s
where not exists (select 1 from public.company_addresses where company_id = %(id)s::uuid)"""

SQL_FORNECEDOR = """update public.suppliers set categoria = coalesce(nullif(categoria, ''), %s),
  tipo_fornecedor = coalesce(nullif(tipo_fornecedor, ''), %s) where company_id = %s::uuid"""

SQL_RASTRO_EXISTENTE = ("extra_data_rf = case when extra_data_rf is null then jsonb_build_object('importacao_conversas', %(rastro)s::jsonb) "
                        "when jsonb_typeof(extra_data_rf) = 'object' then extra_data_rf || jsonb_build_object('importacao_conversas', %(rastro)s::jsonb) "
                        "else extra_data_rf end")


def nome_crm(fantasia: str | None, razao: str | None) -> str:
    """'GRAFICA SILVA LTDA' -> 'Grafica Silva Ltda'; prefere o nome fantasia."""
    base = (fantasia or "").strip() or (razao or "").strip()
    pal = base.lower().split()
    return " ".join(p if (i and p in MINUSCULAS) else p[:1].upper() + p[1:] for i, p in enumerate(pal))


def fmt_cnpj(d: str) -> str:
    return f"{d[:2]}.{d[2:5]}.{d[5:8]}/{d[8:12]}-{d[12:]}"


def _rastro(it: dict, agora: str) -> str:
    return json.dumps({"fonte": it.get("fonte") or "conversas_whaticket", "em": agora, "data_base_receita": it["data_base"],
                       "cnpj_origem": it["cnpj_origem"], "cnpj_confianca": it["cnpj_confianca"], "nome_citado": it["nome_citado"],
                       "papeis": it["papeis"], "papel_fonte": it["papel_fonte"], "papel_confianca": it["papel_confianca"],
                       "contatos": len(it["contatos"])}, ensure_ascii=False)


def criar(conn, it: dict, agora: str) -> tuple[str | None, str]:
    """-> (company_id, 'criada' | 'ja_criada' | 'existe_outra')."""
    r = it["receita"]
    p = {"nome_crm": nome_crm(r.get("nome_fantasia"), r.get("razao_social")), "razao_social": r.get("razao_social"),
         "nome_fantasia": r.get("nome_fantasia") or None, "cnpj": it["cnpj"], "cnpj_fmt": fmt_cnpj(it["cnpj"]),
         "cnpj_base": it["cnpj"][:8], "is_matriz": r.get("identificador_matriz_filial") == "1",
         **{f: (p in it["papeis"]) for p, f in FLAG.items()}, "data_fundacao": r.get("data_inicio_atividade"),
         "capital_social": r.get("capital_social") if (r.get("capital_social") or 0) > 0 else None,
         "natureza_juridica": r.get("natureza_juridica") or None, "porte_rf": r.get("porte_rf"), "situacao_rf": r.get("situacao_rf"),
         "situacao_rf_data": r.get("data_situacao_cadastral"), "regime_tributario": it.get("regime"), "rastro": _rastro(it, agora)}
    row = conn.execute(SQL_CRIAR, p).fetchone()
    if not row:
        ja = conn.execute(SQL_JA_CRIADA, (it["cnpj"],)).fetchone()
        return (ja[0], "ja_criada") if ja else (None, "existe_outra")
    cid = row[0]
    cnaes = [c for c in [r.get("cnae_principal"), *(r.get("cnaes_secundarios") or [])] if c]
    if cnaes:
        conn.execute(SQL_CNAE, {"id": cid, "cnaes": list(dict.fromkeys(cnaes)), "principal": r.get("cnae_principal"),
                                "origem": f"receita_bigquery_{it['data_base']}"})
    end = r.get("endereco") or {}
    if end.get("logradouro"):
        conn.execute(SQL_ENDERECO, {"id": cid, **end, "ibge": int(end["ibge"]) if str(end.get("ibge") or "").isdigit() else None,
                                    "origem": f"receita_bigquery_{it['data_base']}"})
    if "fornecedor" in it["papeis"] and (it.get("categoria") or it.get("tipo_atuacao")):
        conn.execute(SQL_FORNECEDOR, (it.get("categoria"), it.get("tipo_atuacao"), cid))
    return cid, "criada"


def ligar_papel_existente(conn, it: dict, agora: str) -> int:
    flags = [FLAG[p] for p in it["papeis"] if p in FLAG] if it.get("papel_confianca") in ("alta", "média") else []
    sets = [f"{f} = true" for f in flags] + [SQL_RASTRO_EXISTENTE]
    cur = conn.execute(f"update public.companies set {', '.join(sets)} where id = %(id)s::uuid and deleted_at is null "
                       f"and ({' or '.join(f'not coalesce({f}, false)' for f in flags) or 'false'} "
                       "or extra_data_rf is null or (jsonb_typeof(extra_data_rf) = 'object' and not extra_data_rf ? 'importacao_conversas'))",
                       {"id": it["company_id"], "rastro": _rastro(it, agora)})
    if cur.rowcount and "fornecedor" in it["papeis"] and "is_supplier" in flags:
        conn.execute(SQL_FORNECEDOR, (it.get("categoria"), it.get("tipo_atuacao"), it["company_id"]))
    return cur.rowcount


def ligar_contatos(conn, company_id: str, it: dict, agora: str) -> tuple[int, int]:
    """-> (ligados, sem_mudanca). Só contato vivo com company_id vazio."""
    feitos = nada = 0
    for c in it["contatos"]:
        rastro = {"em": agora, "fonte": "conversas_criar_empresa", "chave": f"tel:{c['chave']}",
                  "campos": {"empresa": {"valor": company_id, "cnpj": it["cnpj"], "nivel": it["cnpj_confianca"],
                                         "fontes": it["cnpj_origem"], "prova": c.get("prova", "")}}}
        ok = conn.execute(SQL_APLICAR_MEDIA, {"cid": c["contact_id"], "first": None, "last": None, "cargo": None,
                                              "company_id": company_id, "rastro": json.dumps(rastro, ensure_ascii=False)}).fetchone()
        feitos, nada = (feitos + 1, nada) if ok else (feitos, nada + 1)
    return feitos, nada


def aplicar_plano(conn, plano: list[dict], lote: int = 100, log=print) -> dict:
    """Grava em lotes; cada `with conn.transaction()` é uma transação própria quando a conexão está em autocommit
    (o chamador abre com autocommit=True): um lote que falha não desfaz os anteriores e rodar de novo retoma."""
    agora = dt.datetime.now(dt.timezone.utc).isoformat(timespec="seconds")
    cont = {"empresas_criadas": 0, "ja_criadas_antes": 0, "existe_outra_com_cnpj": 0, "existentes_atualizadas": 0,
            "contatos_ligados": 0, "contatos_sem_mudanca": 0}
    for ini in range(0, len(plano), lote):
        with conn.transaction():
            for it in plano[ini:ini + lote]:
                if it["acao"] == "criar":
                    cid, st = criar(conn, it, agora)
                    cont[{"criada": "empresas_criadas", "ja_criada": "ja_criadas_antes", "existe_outra": "existe_outra_com_cnpj"}[st]] += 1
                else:
                    cid = it["company_id"]
                    cont["existentes_atualizadas"] += ligar_papel_existente(conn, it, agora)
                if cid:
                    f, n = ligar_contatos(conn, cid, it, agora)
                    cont["contatos_ligados"] += f
                    cont["contatos_sem_mudanca"] += n
        log(f"criar-empresas: lote {ini // lote + 1} gravado ({min(ini + lote, len(plano))}/{len(plano)})")
    return cont
