"""Teste do SQL de gravação do importador de atividades num Postgres DESCARTÁVEL.

Só roda com PG_TESTE_URL definido (nunca aponte para produção), ex.:
  docker run -d --rm --name pg-teste -e POSTGRES_PASSWORD=t -p 55491:5432 postgres:17-alpine
  PG_TESTE_URL=postgresql://postgres:t@localhost:55491/postgres python -m unittest test_gravacao_atividades_pg

Recria um recorte de public.interactions com as mesmas colunas, CHECKs, FKs e defaults usados pela
gravação, um trigger "espião" (no lugar dos 15 reais) e aplica a migration do índice único de verdade.
"""
import datetime as dt
import os
import unittest
from pathlib import Path

import importar_atividades_bitrix as imp

URL = os.environ.get("PG_TESTE_URL")
MIGRATION = Path(__file__).resolve().parents[2] / "supabase/migrations/20261208150100_interactions_bitrix_activity_id_unico.sql"
ESQUEMA = """
drop schema if exists public cascade; create schema public;
create table public.users (id integer primary key, email text);
create table public.contacts (id uuid primary key, company_id uuid, bitrix_contact_id integer,
  deleted_at timestamptz, is_duplicate boolean, created_at timestamptz default now());
create table public.companies (id uuid primary key, bitrix_company_id integer, deleted_at timestamptz,
  created_at timestamptz default now());
create table public.interactions (
  id uuid primary key default gen_random_uuid(),
  contact_id uuid references public.contacts(id) on delete set null,
  company_id uuid references public.companies(id) on delete set null,
  channel text not null, direction text not null, status text default 'concluido',
  assunto varchar(255), resumo text, conteudo text,
  data_interacao timestamptz not null default now(), data_agendada timestamptz,
  duracao_segundos integer, usuario_responsavel_id integer references public.users(id),
  metadata jsonb default '{}'::jsonb, anexos jsonb default '[]'::jsonb,
  external_id varchar(100), source_system varchar(50), bitrix_activity_id integer,
  requer_followup boolean default false, created_at timestamptz default now(),
  updated_at timestamptz default now(), type text, title text, content text, duration integer,
  initiated_by text, follow_up_required boolean not null default false, user_id uuid,
  constraint chk_interaction_target check (contact_id is not null or company_id is not null),
  constraint chk_interactions_status check (status = any (array['pendente','concluido','cancelado','agendado'])),
  constraint interactions_type_check check (type = any (array['whatsapp','call','email','meeting','note','social','system','commercial','sdr_alert'])),
  constraint interactions_initiated_by_check check (initiated_by = any (array['us','them'])));
create table public.disparos (n serial primary key, op text);
create function public.espiao() returns trigger language plpgsql as
  $$ begin insert into public.disparos(op) values (tg_op); return new; end $$;
create trigger espiao_antes before insert on public.interactions for each row execute function public.espiao();
create trigger espiao_depois after insert on public.interactions for each row execute function public.espiao();
insert into public.users values (10, 'vendas@x.com');
insert into public.companies (id, bitrix_company_id) values ('00000000-0000-0000-0000-0000000000e1', 20);
insert into public.contacts (id, company_id, bitrix_contact_id) values ('00000000-0000-0000-0000-0000000000c1', '00000000-0000-0000-0000-0000000000e1', 10);
"""
C1, E1 = "00000000-0000-0000-0000-0000000000c1", "00000000-0000-0000-0000-0000000000e1"


def _atv(i, **kw):
    return {"ID": str(i), "OWNER_TYPE_ID": "3", "OWNER_ID": "10", "TYPE_ID": "2", "PROVIDER_ID": "VOXIMPLANT_CALL",
            "SUBJECT": f"Ligação {i}", "DESCRIPTION": "<p>oi</p>", "DESCRIPTION_TYPE": "3", "DIRECTION": "1",
            "START_TIME": "2021-07-05T19:09:53+03:00", "END_TIME": "2021-07-05T19:10:18+03:00",
            "COMPLETED": "Y", "RESPONSIBLE_ID": "1", "FILES": [{"id": 5, "url": "https://x?_efd=assinatura"}], **kw}


@unittest.skipUnless(URL, "defina PG_TESTE_URL (Postgres descartável)")
class Gravacao(unittest.TestCase):
    def setUp(self):
        import psycopg
        self.conn = psycopg.connect(URL, autocommit=True)
        self.conn.execute(ESQUEMA)
        self.agora = dt.datetime.now(dt.timezone.utc).isoformat(timespec="seconds")

    def tearDown(self):
        self.conn.close()

    def _linhas(self, ids, **kw):
        return [imp.montar(_atv(i, **kw), C1, E1, 10, self.agora) for i in ids]

    def test_sem_indice_o_mapa_avisa_e_com_indice_grava_idempotente_sem_trigger(self):
        self.assertFalse(imp.mapas_singu(self.conn)[4])
        self.conn.execute(MIGRATION.read_text())
        self.assertTrue(imp.mapas_singu(self.conn)[4])
        self.conn.execute(MIGRATION.read_text())  # migration idempotente
        self.assertEqual(imp.gravar(self.conn, self._linhas(range(1, 8)), lote=3), 7)
        imp.gravar(self.conn, self._linhas(range(1, 8)), lote=3)  # 2ª rodada não duplica
        self.assertEqual(self.conn.execute("select count(*) from public.interactions").fetchone()[0], 7)
        self.assertEqual(self.conn.execute("select count(*) from public.disparos").fetchone()[0], 0)
        r = self.conn.execute(
            "select type, channel, direction, initiated_by, title, assunto, content, conteudo, duration, "
            "duracao_segundos, created_at = data_interacao, source_system, external_id, usuario_responsavel_id, "
            "metadata->'importacao_bitrix'->>'versao', anexos::text, status "
            "from public.interactions where bitrix_activity_id = 1").fetchone()
        self.assertEqual(r[:12], ("call", "telefone", "inbound", "them", "Ligação 1", "Ligação 1", "oi", "oi", 25, 25,
                                  True, "bitrix24_historico"))
        self.assertEqual(r[12:15], ("bitrix24:activity:1", 10, "1"))
        self.assertNotIn("assinatura", r[15])
        self.assertEqual(r[16], "concluido")
        # a sessão volta ao normal fora do lote: trigger dispara em INSERT comum
        self.conn.execute(f"insert into public.interactions (contact_id, channel, direction) values ('{C1}','email','outbound')")
        self.assertEqual(self.conn.execute("select count(*) from public.disparos").fetchone()[0], 2)

    def test_check_vale_no_lote_e_erro_desfaz_so_o_lote(self):
        import psycopg
        self.conn.execute(MIGRATION.read_text())
        ruim = {**self._linhas([10])[0], "type": "inventado"}
        with self.assertRaises(psycopg.errors.CheckViolation):
            imp.gravar(self.conn, self._linhas([9]) + [ruim], lote=1)
        self.assertEqual(self.conn.execute("select count(*) from public.interactions").fetchone()[0], 1)

    def test_replica_desliga_fk_por_isso_o_script_valida_antes(self):
        # Prova do risco: com session_replication_role=replica a FK não é checada. O importador só
        # usa ids vindos do próprio Singu (mapas_singu), nunca o id cru do Bitrix.
        self.conn.execute(MIGRATION.read_text())
        imp.gravar(self.conn, [{**self._linhas([11])[0], "usuario_responsavel_id": 999}], lote=1)
        self.assertEqual(self.conn.execute(
            "select count(*) from public.interactions where usuario_responsavel_id = 999").fetchone()[0], 1)

if __name__ == "__main__":
    unittest.main()
