#!/usr/bin/env python3
"""Carrega na fila de revisão do Singu (public.fila_revisao, migration 20261231121500) os casos duvidosos das
importações, a partir das pastas que os scripts de simulação já escrevem:
  --fonte ligar-leads           pasta do scripts/bitrix/ligar_leads_bitrix.py   -> tipo lead_bitrix_vinculo
  --fonte ia-leads              pasta do scripts/bitrix/ia_leads_bitrix.py      -> tipo lead_bitrix_ia
  --fonte criar-empresas        pasta do scripts/conversas/criar_empresas_conversas.py -> tipo empresa_conversa_whaticket
  --fonte candidatos-whaticket  candidatos.csv do extrator (--ia-alvo whaticket-sem-empresa) -> tipo contato_whaticket_empresa
  --fonte jsonl                 arquivo já no formato da fila: {tipo, chave_origem, origem, payload} por linha
                                (para outros fluxos, ex.: tipo pa_nome_padrao)
O que vira caso: tudo o que o script mandou para revisão (revisao.csv) e, das propostas que o plano gravaria, as que
ficam fora do filtro de segurança das importações de 09–10/12: empresa ligada só pelo domínio do e-mail, empresa
criada só pelo nome (sem CNPJ citado nem telefone), contato só com e-mail (sem telefone), e o casamento ambíguo ou
com conflito do WhaTicket. A chave de cada caso é estável (ex.: lead:<id do Bitrix>:empresa:<alvo>), então rodar de
novo não duplica (INSERT ... ON CONFLICT (tipo, chave_origem) DO NOTHING).
Simulação (padrão): não conecta em banco nenhum; escreve em --saida (chmod 700) casos.jsonl e fila_revisao.sql (têm
nome/e-mail/telefone: ficam só na máquina, 600) e RESUMO.md (só contagens por tipo e motivo).
--aplicar: grava em lotes no banco de FILA_REVISAO_DB_URL (não usa SINGU_DB_URL de propósito). Recusa se a tabela não
existe e recusa o banco de produção do Singu sem --confirmo-producao (que só vale com o ok do dono).
Aprovar um caso lead_bitrix_vinculo liga o lead ao contato ou à empresa (migration 20270101180000), com volta por caso.
Nos outros tipos daqui, aprovar só registra a decisão.
"""
from __future__ import annotations

import argparse
import csv
import json
import os
import re
import sys
from collections import Counter
from pathlib import Path

REF_PRODUCAO = "pgxfvjmuubtbowutlide"
RE_TIPO = re.compile(r"^[a-z][a-z0-9_]{2,62}$")
RE_UUID = re.compile(r"^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$", re.I)
MAX_VALOR = 500
COLUNAS = ("tipo", "chave_origem", "origem", "payload")


def slug(texto: str, tam: int = 60) -> str:
    s = re.sub(r"[^a-z0-9]+", "_", texto.lower().encode("ascii", "ignore").decode()).strip("_")
    return (s or "sem_motivo")[:tam]


def curto(v: object) -> object:
    if isinstance(v, str):
        v = v.strip()
        return v if len(v) <= MAX_VALOR else v[: MAX_VALOR - 3] + "..."
    return v


def campos(**kv: object) -> dict:
    """Só os rótulos com valor (a tela mostra rótulo: valor)."""
    return {k.replace("_", " "): curto(v) for k, v in kv.items() if v not in (None, "", [], {})}


def caso(tipo: str, chave: str, origem: str, titulo: str, motivo_texto: str, proposta: dict, prova: dict,
         referencias: dict | None = None) -> dict:
    refs = {k: v for k, v in (referencias or {}).items() if v}
    return {"tipo": tipo, "chave_origem": chave[:300], "origem": origem, "payload": {
        "titulo": curto(titulo), "motivo_revisao": slug(motivo_texto), "motivo_texto": curto(motivo_texto),
        "proposta": proposta, "prova": prova, "referencias": refs}}


def ler_csv(arq: Path) -> list[dict]:
    if not arq.exists():
        return []
    with arq.open(encoding="utf-8", newline="") as f:
        return list(csv.DictReader(f))


def _uuid(v: str | None) -> str | None:
    return v if v and RE_UUID.match(v.strip()) else None


# --- leads do Bitrix (ligar_leads_bitrix.py e ia_leads_bitrix.py: mesmas colunas, a IA acrescenta ia_*) ---------------
def motivo_vinculo(v: dict) -> str | None:
    """Proposta do plano que fica fora do filtro de segurança (vai à revisão em vez de ser gravada direto)."""
    tipo, fonte, proposta = v.get("tipo", ""), (v.get("fonte") or "").lower(), (v.get("proposta") or "").lower()
    if tipo == "empresa" and fonte in ("dominio", "ia_dominio"):
        return "Empresa ligada só pelo domínio do e-mail"
    if tipo == "empresa" and fonte.startswith(("receita_nome", "ia_cnpj_receita_nome")) and proposta.startswith("criar"):
        return "Empresa criada só pelo nome (sem CNPJ citado nem telefone)"
    if tipo == "contato" and not (v.get("lead_fones") or "").strip() and (fonte == "email" or proposta.startswith("criar")):
        return "Contato só com e-mail (sem telefone)"
    return None


def _cols_lead(r: dict) -> dict:
    return dict(Lead=r.get("lead_nome"), Empresa_no_lead=r.get("lead_empresa"), Etapa_do_lead=r.get("status_lead"),
                Emails=r.get("lead_emails"), Telefones=r.get("lead_fones"))


def _cols_ia(r: dict) -> dict:
    return dict(IA_empresa=r.get("ia_empresa"), IA_CNPJ=r.get("ia_cnpj"), IA_dominio=r.get("ia_dominio"),
                IA_cidade_UF=r.get("ia_cidade_uf"), IA_categoria=r.get("ia_categoria"), IA_confianca=r.get("ia_confianca"))


def casos_leads(pasta: Path, tipo: str, origem: str) -> list[dict]:
    saida = []
    for r in ler_csv(pasta / "revisao.csv"):
        bid, motivo = r.get("bitrix_lead_id") or r.get("lead_id") or "?", r.get("motivo") or "revisão"
        saida.append(caso(
            tipo, f"lead:{bid}:revisao:{slug(motivo)}", origem, f"Lead {bid}: {r.get('lead_empresa') or r.get('lead_nome') or 'sem nome'}",
            motivo, campos(**_cols_ia(r), Detalhe=r.get("detalhe")),
            campos(**_cols_lead(r), Prova_da_IA=r.get("ia_prova")), {"lead_id": _uuid(r.get("lead_id"))}))
    for v in ler_csv(pasta / "vinculos_propostos.csv"):
        motivo = motivo_vinculo(v)
        if not motivo:
            continue
        bid, alvo_id = v.get("bitrix_lead_id") or "?", v.get("alvo_id_ou_cnpj") or ""
        refs = {"company_id" if v.get("tipo") == "empresa" else "contact_id": _uuid(alvo_id)}
        saida.append(caso(
            tipo, f"lead:{bid}:{v.get('tipo')}:{alvo_id or slug(v.get('alvo') or '')}", origem,
            f"Lead {bid} → {v.get('alvo') or alvo_id or 'proposta'}", motivo,
            campos(Acao=v.get("proposta"), Alvo=v.get("alvo"), Id_ou_CNPJ=alvo_id, Confianca=v.get("confianca"), **_cols_ia(v)),
            campos(Fonte=v.get("fonte"), Prova=v.get("prova"), Prova_da_IA=v.get("ia_prova"), **_cols_lead(v)), refs))
    return saida


# --- conversas do WhaTicket --------------------------------------------------------------------------------------------
def casos_criar_empresas(pasta: Path, origem: str) -> list[dict]:
    tipo, saida = "empresa_conversa_whaticket", []
    for r in ler_csv(pasta / "revisao.csv"):
        grupo, motivo = r.get("grupo") or slug(r.get("nome_citado") or ""), r.get("motivo") or "revisão"
        saida.append(caso(
            tipo, f"grupo:{grupo}:revisao:{slug(motivo)}", origem, f"Empresa citada: {r.get('nome_citado') or grupo}", motivo,
            campos(Empresa_citada=r.get("nome_citado"), CNPJ_candidato=r.get("cnpj_candidato"),
                   Razao_candidata=r.get("razao_candidata"), Raizes_de_CNPJ=r.get("n_raizes")),
            campos(Contatos=r.get("contatos"), Ids_dos_contatos=r.get("contact_ids")),
            {"contact_id": _uuid((r.get("contact_ids") or "").split()[0] if r.get("contact_ids") else None)}))
    for r in ler_csv(pasta / "empresas_a_criar.csv"):
        if (r.get("acao") or "criar") != "criar" or (r.get("cnpj_origem") or "") != "nome":
            continue
        grupo = r.get("grupo") or slug(r.get("nome_citado") or "")
        saida.append(caso(
            tipo, f"grupo:{grupo}:criar:{r.get('cnpj') or ''}", origem,
            f"Criar {r.get('razao_social') or r.get('nome_citado') or grupo}",
            "Empresa criada só pelo nome (sem CNPJ citado nem telefone)",
            campos(Acao="criar empresa", CNPJ=r.get("cnpj"), Razao_social=r.get("razao_social"), Nome_fantasia=r.get("nome_fantasia"),
                   UF=r.get("uf"), Situacao_na_Receita=r.get("situacao_rf"), CNAE=r.get("cnae_principal"), Papeis=r.get("papeis")),
            campos(Empresa_citada=r.get("nome_citado"), Origem_do_CNPJ=r.get("cnpj_origem"), Confianca_do_CNPJ=r.get("cnpj_confianca"),
                   Papel_fonte=r.get("papel_fonte"), Prova_do_papel=r.get("prova_papel"), Contatos=r.get("contatos"))))
    return saida


def casos_candidatos(arq: Path, origem: str) -> list[dict]:
    """Contato do WhaTicket sem empresa: casamento ambíguo ou com conflito (o resto o extrator decide ou vai ao
    criar-empresas). O extrator só olha contato SEM empresa no Singu, então vínculo já gravado não volta."""
    tipo, saida = "contato_whaticket_empresa", []
    for r in ler_csv(arq):
        if r.get("campo") != "empresa":
            continue
        if r.get("situacao") == "ambigua":
            motivo = "Empresa citada casa com mais de uma empresa do Singu"
        elif r.get("situacao") == "preenche_vazio" and r.get("conflito") == "sim":
            motivo = "Conversas apontam empresas diferentes"
        elif r.get("situacao") == "preenche_vazio" and r.get("contato_unico") == "nao":
            motivo = "Mesmo telefone em mais de um contato do Singu"
        else:
            continue
        cid = r.get("contact_id") or "?"
        saida.append(caso(
            tipo, f"contato:{cid}:empresa", origem, f"Contato do WhaTicket → {r.get('empresa_singu') or r.get('valor_proposto') or 'empresa'}",
            motivo, campos(Empresa_proposta=r.get("valor_proposto"), Empresa_no_Singu=r.get("empresa_singu"), Confianca=r.get("confianca")),
            campos(Prova=r.get("prova"), Fontes=r.get("fontes"), Ocorrencias=r.get("n"), Telefone_chave=r.get("chave")),
            {"contact_id": _uuid(cid), "company_id": _uuid(r.get("company_id"))}))
    return saida


def casos_jsonl(arq: Path) -> list[dict]:
    saida = []
    with arq.open(encoding="utf-8") as f:
        for n, ln in enumerate(f, 1):
            if not ln.strip():
                continue
            x = json.loads(ln)
            if not isinstance(x, dict) or not isinstance(x.get("payload", {}), dict):
                raise ValueError(f"{arq}:{n}: linha não é objeto com payload objeto")
            saida.append({"tipo": x.get("tipo"), "chave_origem": str(x.get("chave_origem") or ""), "origem": x.get("origem") or arq.stem,
                          "payload": x.get("payload") or {}})
    return saida


def validar(casos: list[dict]) -> list[dict]:
    """Confere o formato que a tabela exige e tira repetição dentro do lote (fica a primeira)."""
    vistos, ok = set(), []
    for c in casos:
        if not RE_TIPO.match(c.get("tipo") or ""):
            raise ValueError(f"tipo inválido (snake_case, 3 a 63): {c.get('tipo')!r}")
        if not (1 <= len(c["chave_origem"].strip()) <= 300) or not (1 <= len((c.get("origem") or "").strip()) <= 120):
            raise ValueError(f"chave_origem/origem fora do tamanho: {c['chave_origem']!r}")
        k = (c["tipo"], c["chave_origem"])
        if k not in vistos:
            vistos.add(k)
            ok.append(c)
    return ok


def montar(fonte: str, caminho: Path, origem: str | None) -> list[dict]:
    if fonte == "ligar-leads":
        return casos_leads(caminho, "lead_bitrix_vinculo", origem or "ligar_leads_bitrix")
    if fonte == "ia-leads":
        return casos_leads(caminho, "lead_bitrix_ia", origem or "ia_leads_bitrix")
    if fonte == "criar-empresas":
        return casos_criar_empresas(caminho, origem or "criar_empresas_conversas")
    if fonte == "candidatos-whaticket":
        arq = caminho / "candidatos.csv" if caminho.is_dir() else caminho
        return casos_candidatos(arq, origem or "extrator_whaticket")
    return casos_jsonl(caminho)


def _lit(v: str) -> str:
    return "'" + v.replace("'", "''") + "'"


def sql_insert(casos: list[dict], lote: int = 500) -> str:
    partes = ["-- Gerado por scripts/revisao/carregar_fila_revisao.py; idempotente.", "BEGIN;"]
    for i in range(0, len(casos), lote):
        vals = ",\n".join(f"({_lit(c['tipo'])}, {_lit(c['chave_origem'])}, {_lit(c['origem'])}, "
                          f"{_lit(json.dumps(c['payload'], ensure_ascii=False))}::jsonb)" for c in casos[i:i + lote])
        partes.append(f"INSERT INTO public.fila_revisao (tipo, chave_origem, origem, payload) VALUES\n{vals}\n"
                      "ON CONFLICT (tipo, chave_origem) DO NOTHING;")
    partes.append("COMMIT;")
    return "\n".join(partes) + "\n"


def aplicar(casos: list[dict], dsn: str, lote: int) -> tuple[int, int]:
    import psycopg  # noqa: PLC0415
    from psycopg.types.json import Jsonb  # noqa: PLC0415

    novos = 0
    with psycopg.connect(dsn, autocommit=True, connect_timeout=30) as conn:
        if conn.execute("select to_regclass('public.fila_revisao')").fetchone()[0] is None:
            raise SystemExit("public.fila_revisao não existe neste banco: a migration 20261231121500 ainda não foi aplicada")
        for i in range(0, len(casos), lote):
            with conn.transaction(), conn.cursor() as cur:
                for c in casos[i:i + lote]:
                    cur.execute("INSERT INTO public.fila_revisao (tipo, chave_origem, origem, payload) VALUES (%s, %s, %s, %s) "
                                "ON CONFLICT (tipo, chave_origem) DO NOTHING", (c["tipo"], c["chave_origem"], c["origem"], Jsonb(c["payload"])))
                    novos += cur.rowcount
    return novos, len(casos) - novos


def resumo(casos: list[dict], fonte: str) -> str:
    cont = Counter((c["tipo"], c["payload"].get("motivo_texto") or c["payload"].get("motivo_revisao") or "-") for c in casos)
    md = [f"# Fila de revisão — carga de {fonte}", "", f"Casos: {len(casos)} (só contagens; nada de dado pessoal aqui).", "",
          "| tipo | motivo | casos |", "|---|---|---:|"]
    md += [f"| {t} | {m} | {n} |" for (t, m), n in sorted(cont.items(), key=lambda x: (x[0][0], -x[1]))]
    return "\n".join(md) + "\n"


def main(argv: list[str] | None = None) -> int:
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("--fonte", required=True, choices=("ligar-leads", "ia-leads", "criar-empresas", "candidatos-whaticket", "jsonl"))
    ap.add_argument("--entrada", required=True, type=Path, help="pasta da simulação (ou o arquivo, em jsonl/candidatos)")
    ap.add_argument("--saida", required=True, type=Path, help="pasta do RESUMO.md, casos.jsonl e fila_revisao.sql")
    ap.add_argument("--origem", help="texto da coluna origem (padrão: nome do script que gerou a lista)")
    ap.add_argument("--aplicar", action="store_true", help="grava no banco de FILA_REVISAO_DB_URL")
    ap.add_argument("--confirmo-producao", action="store_true", help="permite o banco de produção do Singu (só com o ok do dono)")
    ap.add_argument("--lote", type=int, default=500)
    a = ap.parse_args(argv)

    if not a.entrada.exists():
        print(f"entrada não encontrada: {a.entrada}", file=sys.stderr)
        return 2
    casos = validar(montar(a.fonte, a.entrada, a.origem))
    a.saida.mkdir(parents=True, exist_ok=True)
    a.saida.chmod(0o700)
    for nome, texto in (("casos.jsonl", "".join(json.dumps(c, ensure_ascii=False) + "\n" for c in casos)),
                        ("fila_revisao.sql", sql_insert(casos, a.lote)), ("RESUMO.md", resumo(casos, a.fonte))):
        (a.saida / nome).write_text(texto, encoding="utf-8")
        (a.saida / nome).chmod(0o600)
    print(resumo(casos, a.fonte))
    if not a.aplicar:
        print(f"simulação: nada gravado. SQL idempotente em {a.saida / 'fila_revisao.sql'}")
        return 0
    dsn = os.environ.get("FILA_REVISAO_DB_URL")
    if not dsn:
        print("defina FILA_REVISAO_DB_URL", file=sys.stderr)
        return 2
    if REF_PRODUCAO in dsn and not a.confirmo_producao:
        print("recusado: FILA_REVISAO_DB_URL aponta para a produção do Singu; só com --confirmo-producao e o ok do dono", file=sys.stderr)
        return 3
    novos, ja = aplicar(casos, dsn, a.lote)
    print(f"gravados: {novos} casos novos; {ja} já estavam na fila (não duplicam)")
    return 0


if __name__ == "__main__":
    sys.exit(main())
