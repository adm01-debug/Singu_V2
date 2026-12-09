"""Testes do ligar-leads (regras puras + gravação num Postgres DESCARTÁVEL).

Gravação: as funções de trigger de leads (registrar_lead_history), contact_phones e contact_emails são cópias da produção
(09/12/2026); lead_history NÃO existe em public (em produção está em _dormant), como lá.
Rodar: PGHOST=localhost PGPORT=55447 PGUSER=postgres PGPASSWORD=x python3 -m unittest scripts/bitrix/test_ligar_leads.py
Sem PGHOST ou sem psycopg a parte de banco é pulada.
"""
import json
import os
import sys
import unittest
import uuid
from collections import defaultdict
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
import atividades_bitrix_mapa as mapa  # noqa: E402
import ligar_leads_regras as R  # noqa: E402
from ligar_leads_bitrix import contatos_a_criar  # noqa: E402
from ligar_leads_receita import grupos_dos_leads, pista_nao_cliente  # noqa: E402

try:
    import psycopg
except ImportError:  # pragma: no cover
    psycopg = None

EMP = [{"id": "e1", "nome_crm": "Acme Brindes", "razao_social": "ACME COMERCIO LTDA", "cnpj": "11.222.333/0001-81",
        "cnpj_base": "11222333", "website": "www.acme.com.br", "bitrix_company_id": 70},
       {"id": "e2", "nome_crm": "Beta Gráfica", "razao_social": "BETA GRAFICA LTDA", "cnpj": None, "cnpj_base": None},
       {"id": "e3", "nome_crm": "Gama", "razao_social": "GAMA LTDA", "cnpj": None, "cnpj_base": None},
       {"id": "e4", "nome_crm": "Gama", "razao_social": "GAMA SERVICOS LTDA", "cnpj": None, "cnpj_base": None}]


def ref():
    s = {"empresas": [dict(e) for e in EMP], "emails_empresa": [("e2", "compras@betagrafica.com.br")], "cidades": [],
         "contatos": {"c1": {"nome": "Ana Souza", "company_id": "e1"}, "c2": {"nome": "Bruno Lima", "company_id": None},
                      "c3": {"nome": "Carla Dias", "company_id": None}, "c4": {"nome": "Caio Dias", "company_id": None}},
         "contato_por_bitrix": {"900": "c2"}, "contato_por_email": defaultdict(set, {"ana@acme.com.br": {"c1"}}),
         "contato_por_tel": defaultdict(set, {"6299998888": {"c2"}, "1133334444": {"c3", "c4"}})}
    return R.Referencia.de_singu(s, [("e3", "6232221111")])


def lead(**kw):
    base = {"id": "L", "bitrix_lead_id": 1, "status": "novo", "company_id": None, "contact_id": None, "contato_nome": None,
            "empresa_nome": None, "contato_cargo": None, "contato_email": None, "contato_telefone": None}
    bx = kw.pop("bx", {})
    return R.montar_lead({**base, **kw}, bx)


class Regras(unittest.TestCase):
    def test_montar_lead_junta_multicampo_e_cnpj_do_texto(self):
        ld = lead(contato_telefone="(62) 9999-8888", bx={"PHONE": [{"VALUE": "+55 62 3222-1111"}], "EMAIL": [{"VALUE": "X@Y.COM"}],
                                                         "COMMENTS": "cnpj 11.222.333/0001-81 e 11.111.111/1111-11", "CONTACT_ID": "900"})
        self.assertEqual(ld.fones, ["62999998888", "6232221111"])  # celular sem o 9 ganha o 9
        self.assertEqual((ld.emails, ld.cnpjs, ld.bitrix_contact_id), (["x@y.com"], ["11222333000181"], 900))

    def test_nome_do_whatsapp_e_placeholders(self):
        ld = lead(contato_nome="Stefany - Beta Gráfica - [whatcrm]", empresa_nome="Sem título")
        self.assertEqual((ld.nome, ld.empresa), ("Stefany", "Beta Gráfica"))
        self.assertEqual(R.vincular(ld, ref()).company_id, "e2")
        self.assertEqual(lead(contato_email="donotreply@em.linkedin.com", bx={"EMAIL": [{"VALUE": "no-reply@x.com.br"},
                                                                                       {"VALUE": "ana@x.com.br"}]}).emails, ["ana@x.com.br"])
        ld = lead(contato_nome="'Vendas@Acme.com.br'")
        self.assertEqual((ld.nome, ld.emails), (None, ["vendas@acme.com.br"]))

    def test_contato_por_telefone_tolera_9o_digito_e_herda_empresa(self):
        v = R.vincular(lead(contato_nome="Bruno", contato_telefone="62 9999-8888"), ref())
        self.assertEqual((v.contact_id, v.contato_fonte, v.contato_conf), ("c2", "telefone", "alta"))
        self.assertIsNone(v.company_id)

    def test_email_do_contato_e_empresa_do_contato(self):
        v = R.vincular(lead(contato_email="ana@acme.com.br"), ref())
        self.assertEqual((v.contact_id, v.company_id), ("c1", "e1"))
        self.assertIn("empresa_do_contato", v.empresa_fonte)
        self.assertEqual(v.empresa_conf, "alta")  # contato + domínio concordam

    def test_nome_diferente_vai_para_revisao(self):
        v = R.vincular(lead(contato_nome="Marcos", contato_telefone="62999998888"), ref())
        self.assertIsNone(v.contact_id)
        self.assertIn("contato: primeiro nome diferente do lead", v.revisao)

    def test_telefone_em_dois_contatos_desempata_pelo_nome(self):
        v = R.vincular(lead(contato_nome="Carla", contato_telefone="1133334444"), ref())
        self.assertEqual((v.contact_id, v.contato_conf), ("c3", "média"))
        v = R.vincular(lead(contato_nome="Pedro", contato_telefone="1133334444"), ref())
        self.assertEqual(v.revisao, ["contato: telefone em vários registros"])

    def test_empresa_por_cnpj_email_telefone_nome_e_bitrix(self):
        self.assertEqual(R.vincular(lead(bx={"COMMENTS": "11222333000181"}), ref()).company_id, "e1")
        self.assertEqual(R.vincular(lead(bx={"COMPANY_ID": "70"}), ref()).empresa_fonte, "bitrix_convertido")
        v = R.vincular(lead(contato_email="compras@betagrafica.com.br"), ref())
        self.assertEqual((v.company_id, v.empresa_conf), ("e2", "alta"))
        v = R.vincular(lead(contato_telefone="6232221111"), ref())
        self.assertEqual((v.company_id, v.empresa_conf), ("e3", "média"))
        self.assertEqual(R.vincular(lead(empresa_nome="Beta Gráfica Ltda"), ref()).company_id, "e2")
        self.assertEqual(R.vincular(lead(empresa_nome="Gama"), ref()).revisao, ["empresa: nome/domínio casa com várias empresas"])

    def test_fontes_divergentes_vao_para_revisao(self):
        v = R.vincular(lead(empresa_nome="Beta Gráfica", bx={"COMPANY_ID": "70"}), ref())
        self.assertEqual((v.company_id, v.revisao), (None, ["empresa: fontes apontam registros diferentes"]))

    def test_dominio_gratis_e_de_cooperativa_nao_identificam(self):
        self.assertIsNone(R.vincular(lead(contato_email="z@gmail.com"), ref()).company_id)
        self.assertIsNone(R.vincular(lead(contato_email="z@sicoob.com.br"), ref()).company_id)

    def test_vinculo_ja_preenchido_nao_e_trocado(self):
        v = R.vincular(lead(contact_id="cX", company_id="eX", contato_email="ana@acme.com.br"), ref())
        self.assertEqual((v.contact_id, v.company_id, v.revisao), (None, None, []))

    def test_so_cria_contato_com_meio_pessoal(self):
        self.assertTrue(R.pode_criar_contato(lead(contato_nome="Ana", contato_email="ana@x.com.br")))
        self.assertFalse(R.pode_criar_contato(lead(contato_nome="Ana", contato_email="vendas@x.com.br")))
        self.assertTrue(R.pode_criar_contato(lead(contato_nome="Ana", contato_email="vendas@x.com.br", contato_telefone="62999990000")))
        self.assertFalse(R.pode_criar_contato(lead(contato_nome="Ana", contato_email="adm04@promobrindes.com.br")))
        self.assertFalse(R.pode_criar_contato(lead(contato_nome="Ana Souza")))
        self.assertFalse(R.pode_criar_contato(lead(contato_nome="Kalunga", contato_email="kommerce@kalunga.com.br")))
        self.assertTrue(R.pode_criar_contato(lead(contato_nome="Rodrigo Schiming", contato_email="rschiming@x.com.br")))
        self.assertEqual(lead(contato_email="promocao@r.mercadopago.com").emails, [])

    def test_contatos_a_criar_deduplica_e_separa_nomes_diferentes(self):
        a = lead(id="a", bitrix_lead_id=1, contato_nome="Joana Reis", contato_telefone="62988887777", bx={"ASSIGNED_BY_ID": "5"})
        b = lead(id="b", bitrix_lead_id=2, contato_nome="joana", contato_telefone="6288887777", contato_email="j@x.com.br")
        c = lead(id="c", bitrix_lead_id=3, contato_nome="Paulo", contato_telefone="11977776666")
        d = lead(id="d", bitrix_lead_id=4, contato_nome="Rita", contato_telefone="11977776666")
        itens, rev, chave = contatos_a_criar([a, b, c, d], {"a": {"company_id": "e1"}}, {5: "vendedor-5"})
        self.assertEqual(len(itens), 1)
        it = itens[0]
        self.assertEqual((it["nome"], it["fones"], it["emails"], it["dono"], it["company_id"]),
                         ("Joana", ["62988887777"], ["j@x.com.br"], "vendedor-5", "e1"))
        self.assertEqual(sorted(m for _, m, _ in rev), ["contato novo: mesmo telefone/e-mail em leads com nomes diferentes"] * 2)
        self.assertEqual(chave, {"a": "tel:6288887777", "b": "tel:6288887777"})

    def test_receita_grupos_e_pista(self):
        g, fora = grupos_dos_leads([lead(id="a", empresa_nome="Transportes Rápido Ltda", contato_telefone="62999990000"),
                                    lead(id="b", empresa_nome="Sicoob Credi"), lead(id="c")])
        self.assertEqual(list(g), ["transportes rapido"])
        self.assertEqual(fora["sem nome de empresa"], 1)
        self.assertIn("transportadora", pista_nao_cliente("4930202", "rapido"))
        self.assertIsNone(pista_nao_cliente("4789099", "acme"))

    def test_atividade_de_lead_usa_o_lead_ligado_no_singu(self):
        atv = {"OWNER_TYPE_ID": "1", "OWNER_ID": "501"}
        self.assertEqual(mapa.vincular(atv, {501: {}}, {}, {}, {})[2], "órfã: sem contato nem empresa no Bitrix")
        self.assertEqual(mapa.vincular(atv, {501: {}}, {}, {}, {}, {501: ("c1", "e1")}),
                         ("c1", "e1", "lead ligado no Singu (contato+empresa)"))
        com = {"OWNER_TYPE_ID": "3", "OWNER_ID": "9", "COMMUNICATIONS": [{"ENTITY_TYPE_ID": "1", "ENTITY_ID": "502"}]}
        self.assertEqual(mapa.leads_da_atividade(com), [502])


FIXTURE = r"""
create schema _dormant;
create table _dormant.lead_history (lead_id uuid, campo text, valor_anterior text, valor_novo text, stage_anterior_id uuid, stage_novo_id uuid);
create type email_type as enum ('corporativo','pessoal','financeiro','nfe','marketing','comercial','compras');
create type phone_type as enum ('celular_corporativo','fixo_comercial','celular_pessoal','invalido');
create type data_source as enum ('CRM','WHATSAPP','MANUAL');
create table companies (id uuid primary key default gen_random_uuid(), nome_crm text not null, razao_social text,
  nome_fantasia text, cnpj text, cnpj_base varchar, is_matriz boolean default true, is_customer boolean default false,
  is_supplier boolean default false, is_carrier boolean default false, data_fundacao date, capital_social numeric,
  natureza_juridica varchar, natureza_juridica_desc varchar, porte_rf varchar, situacao_rf varchar, situacao_rf_data date,
  regime_tributario text, extra_data_rf jsonb, deleted_at timestamptz);
create table customers (id uuid primary key default gen_random_uuid(), company_id uuid not null unique);
create table suppliers (id uuid primary key default gen_random_uuid(), company_id uuid unique, categoria text, tipo_fornecedor text);
create table cnaes (codigo varchar(7) primary key);
insert into cnaes values ('4789099');
create table company_cnaes (company_id uuid not null, cnae_codigo varchar not null references cnaes(codigo), is_principal boolean,
  origem varchar, unique (company_id, cnae_codigo));
create table cidades (ibge_code integer primary key, nome text);
create table company_addresses (id uuid primary key default gen_random_uuid(), company_id uuid not null, tipo text, is_primary boolean,
  cep varchar, tipo_logradouro varchar, logradouro varchar, numero varchar, complemento text, bairro text, cidade text,
  estado varchar, cidade_ibge integer, origem varchar);
create table contacts (id uuid primary key default gen_random_uuid(), user_id uuid not null, company_id uuid references companies(id),
  first_name text, last_name text, cargo text, source data_source, phone text, whatsapp text, email text, extra_data jsonb,
  deleted_at timestamptz);
create table contact_phones (id uuid primary key default gen_random_uuid(), contact_id uuid not null references contacts(id) on delete cascade,
  phone_type phone_type default 'fixo_comercial', numero_normalizado varchar not null, is_primary bool default false,
  is_whatsapp bool default false, is_verified bool default false, created_at timestamptz default now(), numero_e164 varchar,
  fonte varchar, contexto varchar, numero varchar not null, unique (contact_id, numero_normalizado));
create table contact_emails (id uuid primary key default gen_random_uuid(), contact_id uuid not null references contacts(id) on delete cascade,
  email_type email_type, email varchar not null, email_normalizado varchar, is_primary bool, is_verified bool default false,
  created_at timestamptz default now(), fonte varchar, contexto varchar);
create table leads (id uuid primary key default gen_random_uuid(), status text default 'novo', stage_id uuid, owner_id uuid,
  company_id uuid references companies(id), contact_id uuid references contacts(id), dados_extras jsonb, deleted_at timestamptz);
-- produção (09/12/2026): public.registrar_lead_history, SET search_path TO 'public', 'pg_temp'
create function registrar_lead_history() returns trigger language plpgsql set search_path to 'public', 'pg_temp' as $f$
begin
  if old.stage_id is distinct from new.stage_id then
    insert into lead_history (lead_id, campo, valor_anterior, valor_novo, stage_anterior_id, stage_novo_id)
    values (new.id, 'stage_id', old.stage_id::text, new.stage_id::text, old.stage_id, new.stage_id); end if;
  if old.status is distinct from new.status then
    insert into lead_history (lead_id, campo, valor_anterior, valor_novo) values (new.id, 'status', old.status::text, new.status::text); end if;
  if old.owner_id is distinct from new.owner_id then
    insert into lead_history (lead_id, campo, valor_anterior, valor_novo) values (new.id, 'owner_id', old.owner_id::text, new.owner_id::text); end if;
  return new;
end $f$;
create trigger tr_lead_history after update on leads for each row execute function registrar_lead_history();
-- produção: trg_normalizar_telefone_contact + singu_sync_contact_phone (cópia de scripts/whaticket/test_gravar_whaticket.py)
create function trg_normalizar_telefone_contact() returns trigger language plpgsql as $f$
declare nn text; eh_celular boolean;
begin
  if new.numero is not null and new.numero <> '' then nn := regexp_replace(new.numero, '[^0-9]', '', 'g');
  else nn := regexp_replace(coalesce(new.numero_normalizado, ''), '[^0-9]', '', 'g'); end if;
  if nn = '' then return new; end if;
  if length(nn) >= 12 and left(nn, 2) = '55' then nn := substring(nn from 3); end if;
  if length(nn) < 8 or length(nn) > 13 then raise exception 'Número de telefone inválido'; end if;
  new.numero_normalizado := nn; new.numero_e164 := '+55' || nn;
  eh_celular := (length(nn) = 11 and substring(nn from 3 for 1) = '9');
  if tg_op = 'INSERT' or (tg_op = 'UPDATE' and old.numero is distinct from new.numero) then
    if eh_celular then new.phone_type := 'celular_corporativo'; new.is_whatsapp := true;
    else new.phone_type := 'fixo_comercial'; new.is_whatsapp := coalesce(new.is_whatsapp, false); end if;
  end if;
  return new;
end $f$;
create trigger trg_contact_phones_normalizar before insert or update on contact_phones for each row execute function trg_normalizar_telefone_contact();
create function singu_sync_contact_phone() returns trigger language plpgsql as $f$
declare v_contact_id uuid; v_primary_phone text; v_primary_whatsapp text;
begin
  v_contact_id := coalesce(new.contact_id, old.contact_id);
  select numero into v_primary_phone from contact_phones where contact_id = v_contact_id and numero is not null
   order by is_primary desc, is_verified desc, created_at desc limit 1;
  select numero into v_primary_whatsapp from contact_phones where contact_id = v_contact_id and numero is not null
   and is_whatsapp = true order by is_primary desc, created_at desc limit 1;
  update contacts set phone = v_primary_phone, whatsapp = v_primary_whatsapp where id = v_contact_id
   and (coalesce(phone,'') is distinct from coalesce(v_primary_phone,'') or coalesce(whatsapp,'') is distinct from coalesce(v_primary_whatsapp,''));
  return coalesce(new, old);
end $f$;
create trigger trg_singu_sync_contact_phone after insert or delete or update on contact_phones for each row execute function singu_sync_contact_phone();
-- produção: trg_normalizar_email (classificação resumida: pessoal x corporativo) + singu_sync_contact_email
create function trg_normalizar_email() returns trigger language plpgsql as $f$
begin
  if new.email is null or trim(new.email) = '' then return new; end if;
  new.email := lower(trim(new.email)); new.email_normalizado := new.email;
  if tg_op = 'INSERT' or old.email <> new.email then
    new.email_type := case when split_part(new.email, '@', 2) in ('gmail.com', 'hotmail.com') then 'pessoal' else 'corporativo' end::email_type;
  end if;
  return new;
end $f$;
create trigger trg_contact_emails_normalizar before insert or update of email on contact_emails for each row execute function trg_normalizar_email();
create function singu_sync_contact_email() returns trigger language plpgsql as $f$
declare v_contact_id uuid; v_primary_email text;
begin
  v_contact_id := coalesce(new.contact_id, old.contact_id);
  select email into v_primary_email from contact_emails where contact_id = v_contact_id and email is not null
   order by is_primary desc, is_verified desc, created_at desc limit 1;
  update contacts set email = v_primary_email where id = v_contact_id and coalesce(email,'') is distinct from coalesce(v_primary_email,'');
  return coalesce(new, old);
end $f$;
create trigger trg_singu_sync_contact_email after insert or delete or update on contact_emails for each row execute function singu_sync_contact_email();
"""
DONO = "0b7c504d-b3d9-4144-b6b5-40a57b84feef"


def empresa_nova(cnpj, leads):
    return {"tipo": "empresa", "acao": "criar", "fonte": "leads_bitrix", "grupo": "acme", "nome_citado": "Acme", "cnpj": cnpj,
            "company_id": None, "data_base": "2026-01-11", "cnpj_origem": "nome_exato", "cnpj_confianca": "média",
            "papeis": ["cliente"], "papel_fonte": "cliente:lead_bitrix", "papel_confianca": "média", "categoria": None,
            "tipo_atuacao": None, "regime": None, "contatos": [], "leads": leads,
            "receita": {"razao_social": "ACME COMERCIO LTDA", "nome_fantasia": "ACME", "identificador_matriz_filial": "1",
                        "situacao_rf": "Baixada", "data_situacao_cadastral": "2025-03-12", "data_inicio_atividade": "2001-01-01",
                        "natureza_juridica": "2062", "porte_rf": "Demais", "capital_social": 10.0, "cnae_principal": "4789099",
                        "cnaes_secundarios": [], "endereco": {"logradouro": None}}}


@unittest.skipUnless(psycopg and os.environ.get("PGHOST"), "sem Postgres de teste (PGHOST) ou psycopg")
class Gravacao(unittest.TestCase):
    def setUp(self):
        self.banco = f"t_ligar_{uuid.uuid4().hex[:8]}"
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

    def test_status_mudando_quebra_mas_o_vinculo_nao(self):
        lid = self.q("insert into leads default values returning id::text")[0][0]
        with self.assertRaises(psycopg.errors.UndefinedTable):  # prova: lead_history fora de public quebra etapa/status/dono
            self.q("update leads set status = 'qualificando' where id = %s", lid)
        emp = self.q("insert into companies (nome_crm) values ('X') returning id::text")[0][0]
        from gravar_ligar_leads import ligar_lead
        it = {"lead_id": lid, "empresa_fonte": "nome", "empresa_conf": "média"}
        self.assertTrue(ligar_lead(self.conn, it, None, emp, "agora"))
        self.assertEqual(self.q("select company_id::text, dados_extras->'vinculo_singu'->'empresa'->>'fonte' from leads"), [(emp, "nome")])

    def test_plano_completo_e_idempotente(self):
        from gravar_ligar_leads import aplicar_plano
        l1, l2, l3 = (self.q("insert into leads default values returning id::text")[0][0] for _ in range(3))
        outra = self.q("insert into companies (nome_crm) values ('Já ligada') returning id::text")[0][0]
        self.conn.execute("update leads set company_id = %s where id = %s", (outra, l3))
        velho = self.q("insert into contacts (user_id, first_name) values (%s, 'Velho') returning id::text", DONO)[0][0]
        self.conn.execute("insert into contact_phones (contact_id, numero) values (%s, '11977776666')", (velho,))
        plano = [empresa_nova("11222333000181", [l1, l3]),
                 {"tipo": "contato", "chave": "tel:6288887777", "nome": "Joana Reis", "cargo": "Compras", "fones": ["62988887777", "6232221111"],
                  "emails": ["Joana@Acme.com.br"], "dono": DONO, "dono_fonte": "admin", "company_id": None,
                  "empresa_cnpj": "11222333000181", "leads": [l1], "bitrix_lead_ids": [1]},
                 {"tipo": "contato", "chave": "tel:1177776666", "nome": "Paulo", "cargo": None, "fones": ["11977776666"], "emails": [],
                  "dono": DONO, "dono_fonte": "admin", "company_id": None, "empresa_cnpj": None, "leads": [l2], "bitrix_lead_ids": [2]},
                 {"tipo": "lead", "lead_id": l1, "contact_id": None, "contato_chave": "tel:6288887777", "contato_fonte": "criado",
                  "contato_conf": "alta", "contato_novo": True, "company_id": None, "empresa_cnpj": "11222333000181",
                  "empresa_fonte": "receita_nome_exato", "empresa_conf": "média", "empresa_novo": True},
                 {"tipo": "lead", "lead_id": l2, "contact_id": None, "contato_chave": "tel:1177776666", "contato_fonte": "criado",
                  "contato_conf": "alta", "contato_novo": True, "company_id": None, "empresa_cnpj": None},
                 {"tipo": "lead", "lead_id": l3, "contact_id": None, "contato_chave": None, "company_id": None,
                  "empresa_cnpj": "11222333000181", "empresa_fonte": "receita_nome_exato", "empresa_conf": "média"}]
        r = aplicar_plano(self.conn, plano, lote=1, log=lambda m: None)
        self.assertEqual((r["empresas_criadas"], r["contatos_criados"], r["contatos_existe_outro"], r["leads_ligados"], r["leads_sem_mudanca"]),
                         (1, 1, 1, 1, 2))
        emp = self.q("select id::text, is_customer, situacao_rf, extra_data_rf->'importacao_conversas'->>'fonte' from companies where cnpj is not null")[0]
        self.assertEqual(emp[1:], (True, "Baixada", "leads_bitrix"))
        self.assertEqual(self.q("select count(*) from customers")[0][0], 0)  # cliente novo sem dono, fora do rodízio
        ct = self.q("select id::text, company_id::text, first_name, last_name, cargo, source::text, phone, whatsapp, email, "
                    "extra_data->'vinculo_leads_bitrix'->>'chave' from contacts where first_name = 'Joana'")[0]
        self.assertEqual(ct[1:], (emp[0], "Joana", "Reis", "Compras", "CRM", "62988887777", "62988887777", "joana@acme.com.br", "tel:6288887777"))
        self.assertEqual(self.q("select count(*) from contact_phones where contact_id = %s", ct[0])[0][0], 2)
        self.assertEqual(self.q("select contact_id::text, company_id::text, dados_extras->'vinculo_singu'->'contato'->>'criado' from leads where id = %s", l1),
                         [(ct[0], emp[0], "true")])
        self.assertEqual(self.q("select contact_id, company_id::text from leads where id = %s", l2), [(None, None)])  # telefone já de outro contato
        self.assertEqual(self.q("select company_id::text from leads where id = %s", l3)[0][0], outra)  # vínculo existente não é trocado
        r = aplicar_plano(self.conn, plano, lote=10, log=lambda m: None)
        self.assertEqual((r["empresas_criadas"], r["empresas_ja_criadas"], r["contatos_criados"], r["contatos_ja_criados"], r["leads_ligados"]),
                         (0, 1, 0, 1, 0))
        self.assertEqual(self.q("select count(*) from contacts")[0][0], 2)
        self.assertEqual(json.loads(self.q("select dados_extras::text from leads where id = %s", l1)[0][0])["vinculo_singu"]["empresa"]["fonte"],
                         "receita_nome_exato")


if __name__ == "__main__":
    unittest.main()
