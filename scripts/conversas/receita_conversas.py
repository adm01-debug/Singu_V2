"""Consulta em lote à Receita (BigQuery `basedosdados.br_me_cnpj`) para a etapa de criar empresas (empresas_novas.py).

Partição: a carga real mais recente nas duas tabelas (INFORMATION_SCHEMA.PARTITIONS, ~10 MB; a base pública cria
partições vazias de 1 linha antes de carregar — mesma regra do scripts/receita/preencher_receita_bigquery.py, sem
ler a coluna `data` inteira). Quatro consultas, cada tabela lida o mínimo de vezes, todas com UNNEST dos parâmetros:
  1 empresas  : raízes cuja razão social tem TODAS as palavras do nome citado (junção pela palavra-chave);
  2 estabelec.: candidatos por nome fantasia (mesma regra), por CNPJ citado, por telefone do contato e as filiais das
                raízes da consulta 1 — só colunas leves;
  3 empresas  : razão social/natureza/capital/porte das raízes vindas só da consulta 2;
  4 estabelec.: endereço, CNAEs e datas só dos CNPJs escolhidos; + simples: opção pelo Simples/MEI.
Trava: a base tem política de acesso por linha e o BigQuery não devolve os bytes faturados; cada consulta vai antes com
teto de 1 byte (recusada sem custo, a recusa diz quantos bytes exige), soma no total e só roda se couber no teto (50 GB).
"""
from __future__ import annotations

import hashlib
import json
import re
from collections import defaultdict
from pathlib import Path

from empresas_novas import Grupo, contem, token_chave, tokens_sig

DS = "basedosdados.br_me_cnpj"
MAX_RAIZES = 40  # nome que casa com mais raízes que isso é "candidatos demais" (ambíguo), sem trazer as linhas


def norm_sql(col: str) -> str:
    """Mesma normalização de conversas_empresas.norm_empresa, em SQL do BigQuery."""
    x = f"lower(normalize(coalesce({col}, ''), NFD))"
    x = f"regexp_replace({x}, r'\\p{{M}}', '')"
    x = f"regexp_replace({x}, r'[^a-z0-9 ]', ' ')"
    x = f"regexp_replace({x}, r'\\b(?:ltda|me|eireli|s\\s?a|sa|epp|mei|cia|s/a)\\b', ' ')"
    return f"trim(regexp_replace({x}, r'\\s+', ' '))"


def fone_sql(ddd: str, tel: str) -> str:
    return (f"if(length(regexp_replace(coalesce({tel}, ''), r'\\D', '')) >= 8, "
            f"concat(right(regexp_replace(coalesce({ddd}, ''), r'\\D', ''), 2), right(regexp_replace({tel}, r'\\D', ''), 8)), null)")


_TODAS = "not exists (select 1 from unnest(g.toks) t where t not in unnest(split({c}, ' ')))"

SQL_EMPRESAS_NOME = f"""
with g as (select * from unnest(@grupos)),
emp as (select cnpj_basico, razao_social, natureza_juridica, capital_social, porte, {norm_sql('razao_social')} nr
        from `{DS}.empresas` where data = @data_base),
m as (select distinct g.chave, e.cnpj_basico, e.razao_social, e.natureza_juridica, e.capital_social, e.porte
      from emp e cross join unnest(split(e.nr, ' ')) w join g on w = g.tok
      where {_TODAS.format(c='e.nr')}),
c as (select m.*, count(*) over (partition by chave) n_raizes, row_number() over (partition by chave) rn from m)
select * except (rn) from c where n_raizes <= @max or rn = 1
"""

SQL_ESTAB_CAND = f"""
with g as (select * from unnest(@grupos)),
b as (select distinct x from unnest(@basicos) x), k as (select distinct x from unnest(@cnpjs) x),
f as (select distinct x from unnest(@fones) x),
est as (select cnpj, cnpj_basico, identificador_matriz_filial, nome_fantasia, situacao_cadastral, cnae_fiscal_principal,
               sigla_uf, {norm_sql('nome_fantasia')} nf, {fone_sql('ddd_1', 'telefone_1')} f1, {fone_sql('ddd_2', 'telefone_2')} f2
        from `{DS}.estabelecimentos` where data = @data_base),
-- uma linha por palavra do fantasia, casada por hash com a palavra-chave do grupo (sem subconsulta correlacionada)
x as (select e.*, if(g.chave is not null and {_TODAS.format(c='e.nf')}, g.chave, null) ch
      from est e left join unnest(if(e.nf = '', [''], split(e.nf, ' '))) p left join g on p = g.tok)
select x.cnpj, any_value(x.cnpj_basico) cnpj_basico, any_value(x.identificador_matriz_filial) identificador_matriz_filial,
       any_value(x.nome_fantasia) nome_fantasia, any_value(x.situacao_cadastral) situacao_cadastral,
       any_value(x.cnae_fiscal_principal) cnae_fiscal_principal, any_value(x.sigla_uf) sigla_uf, any_value(x.f1) f1,
       any_value(x.f2) f2, array_agg(distinct x.ch ignore nulls) chaves_fantasia
from x left join b on x.cnpj_basico = b.x left join k on x.cnpj = k.x left join f f1j on x.f1 = f1j.x left join f f2j on x.f2 = f2j.x
where x.ch is not null or b.x is not null or k.x is not null or f1j.x is not null or f2j.x is not null
group by x.cnpj
"""

SQL_EMPRESAS_RAIZ = f"""
select cnpj_basico, razao_social, natureza_juridica, capital_social, porte from `{DS}.empresas`
where data = @data_base and cnpj_basico in unnest(@basicos)
"""

SQL_ESTAB_DETALHE = f"""
select cnpj, data_situacao_cadastral, data_inicio_atividade, cnae_fiscal_secundaria, id_municipio, tipo_logradouro,
       logradouro, numero, complemento, bairro, cep, email, {fone_sql('ddd_1', 'telefone_1')} f1, {fone_sql('ddd_2', 'telefone_2')} f2
from `{DS}.estabelecimentos` where data = @data_base and cnpj in unnest(@cnpjs)
"""

SQL_UFS_RAIZ = f"""
select cnpj_basico, array_agg(distinct sigla_uf ignore nulls) ufs from `{DS}.estabelecimentos`
where data = @data_base and cnpj_basico in unnest(@basicos) group by cnpj_basico
"""

SQL_SIMPLES = f"""
select cnpj_basico, opcao_simples, data_exclusao_simples, opcao_mei, data_exclusao_mei from `{DS}.simples`
where cnpj_basico in unnest(@basicos)
"""

SQL_PARTICOES = f"""
select partition_id from `{DS}.INFORMATION_SCHEMA.PARTITIONS`
where table_name in ('estabelecimentos', 'empresas') and total_rows > 1000000
group by partition_id having count(distinct table_name) = 2 order by partition_id desc limit 24
"""
SQL_LEGIVEL = f"""
select (select count(*) from `{DS}.estabelecimentos` where data = @data_base) e,
       (select count(*) from `{DS}.empresas` where data = @data_base) m
"""


class Receita:
    def __init__(self, bq, teto_gb: float = 50.0, cache: Path | None = None):
        from google.cloud import bigquery  # noqa: PLC0415 — só quando consulta de verdade

        self.bq, self.bigquery, self.teto, self.gb, self.cache = bq, bigquery, teto_gb, 0.0, cache
        self.consultas: list[tuple[str, float, int]] = []

    def _rodar(self, nome: str, sql: str, params: list) -> list[dict]:
        """Resultado guardado em --saida/receita (dado público da Receita): rodar de novo a simulação não repaga."""
        arq = None
        if self.cache:
            chave = hashlib.sha256(json.dumps([sql, [p.to_api_repr() for p in params]], sort_keys=True, default=str).encode()).hexdigest()[:24]
            arq = self.cache / f"{chave}.json"
            if arq.exists():
                linhas = json.loads(arq.read_text(encoding="utf-8"))
                self.consultas.append((nome + " (cache)", 0.0, len(linhas)))
                return linhas
        # A base tem política de acesso por linha: o BigQuery não devolve os bytes faturados (vem nulo) e o dry run diz 0.
        # Por isso cada consulta vai antes com teto de 1 byte: é recusada sem custo e a recusa diz quantos bytes exige.
        precisa = 0.0
        try:
            job = self.bq.query(sql, job_config=self.bigquery.QueryJobConfig(query_parameters=params, maximum_bytes_billed=1))
            linhas = [dict(r) for r in job.result()]
        except Exception as e:  # noqa: BLE001 — só a recusa por teto interessa; outro erro sobe abaixo
            m = re.search(r"(\d+) or higher required", str(e))
            if not m:
                raise
            precisa = int(m.group(1)) / 1e9
            if self.gb + precisa > self.teto:
                raise RuntimeError(f"'{nome}' exige {precisa:.2f} GB; já usados {self.gb:.2f} de {self.teto} GB") from None
            cfg = self.bigquery.QueryJobConfig(query_parameters=params, maximum_bytes_billed=int(precisa * 1e9 * 1.02) + 1)
            job = self.bq.query(sql, job_config=cfg)
            linhas = [dict(r) for r in job.result()]
        job.reload()
        gb = max((job.total_bytes_billed or 0) / 1e9, precisa)
        self.gb += gb
        self.consultas.append((nome, round(gb, 2), len(linhas)))
        print(f"  BigQuery {nome}: {len(linhas)} linhas, {gb:.2f} GB (total {self.gb:.2f} GB)", flush=True)
        if arq:
            self.cache.mkdir(mode=0o700, parents=True, exist_ok=True)
            g = self.cache / "gasto.json"
            total = (json.loads(g.read_text())["gb"] if g.exists() else 0.0) + gb
            g.write_text(json.dumps({"gb": round(total, 3)}))
            arq.write_text(json.dumps(linhas, default=str, ensure_ascii=False), encoding="utf-8")
            linhas = json.loads(arq.read_text(encoding="utf-8"))  # mesmo formato com e sem cache
        return linhas

    def gb_acumulado(self) -> float:
        """GB faturados por todas as rodadas que usaram esta pasta de cache."""
        g = self.cache / "gasto.json" if self.cache else None
        return json.loads(g.read_text())["gb"] if g and g.exists() else self.gb

    def data_base(self) -> str:
        """Partição mais recente com carga real LEGÍVEL: as mais novas da base pública têm política de acesso por linha
        (os metadados mostram ~70 milhões de linhas, a consulta devolve 0), então conta as linhas de cada candidata."""
        for r in self._rodar("partições", SQL_PARTICOES, []):
            d = f"{r['partition_id'][:4]}-{r['partition_id'][4:6]}-{r['partition_id'][6:]}"
            n = self._rodar(f"linhas legíveis em {d}", SQL_LEGIVEL, [self.bigquery.ScalarQueryParameter("data_base", "DATE", d)])[0]
            if n["e"] > 1_000_000 and n["m"] > 1_000_000:
                return d
        raise RuntimeError("nenhuma partição legível da Receita nos últimos 24 meses")

    def _p(self, nome, tipo, valor):
        return self.bigquery.ArrayQueryParameter(nome, tipo, valor)

    def _grupos_param(self, grupos: dict[str, Grupo]):
        B = self.bigquery
        structs = []
        for ch in sorted(grupos):
            if tok := token_chave(ch):
                structs.append(B.StructQueryParameter(None, B.ScalarQueryParameter("chave", "STRING", ch),
                                                      B.ScalarQueryParameter("tok", "STRING", tok),
                                                      B.ArrayQueryParameter("toks", "STRING", tokens_sig(ch))))
        return B.ArrayQueryParameter("grupos", "STRUCT", structs)

    def candidatos(self, grupos: dict[str, Grupo], data_base: str) -> tuple[dict[str, list[dict]], set[str]]:
        """-> (chave do grupo -> estabelecimentos candidatos com razão social e marcas _casa/_via/_f1/_f2, chaves 'muitos')."""
        B = self.bigquery
        d = B.ScalarQueryParameter("data_base", "DATE", data_base)
        gp = self._grupos_param(grupos)
        raz = self._rodar("empresas por razão social", SQL_EMPRESAS_NOME, [d, gp, B.ScalarQueryParameter("max", "INT64", MAX_RAIZES)])
        muitos = {r["chave"] for r in raz if r["n_raizes"] > MAX_RAIZES}
        raz = [r for r in raz if r["chave"] not in muitos]
        empresa = {r["cnpj_basico"]: r for r in raz}
        por_raiz_nome = defaultdict(set)
        for r in raz:
            por_raiz_nome[r["cnpj_basico"]].add(r["chave"])
        cnpjs = sorted({c for g in grupos.values() for c in g.cnpjs})
        fones = sorted({f for g in grupos.values() for f in g.fones})
        est = self._rodar("estabelecimentos candidatos", SQL_ESTAB_CAND,
                          [d, gp, self._p("basicos", "STRING", sorted(empresa)), self._p("cnpjs", "STRING", cnpjs),
                           self._p("fones", "STRING", fones)])
        grupo_cnpj = defaultdict(set)
        grupo_fone = defaultdict(set)
        for ch, g in grupos.items():
            for c in g.cnpjs:
                grupo_cnpj[c].add(ch)
            for f in g.fones:
                grupo_fone[f].add(ch)
        cand: dict[str, list[dict]] = defaultdict(list)
        por_fantasia: dict[str, set] = defaultdict(set)
        for e in est:
            for ch in e["chaves_fantasia"]:
                por_fantasia[ch].add(e["cnpj_basico"])
        # nome comum no fantasia ("o mercadinho") casa com centenas de milhares de raízes: é ambíguo e sai antes
        muitos |= {ch for ch, rs in por_fantasia.items() if len(rs) > MAX_RAIZES}
        est = [e for e in est if set(e["chaves_fantasia"]) - muitos or e["cnpj_basico"] in empresa or e["cnpj"] in grupo_cnpj
               or e["f1"] in grupo_fone or e["f2"] in grupo_fone]
        faltam = sorted({e["cnpj_basico"] for e in est} - set(empresa))
        for r in self._rodar("empresas das raízes", SQL_EMPRESAS_RAIZ, [d, self._p("basicos", "STRING", faltam)]) if faltam else []:
            empresa[r["cnpj_basico"]] = r
        for e in est:
            emp = empresa.get(e["cnpj_basico"]) or {}
            base = {k: v for k, v in e.items() if k not in ("chaves_fantasia", "f1", "f2")}
            base.update({k: emp.get(k) for k in ("razao_social", "natureza_juridica", "capital_social", "porte")}, _f1=e["f1"], _f2=e["f2"])
            chs = set(e["chaves_fantasia"]) | por_raiz_nome.get(e["cnpj_basico"], set()) | grupo_cnpj.get(e["cnpj"], set()) | \
                grupo_fone.get(e["f1"], set()) | grupo_fone.get(e["f2"], set())
            for ch in chs:
                if ch in muitos and ch not in grupo_cnpj.get(e["cnpj"], set()) | grupo_fone.get(e["f1"], set()) | grupo_fone.get(e["f2"], set()):
                    continue
                x = dict(base)
                x["_casa"] = contem(ch, x["razao_social"], x["nome_fantasia"])
                x["_via"] = "fantasia" if ch in e["chaves_fantasia"] else "razao" if ch in por_raiz_nome.get(e["cnpj_basico"], ()) else None
                cand[ch].append(x)
        return dict(cand), muitos

    def ufs_das_raizes(self, basicos: list[str], data_base: str) -> dict[str, set[str]]:
        """UFs onde cada raiz tem estabelecimento (para ligar só contatos de UF onde a empresa existe)."""
        if not basicos:
            return {}
        d = self.bigquery.ScalarQueryParameter("data_base", "DATE", data_base)
        return {r["cnpj_basico"]: set(r["ufs"]) for r in self._rodar("UFs das raízes", SQL_UFS_RAIZ, [d, self._p("basicos", "STRING", basicos)])}

    def detalhes(self, cnpjs: list[str], data_base: str) -> tuple[dict[str, dict], dict[str, dict]]:
        """Endereço/CNAEs/datas dos CNPJs escolhidos e a opção pelo Simples das raízes."""
        if not cnpjs:
            return {}, {}
        B = self.bigquery
        d = B.ScalarQueryParameter("data_base", "DATE", data_base)
        det = {r["cnpj"]: r for r in self._rodar("detalhes dos escolhidos", SQL_ESTAB_DETALHE, [d, self._p("cnpjs", "STRING", cnpjs)])}
        sim = {r["cnpj_basico"]: r for r in self._rodar("simples", SQL_SIMPLES, [self._p("basicos", "STRING", sorted({c[:8] for c in cnpjs}))])}
        return det, sim


def regime(simples: dict | None) -> str | None:
    """'Simples Nacional' para optante sem exclusão (MEI também é Simples); senão vazio (não dá para afirmar o regime)."""
    if not simples:
        return None
    opt = str(simples.get("opcao_simples") or "").strip().upper()
    return "Simples Nacional" if opt in ("1", "S") and not simples.get("data_exclusao_simples") else None
