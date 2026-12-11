"""Testes da etapa de criar empresas citadas nas conversas (empresas_novas.py, gravar_empresas_novas.py).

Regras puras rodam sempre. A gravação roda num Postgres descartável (com as triggers de companies que ela aciona,
copiadas da produção em 09/12/2026):
  PGHOST=localhost PGPORT=55441 PGUSER=postgres PGPASSWORD=x python3 -m unittest scripts/conversas/test_criar_empresas.py
Sem PGHOST ou sem psycopg a parte de banco é pulada.
"""
import os
import sys
import unittest
import uuid
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
import empresas_novas as E  # noqa: E402

try:
    import psycopg
except ImportError:  # pragma: no cover
    psycopg = None


def linha(cid, nome, tel="1199998888", conf="média", prova="p"):
    return {"contact_id": cid, "chave": tel, "valor_proposto": nome, "confianca": conf, "prova": prova}


def est(cnpj, razao, fantasia="", uf="SP", ident="1", sit="02", cnae="4930202", f1=None, casa=None, via=None):
    return {"cnpj": cnpj, "cnpj_basico": cnpj[:8], "razao_social": razao, "nome_fantasia": fantasia, "sigla_uf": uf,
            "identificador_matriz_filial": ident, "situacao_cadastral": sit, "cnae_fiscal_principal": cnae, "_f1": f1, "_f2": None,
            "_casa": casa, "_via": via}


class Agrupamento(unittest.TestCase):
    def test_normaliza_e_agrupa(self):
        g, fora = E.agrupar([linha("a", "Transportes Carvalima LTDA"), linha("b", "transportes carvalima"),
                             linha("c", "Brasil Marcas"), linha("d", "Cliente"), linha("e", "Sicoob Credicitrus"),
                             linha("f", "Gráfica São José - Goiânia/GO")])
        self.assertEqual(set(g), {"transportes carvalima", "grafica sao jose"})
        self.assertEqual(len(g["transportes carvalima"].contatos), 2)
        self.assertEqual(fora["a própria Promo"], 1)
        self.assertEqual(fora["nome genérico"], 1)
        self.assertEqual(fora["cooperativa de crédito (cadastro vem do Banco Central)"], 1)

    def test_token_chave_evita_palavra_de_ramo(self):
        self.assertEqual(E.token_chave("transportes carvalima"), "carvalima")
        self.assertEqual(E.tokens_sig("grupo piracanjuba"), ["piracanjuba"])
        self.assertEqual(E.uf_do_tel("6599990000"), "MT")

    def test_cnpj_invalido_nao_entra(self):
        g, _ = E.agrupar([linha("a", "Acme Fitas")], {"a": ["11222333000181", "11222333000199"]})
        self.assertEqual(g["acme fitas"].cnpjs, ["11222333000181"])


class Casamento(unittest.TestCase):
    def grupo(self, nome="Carvalima", tel="6599990000", cnpjs=()):
        return E.agrupar([linha("a", nome, tel)], {"a": list(cnpjs)})[0][E.chave_grupo(nome)]

    def test_contem(self):
        self.assertEqual(E.contem("carvalima", "TRANSPORTES CARVALIMA LTDA", ""), "contido")
        self.assertEqual(E.contem("carvalima", "CARVALIMA LTDA", ""), "exato")
        self.assertIsNone(E.contem("carvalima", "CARVA LIMA", ""))

    def test_cnpj_citado_compativel_ganha(self):
        g = self.grupo(cnpjs=["11222333000181"])
        d = E.decidir_cnpj(g, [est("11222333000181", "TRANSPORTES CARVALIMA LTDA"), est("99888777000100", "CARVALIMA SA", casa="exato")])
        self.assertEqual((d.status, d.origem, d.confianca, d.cnpj), ("aceito", "cnpj_citado", "alta", "11222333000181"))

    def test_cnpj_citado_incompativel_nao_vale(self):
        g = self.grupo(cnpjs=["11222333000181"])
        d = E.decidir_cnpj(g, [est("11222333000181", "PROMO BRINDES LTDA")])
        self.assertEqual((d.status, d.origem), ("revisao", "cnpj_citado"))

    def test_telefone_com_nome_compativel(self):
        d = E.decidir_cnpj(self.grupo(), [est("11222333000181", "CARVALIMA LOGISTICA LTDA", f1="6599990000")])
        self.assertEqual((d.status, d.origem, d.confianca), ("aceito", "telefone", "alta"))
        d = E.decidir_cnpj(self.grupo(), [est("11222333000181", "JOAO DA SILVA 12345678900", f1="6599990000")])
        self.assertEqual(d.status, "sem_cnpj")

    def test_nome_unico_e_ambiguo(self):
        uma = [est("11222333000181", "CARVALIMA LTDA", casa="exato", via="razao"),
               est("11222333000262", "CARVALIMA LTDA", ident="2", uf="MT", casa="exato", via="razao")]
        d = E.decidir_cnpj(self.grupo(), uma)
        self.assertEqual((d.status, d.origem, d.cnpj), ("aceito", "nome_exato", "11222333000181"))  # matriz
        duas = uma + [est("55666777000100", "CARVALIMA LTDA", uf="RS", casa="exato")]
        d = E.decidir_cnpj(self.grupo(), duas)  # desempate pela UF do DDD (65 = MT)
        self.assertEqual((d.status, d.cnpj[:8]), ("aceito", "11222333"))
        tres = duas + [est("44555666000100", "CARVALIMA LTDA", uf="MT", casa="exato")]
        self.assertEqual(E.decidir_cnpj(self.grupo(), tres).status, "revisao")
        self.assertEqual(E.decidir_cnpj(self.grupo(), uma, muitos=True).status, "revisao")

    def test_desempate_por_ativa_e_contido_so_na_uf_vai_para_revisao(self):
        c = [est("11222333000181", "CARVALIMA TRANSPORTES", uf="SP", casa="contido"),
             est("55666777000100", "CARVALIMA EXPRESS", uf="SP", sit="08", casa="contido")]
        d = E.decidir_cnpj(self.grupo(tel="1199990000"), c)
        self.assertEqual((d.status, d.confianca), ("revisao", "baixa"))  # contido + desempate -> baixa
        d = E.decidir_cnpj(self.grupo(tel="1199990000"), c[:1])
        self.assertEqual((d.status, d.confianca), ("aceito", "média"))


class Papel(unittest.TestCase):
    def test_cnae_e_nome(self):
        self.assertEqual(E.papel_por_cnae("4930-2/02")[0], "transportadora")
        self.assertEqual(E.papel_por_cnae("5250805")[0], "transportadora")
        self.assertEqual(E.papel_por_cnae("4922101"), ("transportadora", 0.5))
        self.assertIsNone(E.papel_por_cnae("1813001")[0])
        self.assertEqual(E.papel_por_nome("expresso sao miguel"), {"transportadora"})
        self.assertEqual(E.papel_por_nome("jn fitas importadora"), {"fornecedor"})

    def test_combinar(self):
        p = E.combinar_papel({"papeis": ["transportadora"], "confianca": "media", "prova": "x"}, "4930202", "rodocap")
        self.assertEqual((p["papeis"], p["confianca"]), (["transportadora"], "alta"))
        p = E.combinar_papel(None, "4930202", "rodocap")
        self.assertEqual((p["papeis"], p["confianca"]), (["transportadora"], "média"))
        p = E.combinar_papel({"papeis": ["fornecedor", "cliente"], "confianca": "alta", "categoria_fornecedor": "gravação",
                              "tipo_atuacao": ""}, "1813001", "gravacoes silva")
        self.assertEqual(p["papeis"], ["cliente", "fornecedor"])
        self.assertEqual((p["categoria"], p["tipo_atuacao"]), ("gravação", "fabricante"))
        self.assertEqual(E.combinar_papel(None, "4711302", "acme")["motivo_revisao"], "papel incerto")
        self.assertEqual(E.combinar_papel({"papeis": ["concorrente"], "confianca": "alta"}, None, "x")["motivo_revisao"],
                         "IA diz que é concorrente")
        self.assertEqual(E.combinar_papel({"papeis": ["cliente"], "confianca": "baixa"}, None, "acme")["motivo_revisao"], "papel incerto")
        p = E.combinar_papel({"papeis": ["fornecedor"], "confianca": "baixa"}, None, "acme embalagens")
        self.assertEqual((p["papeis"], p["confianca"]), (["fornecedor"], "média"))  # IA baixa + nome não chega a alta


FIXTURE = r"""
create table companies (id uuid primary key default gen_random_uuid(), nome_crm text not null, razao_social text,
  nome_fantasia text, cnpj text, cnpj_base varchar, is_matriz boolean default true, is_customer boolean default false,
  is_supplier boolean default false, is_carrier boolean default false, data_fundacao date, capital_social numeric,
  natureza_juridica varchar, natureza_juridica_desc varchar, porte_rf varchar, situacao_rf varchar, situacao_rf_data date,
  regime_tributario text, extra_data_rf jsonb, deleted_at timestamptz);
create table suppliers (id uuid primary key default gen_random_uuid(), company_id uuid not null unique references companies(id),
  categoria text, tipo_fornecedor text);
create table carriers (id uuid primary key default gen_random_uuid(), company_id uuid not null unique references companies(id));
create table customers (id uuid primary key default gen_random_uuid(), company_id uuid not null unique);
create table cnaes (codigo varchar(7) primary key);
insert into cnaes values ('4930202'), ('5211701');
create table company_cnaes (company_id uuid not null, cnae_codigo varchar not null references cnaes(codigo), is_principal boolean default false,
  origem varchar, unique (company_id, cnae_codigo));
create table cidades (ibge_code integer primary key, nome text);
create table company_addresses (id uuid primary key default gen_random_uuid(), company_id uuid not null, tipo text, is_primary boolean,
  cep varchar, tipo_logradouro varchar, logradouro varchar, numero varchar, complemento text, bairro text, cidade text,
  estado varchar, cidade_ibge integer, origem varchar);
create table contacts (id uuid primary key default gen_random_uuid(), user_id uuid, company_id uuid references companies(id),
  first_name text, last_name text, cargo text, role_title text, extra_data jsonb, deleted_at timestamptz);
create table people_intelligence_events (contact_id uuid, event_type text, new_value text);
-- produção (09/12/2026): trg_fn_sync_company_supplier / _carrier (AFTER INSERT/UPDATE de is_supplier/is_carrier)
create function trg_fn_sync_company_supplier() returns trigger language plpgsql as $f$ begin
  if new.is_supplier = true and (tg_op = 'INSERT' or old.is_supplier is distinct from true) then
    insert into suppliers (company_id) values (new.id) on conflict (company_id) do nothing; end if; return new; end $f$;
create function trg_fn_sync_company_carrier() returns trigger language plpgsql as $f$ begin
  if new.is_carrier = true and (tg_op = 'INSERT' or old.is_carrier is distinct from true) then
    insert into carriers (company_id) values (new.id) on conflict (company_id) do nothing; end if; return new; end $f$;
create trigger s1 after insert or update of is_supplier on companies for each row execute function trg_fn_sync_company_supplier();
create trigger c1 after insert or update of is_carrier on companies for each row execute function trg_fn_sync_company_carrier();
create function detect_contact_intel_changes() returns trigger language plpgsql as $f$ begin
  if new.company_id is distinct from old.company_id then
    insert into people_intelligence_events values (new.id, 'company_change', new.company_id::text); end if; return new; end $f$;
create trigger trg_detect_contact_intel after update on contacts for each row execute function detect_contact_intel_changes();
insert into cidades values (5103403, 'Cuiabá');
insert into companies (nome_crm, natureza_juridica, natureza_juridica_desc) values ('x', '2062', 'Sociedade Empresária Limitada');
"""


def item(cnpj, acao="criar", papeis=("transportadora",), contatos=(), sit="Ativa", company_id=None):
    return {"acao": acao, "grupo": "g", "nome_citado": "Carvalima", "cnpj": cnpj, "company_id": company_id, "data_base": "2026-07-12",
            "cnpj_origem": "nome_exato", "cnpj_confianca": "média", "papeis": list(papeis), "papel_fonte": "x",
            "papel_confianca": "alta", "categoria": "Gravação" if "fornecedor" in papeis else None, "tipo_atuacao": "fabricante",
            "regime": "Simples Nacional",
            "receita": {"razao_social": "TRANSPORTES CARVALIMA LTDA", "nome_fantasia": "CARVALIMA", "identificador_matriz_filial": "1",
                        "situacao_rf": sit, "data_situacao_cadastral": "2025-03-12", "data_inicio_atividade": "2001-01-01",
                        "natureza_juridica": "2062", "porte_rf": "Demais", "capital_social": 1000.0,
                        "cnae_principal": "4930202", "cnaes_secundarios": ["5211701", "9999999"],
                        "endereco": {"cep": "78000-000", "tipo_logradouro": "RUA", "logradouro": "A", "numero": "1", "complemento": None,
                                     "bairro": "Centro", "uf": "MT", "ibge": "5103403"}},
            "contatos": [{"contact_id": c, "chave": "6599990000", "prova": "p"} for c in contatos]}


@unittest.skipUnless(psycopg and os.environ.get("PGHOST"), "sem Postgres de teste (PGHOST) ou psycopg")
class Gravacao(unittest.TestCase):
    def setUp(self):
        self.banco = f"t_criar_{uuid.uuid4().hex[:8]}"
        with psycopg.connect(dbname="postgres", autocommit=True) as c:
            c.execute(f"create database {self.banco}")
        self.conn = psycopg.connect(dbname=self.banco, autocommit=True)
        self.conn.execute(FIXTURE)

    def tearDown(self):
        self.conn.close()
        with psycopg.connect(dbname="postgres", autocommit=True) as c:
            c.execute(f"drop database {self.banco}")

    def q(self, sql, *p):
        return self.conn.execute(sql, p).fetchall()

    def contato(self, company_id=None):
        return self.q("insert into contacts (company_id) values (%s) returning id::text", company_id)[0][0]

    def test_cria_liga_e_e_idempotente(self):
        from gravar_empresas_novas import aplicar_plano
        c1, c2 = self.contato(), self.contato()
        outra = self.q("insert into companies (nome_crm) values ('Outra') returning id::text")[0][0]
        c3 = self.contato(outra)  # já tem empresa: não é trocada
        plano = [item("11222333000181", contatos=[c1, c3]),
                 item("44555666000100", papeis=("fornecedor", "cliente"), contatos=[c2], sit="Baixada")]
        r = aplicar_plano(self.conn, plano, lote=1, log=lambda m: None)
        self.assertEqual((r["empresas_criadas"], r["contatos_ligados"], r["contatos_sem_mudanca"]), (2, 2, 1))
        emp = dict(self.q("select cnpj, row(nome_crm, is_carrier, is_supplier, is_customer, situacao_rf, natureza_juridica_desc, "
                          "regime_tributario, extra_data_rf->'importacao_conversas'->>'cnpj_origem')::text from companies where cnpj is not null"))
        self.assertIn("Carvalima", emp["11.222.333/0001-81"])
        self.assertIn("Sociedade Empresária Limitada", emp["11.222.333/0001-81"])
        self.assertIn("Baixada", emp["44.555.666/0001-00"])
        self.assertEqual(self.q("select count(*) from carriers")[0][0], 1)
        self.assertEqual(self.q("select categoria, tipo_fornecedor from suppliers"), [("Gravação", "fabricante")])
        self.assertEqual(self.q("select count(*) from customers")[0][0], 0)  # cliente sem dono
        self.assertEqual(self.q("select count(*), count(*) filter (where is_principal) from company_cnaes"), [(4, 2)])
        self.assertEqual(self.q("select cidade, estado from company_addresses"), [("Cuiabá", "MT"), ("Cuiabá", "MT")])
        self.assertEqual(self.q("select company_id::text from contacts where id = %s", c3)[0][0], outra)
        self.assertEqual(self.q("select count(*) from people_intelligence_events")[0][0], 2)
        rastro = self.q("select extra_data->'descoberta_conversas'->'campos'->'empresa'->>'cnpj' from contacts where id = %s", c1)[0][0]
        self.assertEqual(rastro, "11222333000181")
        # rodar de novo: nada duplica; contato novo do mesmo plano é ligado à empresa já criada
        c4 = self.contato()
        plano[0]["contatos"].append({"contact_id": c4, "chave": "6599990000", "prova": "p"})
        r = aplicar_plano(self.conn, plano, lote=10, log=lambda m: None)
        self.assertEqual((r["empresas_criadas"], r["ja_criadas_antes"], r["contatos_ligados"]), (0, 2, 1))
        self.assertEqual(self.q("select count(*) from companies where cnpj is not null")[0][0], 2)

    def test_nao_recria_excluida_nem_cnpj_de_outra(self):
        from gravar_empresas_novas import aplicar_plano
        self.q("insert into companies (nome_crm, cnpj, deleted_at) values ('Velha', '11.222.333/0001-81', now()) returning id")
        c1 = self.contato()
        r = aplicar_plano(self.conn, [item("11222333000181", contatos=[c1])], log=lambda m: None)
        self.assertEqual((r["empresas_criadas"], r["existe_outra_com_cnpj"], r["contatos_ligados"]), (0, 1, 0))

    def test_ligar_existente_liga_papel_e_contato(self):
        from gravar_empresas_novas import aplicar_plano
        cid = self.q("insert into companies (nome_crm, cnpj, is_customer, extra_data_rf) values ('Acme', '11.222.333/0001-81', true, "
                     "'\"texto\"') returning id::text")[0][0]
        c1 = self.contato()
        r = aplicar_plano(self.conn, [item("11222333000181", acao="ligar_existente", company_id=cid, contatos=[c1])], log=lambda m: None)
        self.assertEqual((r["existentes_atualizadas"], r["contatos_ligados"]), (1, 1))
        self.assertEqual(self.q("select is_carrier, is_customer, extra_data_rf::text from companies where id = %s", cid)[0],
                         (True, True, '"texto"'))  # rastro escalar preservado
        self.assertEqual(self.q("select count(*) from carriers")[0][0], 1)

    def test_lote_com_erro_nao_desfaz_lote_anterior(self):
        from gravar_empresas_novas import aplicar_plano
        ruim = item("99888777000100")
        ruim["receita"]["data_inicio_atividade"] = "não é data"
        with self.assertRaises(psycopg.Error):
            aplicar_plano(self.conn, [item("11222333000181"), ruim], lote=1, log=lambda m: None)
        self.assertEqual(self.q("select count(*) from companies where cnpj is not null")[0][0], 1)


if __name__ == "__main__":
    unittest.main()
