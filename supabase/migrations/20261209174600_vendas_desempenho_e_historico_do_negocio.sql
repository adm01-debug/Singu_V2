-- ===========================================================================
-- Desempenho do vendedor e historico do negocio
--
-- CAUSA
-- A onda "SalesPro" (20260321 1228..1300) criou 8 tabelas, a limpeza das
-- mesmas 12h50 as derrubou, as migrations mig_002..mig_008 as recriaram e o
-- arquivamento em massa 20260321192912 as levou para o schema `_dormant`
-- por estarem vazias. Medido em producao (projeto pgxfvjmuubtbowutlide,
-- 09/12/2026): as 8 seguem em `_dormant`, com 0 linhas, 1 policy de negacao
-- (`dormant_deny_all_*`, `using false`) cada -- `salesperson_preferences` sem
-- RLS -- e ZERO referencias no banco (nenhuma view, nenhuma funcao cita
-- qualquer uma delas) e ZERO referencias no codigo (`src/` e
-- `supabase/functions/` nao citam nenhum dos 8 nomes). Nunca houve produtor,
-- consumidor nem tela: o subsistema inteiro nasceu morto.
--
-- O que ele deveria medir, e que hoje nao se mede em lugar nenhum:
--   * `salesperson_xp` / `xp_history` -- XP, nivel e extrato do vendedor;
--   * `activity_goals` -- meta diaria por canal. Suas 5 colunas
--     (calls/emails/meetings/linkedin/whatsapp) sao exatamente os 5 primeiros
--     valores do enum `activity_type` de `public.sales_activities`: o par
--     meta x realizado estava desenhado e ficou sem ninguem para somar;
--   * `salesperson_preferences` -- som de celebracao e volume;
--   * `category_metrics` -- participacao de cada categoria por dia, derivavel
--     de `public.sales` (`category` CHECK subscription|service|project|other);
--   * `deal_stage_history` / `deal_outcomes` / `deal_chat_history` -- trilha
--     de estagio, desfecho (ganhou/perdeu + motivo) e perguntas do negocio,
--     todas com FK para `public.sales` e `public.salespeople`, que ESTAO em
--     public e vivas (12 vendedores, 5 atividades, 2 conquistas; `sales` ainda
--     em 0 porque a tela de cadastro de venda nao existe).
--
-- CORRECAO
-- Devolver as 8 para `public`, trocar a negacao por RLS de dono (ponte
-- `salespeople.auth_user_id = auth.uid()`, igual a `legacy_sales_owner`),
-- ligar os produtores que faltavam (gatilhos em `sales`, `sales_activities` e
-- `achievements` + recalculo diario de `category_metrics`) e abrir as RPCs de
-- escrita que a tela usa. Escrita em tabela de historico nao passa por
-- `authenticated`: so `select`; quem grava e funcao SECURITY DEFINER.
--
-- A COBRANCA DE XP E IDEMPOTENTE: `xp_history` ganha indice unico por
-- (vendedor, origem, id de origem), entao reexecutar o backfill ou um gatilho
-- disparar duas vezes nao dobra pontos.
--
-- CURVA DE NIVEL (documentada para o dono): o nivel L exige
-- 50*L*(L-1) XP acumulados -- nivel 2 em 100, nivel 3 em 300, nivel 4 em 600.
-- Cada nivel custa 100 XP mais que o anterior. `src/lib/vendas/xp.ts` repete a
-- mesma conta para a barra de progresso nao precisar de ida ao banco.
--
-- DEPOIS DE APLICAR (dono): `node scripts/rls-matrix/check-rls-baseline.mjs --update`
-- e regerar `src/integrations/supabase/types.ts`; os hooks usam o idioma
-- `from('<tabela>' as never)` do repo (ver src/hooks/useTeamDashboard.ts:54)
-- justamente porque as 8 ainda nao estao nos tipos gerados.
--
-- ROLLBACK (manual, nesta ordem):
--   drop trigger if exists trg_sales_historico_estagio on public.sales;
--   drop trigger if exists trg_sales_desfecho_e_xp on public.sales;
--   drop trigger if exists trg_sales_activities_xp on public.sales_activities;
--   drop trigger if exists trg_achievements_xp on public.achievements;
--   select cron.unschedule('vendas-metricas-categoria-diario');
--   drop function if exists public.fn_vendas_desempenho_painel(),
--     public.fn_vendas_definir_metas_atividade(integer,integer,integer,integer,integer),
--     public.fn_vendas_definir_preferencias(boolean,numeric,text,text),
--     public.fn_vendas_registrar_desfecho(uuid,text,text,text),
--     public.fn_vendas_registrar_pergunta(uuid,text),
--     public.fn_vendas_responder_pergunta(uuid,text),
--     public.fn_vendas_metricas_categoria_recalcular(date),
--     public.fn_vendas_garantir_conta(uuid), public.fn_vendas_meu_vendedor(),
--     public.fn_xp_conceder(uuid,integer,text,text,text),
--     public.fn_xp_nivel(integer), public.fn_xp_limiar(integer),
--     public.fn_sales_historico_estagio(), public.fn_sales_desfecho_e_xp(),
--     public.fn_sales_activities_xp(), public.fn_achievements_xp();
--   alter table public.<cada uma das 8> set schema _dormant;
-- ===========================================================================

-- ---------------------------------------------------------------------------
-- 1. Trazer de volta do arquivo morto
--    Em producao as 8 estao em `_dormant`; num banco reconstruido a partir
--    desta cadeia a 20260407000000 ja as devolveu a `public`. As duas pontas
--    passam por aqui sem erro.
-- ---------------------------------------------------------------------------
do $$
declare
  t text;
  tabelas text[] := array[
    'activity_goals', 'salesperson_xp', 'xp_history', 'salesperson_preferences',
    'category_metrics', 'deal_chat_history', 'deal_outcomes', 'deal_stage_history'
  ];
begin
  foreach t in array tabelas loop
    if to_regclass('public.' || quote_ident(t)) is null
       and to_regclass('_dormant.' || quote_ident(t)) is not null then
      execute format('alter table _dormant.%I set schema public', t);
    end if;
  end loop;
end $$;

-- Rede de seguranca: se um banco novo nao tiver nenhuma das duas copias, cria
-- com a estrutura medida em producao em 09/12/2026.
create table if not exists public.salesperson_xp (
  id uuid primary key default gen_random_uuid(),
  salesperson_id uuid not null unique references public.salespeople(id) on delete cascade,
  total_xp integer not null default 0,
  current_level integer not null default 1,
  xp_to_next_level integer not null default 100,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table if not exists public.xp_history (
  id uuid primary key default gen_random_uuid(),
  salesperson_id uuid not null references public.salespeople(id) on delete cascade,
  xp_amount integer not null,
  source_type text not null,
  source_id text,
  description text,
  created_at timestamptz not null default now()
);

create table if not exists public.activity_goals (
  id uuid primary key default gen_random_uuid(),
  salesperson_id uuid not null unique references public.salespeople(id) on delete cascade,
  calls_goal integer not null default 30,
  emails_goal integer not null default 20,
  meetings_goal integer not null default 3,
  linkedin_goal integer not null default 10,
  whatsapp_goal integer not null default 15,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table if not exists public.salesperson_preferences (
  id uuid primary key default gen_random_uuid(),
  salesperson_id uuid not null unique references public.salespeople(id) on delete cascade,
  sound_enabled boolean not null default true,
  sound_volume numeric(3,2) not null default 0.7,
  celebration_sound text default 'default',
  notification_sound text default 'default',
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table if not exists public.category_metrics (
  id uuid primary key default gen_random_uuid(),
  date date not null,
  category text not null,
  percentage numeric(5,2) not null default 0,
  created_at timestamptz not null default now(),
  unique (date, category)
);

create table if not exists public.deal_stage_history (
  id uuid primary key default gen_random_uuid(),
  sale_id uuid references public.sales(id) on delete cascade,
  stage text not null,
  entered_at timestamptz not null default now(),
  exited_at timestamptz
);

create table if not exists public.deal_outcomes (
  id uuid primary key default gen_random_uuid(),
  sale_id uuid references public.sales(id) on delete cascade,
  salesperson_id uuid references public.salespeople(id) on delete cascade,
  outcome text not null check (outcome = any (array['won'::text, 'lost'::text])),
  reason text not null,
  notes text,
  created_at timestamptz not null default now()
);

create table if not exists public.deal_chat_history (
  id uuid primary key default gen_random_uuid(),
  deal_id uuid not null references public.sales(id) on delete cascade,
  salesperson_id uuid references public.salespeople(id) on delete set null,
  question text not null,
  response text,
  created_at timestamptz not null default now()
);

-- Indices que dao a idempotencia e os upserts.
create unique index if not exists xp_history_fonte_unica
  on public.xp_history (salesperson_id, source_type, source_id)
  where source_id is not null;
create index if not exists xp_history_vendedor_data
  on public.xp_history (salesperson_id, created_at desc);
-- Nao pode ser indice parcial: `on conflict (sale_id)` so aceita arbitro total.
create unique index if not exists deal_outcomes_sale_unica
  on public.deal_outcomes (sale_id);
create index if not exists deal_stage_history_sale_aberto
  on public.deal_stage_history (sale_id) where exited_at is null;
create index if not exists deal_chat_history_deal_data
  on public.deal_chat_history (deal_id, created_at desc);
create index if not exists category_metrics_data
  on public.category_metrics (date desc);

-- ---------------------------------------------------------------------------
-- 2. Ponte de dono: qual vendedor e o chamador
--    Mesmo criterio de `legacy_salespeople_owner` / `legacy_sales_owner`.
-- ---------------------------------------------------------------------------
create or replace function public.fn_vendas_meu_vendedor()
returns uuid
language sql
stable
security definer
set search_path = public, pg_catalog
as $$
  select sp.id from public.salespeople sp
   where sp.auth_user_id = (select auth.uid())
   order by sp.is_active desc, sp.created_at
   limit 1
$$;

comment on function public.fn_vendas_meu_vendedor() is
  'Id do vendedor (public.salespeople) do usuario autenticado. Usada nas policies das tabelas de desempenho.';

revoke all on function public.fn_vendas_meu_vendedor() from public;
revoke all on function public.fn_vendas_meu_vendedor() from anon;
grant execute on function public.fn_vendas_meu_vendedor() to authenticated, service_role;

-- ---------------------------------------------------------------------------
-- 3. Tirar a negacao do arquivamento e por RLS de dono
-- ---------------------------------------------------------------------------
do $$
declare
  t text;
  tabelas text[] := array[
    'activity_goals', 'salesperson_xp', 'xp_history', 'salesperson_preferences',
    'category_metrics', 'deal_chat_history', 'deal_outcomes', 'deal_stage_history'
  ];
begin
  foreach t in array tabelas loop
    execute format('drop policy if exists %I on public.%I', 'dormant_deny_all_' || t, t);
    execute format('alter table public.%I enable row level security', t);
    execute format('revoke all on public.%I from anon', t);
    execute format('revoke all on public.%I from authenticated', t);
    execute format('grant select on public.%I to authenticated', t);
    execute format('grant all on public.%I to service_role', t);
    execute format('drop policy if exists %I on public.%I', 'vendas_desempenho_service_' || t, t);
    execute format(
      'create policy %I on public.%I for all to service_role using (true) with check (true)',
      'vendas_desempenho_service_' || t, t);
  end loop;
end $$;

drop policy if exists salesperson_xp_dono on public.salesperson_xp;
create policy salesperson_xp_dono on public.salesperson_xp
  for select to authenticated
  using (salesperson_id = public.fn_vendas_meu_vendedor());

drop policy if exists xp_history_dono on public.xp_history;
create policy xp_history_dono on public.xp_history
  for select to authenticated
  using (salesperson_id = public.fn_vendas_meu_vendedor());

drop policy if exists activity_goals_dono on public.activity_goals;
create policy activity_goals_dono on public.activity_goals
  for select to authenticated
  using (salesperson_id = public.fn_vendas_meu_vendedor());

drop policy if exists salesperson_preferences_dono on public.salesperson_preferences;
create policy salesperson_preferences_dono on public.salesperson_preferences
  for select to authenticated
  using (salesperson_id = public.fn_vendas_meu_vendedor());

-- `category_metrics` guarda so (dia, categoria, percentual): numero agregado da
-- operacao, sem dado pessoal e sem valor em reais. Leitura liberada a quem esta
-- autenticado; a escrita continua so na funcao de recalculo.
drop policy if exists category_metrics_leitura on public.category_metrics;
create policy category_metrics_leitura on public.category_metrics
  for select to authenticated
  using (true);

drop policy if exists deal_stage_history_dono on public.deal_stage_history;
create policy deal_stage_history_dono on public.deal_stage_history
  for select to authenticated
  using (exists (
    select 1 from public.sales s
     where s.id = deal_stage_history.sale_id
       and s.salesperson_id = public.fn_vendas_meu_vendedor()));

drop policy if exists deal_outcomes_dono on public.deal_outcomes;
create policy deal_outcomes_dono on public.deal_outcomes
  for select to authenticated
  using (
    salesperson_id = public.fn_vendas_meu_vendedor()
    or exists (
      select 1 from public.sales s
       where s.id = deal_outcomes.sale_id
         and s.salesperson_id = public.fn_vendas_meu_vendedor()));

drop policy if exists deal_chat_history_dono on public.deal_chat_history;
create policy deal_chat_history_dono on public.deal_chat_history
  for select to authenticated
  using (
    salesperson_id = public.fn_vendas_meu_vendedor()
    or exists (
      select 1 from public.sales s
       where s.id = deal_chat_history.deal_id
         and s.salesperson_id = public.fn_vendas_meu_vendedor()));

-- ---------------------------------------------------------------------------
-- 4. Curva de nivel (a mesma conta de src/lib/vendas/xp.ts)
-- ---------------------------------------------------------------------------
create or replace function public.fn_xp_limiar(p_nivel integer)
returns integer
language sql
immutable
parallel safe
as $$ select greatest(0, 50 * p_nivel * (p_nivel - 1)) $$;

create or replace function public.fn_xp_nivel(p_total integer)
returns integer
language plpgsql
immutable
parallel safe
as $$
declare
  v_nivel integer := 1;
begin
  if p_total is null or p_total <= 0 then
    return 1;
  end if;
  while v_nivel < 100 and p_total >= public.fn_xp_limiar(v_nivel + 1) loop
    v_nivel := v_nivel + 1;
  end loop;
  return v_nivel;
end $$;

comment on function public.fn_xp_limiar(integer) is
  'XP acumulado necessario para alcancar o nivel informado: 50*L*(L-1).';
comment on function public.fn_xp_nivel(integer) is
  'Nivel correspondente ao XP acumulado, teto no nivel 100.';

revoke all on function public.fn_xp_limiar(integer) from public;
revoke all on function public.fn_xp_limiar(integer) from anon;
revoke all on function public.fn_xp_limiar(integer) from authenticated;
revoke all on function public.fn_xp_nivel(integer) from public;
revoke all on function public.fn_xp_nivel(integer) from anon;
revoke all on function public.fn_xp_nivel(integer) from authenticated;
grant execute on function public.fn_xp_limiar(integer) to service_role;
grant execute on function public.fn_xp_nivel(integer) to service_role;

-- ---------------------------------------------------------------------------
-- 5. Concessao de XP -- unico caminho de escrita em xp_history/salesperson_xp
-- ---------------------------------------------------------------------------
create or replace function public.fn_xp_conceder(
  p_salesperson uuid,
  p_xp integer,
  p_source_type text,
  p_source_id text default null,
  p_descricao text default null
)
returns void
language plpgsql
security definer
set search_path = public, pg_catalog
as $$
declare
  v_total integer;
  v_nivel integer;
begin
  if p_salesperson is null or p_xp is null or p_xp <= 0 or coalesce(btrim(p_source_type), '') = '' then
    return;
  end if;
  if not exists (select 1 from public.salespeople sp where sp.id = p_salesperson) then
    return;
  end if;

  begin
    insert into public.xp_history (salesperson_id, xp_amount, source_type, source_id, description)
    values (p_salesperson, p_xp, btrim(p_source_type), p_source_id, p_descricao);
  exception when unique_violation then
    -- mesma origem ja pontuou: nada a fazer (gatilho repetido ou backfill reexecutado)
    return;
  end;

  select coalesce(sum(xp_amount), 0) into v_total
    from public.xp_history where salesperson_id = p_salesperson;
  v_nivel := public.fn_xp_nivel(v_total);

  insert into public.salesperson_xp (salesperson_id, total_xp, current_level, xp_to_next_level)
  values (p_salesperson, v_total, v_nivel, greatest(0, public.fn_xp_limiar(v_nivel + 1) - v_total))
  on conflict (salesperson_id) do update
    set total_xp = excluded.total_xp,
        current_level = excluded.current_level,
        xp_to_next_level = excluded.xp_to_next_level,
        updated_at = now();
end $$;

comment on function public.fn_xp_conceder(uuid, integer, text, text, text) is
  'Credita XP ao vendedor e recalcula nivel. Idempotente por (vendedor, origem, id de origem).';

revoke all on function public.fn_xp_conceder(uuid, integer, text, text, text) from public;
revoke all on function public.fn_xp_conceder(uuid, integer, text, text, text) from anon;
revoke all on function public.fn_xp_conceder(uuid, integer, text, text, text) from authenticated;
grant execute on function public.fn_xp_conceder(uuid, integer, text, text, text) to service_role;

-- ---------------------------------------------------------------------------
-- 6. Conta do vendedor: XP, meta e preferencia nascem com valor padrao
-- ---------------------------------------------------------------------------
create or replace function public.fn_vendas_garantir_conta(p_salesperson uuid)
returns void
language plpgsql
security definer
set search_path = public, pg_catalog
as $$
begin
  if p_salesperson is null then
    return;
  end if;
  insert into public.salesperson_xp (salesperson_id) values (p_salesperson)
    on conflict (salesperson_id) do nothing;
  insert into public.activity_goals (salesperson_id) values (p_salesperson)
    on conflict (salesperson_id) do nothing;
  insert into public.salesperson_preferences (salesperson_id) values (p_salesperson)
    on conflict (salesperson_id) do nothing;
end $$;

comment on function public.fn_vendas_garantir_conta(uuid) is
  'Cria, se faltar, as linhas de XP, meta de atividade e preferencia do vendedor.';

revoke all on function public.fn_vendas_garantir_conta(uuid) from public;
revoke all on function public.fn_vendas_garantir_conta(uuid) from anon;
revoke all on function public.fn_vendas_garantir_conta(uuid) from authenticated;
grant execute on function public.fn_vendas_garantir_conta(uuid) to service_role;

-- ---------------------------------------------------------------------------
-- 7. Produtores: os gatilhos que nunca existiram
-- ---------------------------------------------------------------------------

-- 7.1 Trilha de estagio da venda. Falha aqui nunca impede cadastrar/mover
-- venda: grava WARNING e segue (AFTER ... return null).
create or replace function public.fn_sales_historico_estagio()
returns trigger
language plpgsql
security definer
set search_path = public, pg_catalog
as $$
begin
  if tg_op = 'INSERT' then
    insert into public.deal_stage_history (sale_id, stage, entered_at)
    values (new.id, new.status, coalesce(new.created_at, now()));
  elsif new.status is distinct from old.status then
    update public.deal_stage_history
       set exited_at = now()
     where sale_id = new.id and exited_at is null;
    insert into public.deal_stage_history (sale_id, stage, entered_at)
    values (new.id, new.status, now());
  end if;
  return null;
exception when others then
  raise warning 'historico de estagio da venda % nao gravado: %', new.id, sqlerrm;
  return null;
end $$;

comment on function public.fn_sales_historico_estagio() is
  'Abre e fecha a linha de deal_stage_history a cada mudanca de public.sales.status.';

revoke all on function public.fn_sales_historico_estagio() from public;
revoke all on function public.fn_sales_historico_estagio() from anon;
revoke all on function public.fn_sales_historico_estagio() from authenticated;

drop trigger if exists trg_sales_historico_estagio on public.sales;
create trigger trg_sales_historico_estagio
  after insert or update of status on public.sales
  for each row execute function public.fn_sales_historico_estagio();

-- 7.2 Desfecho da venda + XP de venda ganha.
-- XP = 1 ponto por R$ 100 do valor, piso 10 e teto 500.
create or replace function public.fn_sales_desfecho_e_xp()
returns trigger
language plpgsql
security definer
set search_path = public, pg_catalog
as $$
declare
  v_outcome text;
  v_xp integer;
begin
  if new.status is null or new.status not in ('completed', 'cancelled') then
    return null;
  end if;
  if tg_op = 'UPDATE' and old.status = new.status then
    return null;
  end if;

  v_outcome := case when new.status = 'completed' then 'won' else 'lost' end;

  insert into public.deal_outcomes (sale_id, salesperson_id, outcome, reason)
  values (
    new.id,
    new.salesperson_id,
    v_outcome,
    coalesce(
      nullif(btrim(new.delete_reason), ''),
      case when v_outcome = 'won' then 'venda concluida' else 'nao informado' end)
  )
  on conflict (sale_id) do update
    set outcome = excluded.outcome,
        salesperson_id = excluded.salesperson_id,
        -- motivo escrito por pessoa (via fn_vendas_registrar_desfecho) nao e sobrescrito
        reason = case
                   when public.deal_outcomes.reason in ('venda concluida', 'nao informado')
                     then excluded.reason
                   else public.deal_outcomes.reason
                 end;

  if v_outcome = 'won' and new.salesperson_id is not null then
    v_xp := greatest(10, least(500, floor(coalesce(new.amount, 0) / 100)::integer));
    perform public.fn_xp_conceder(
      new.salesperson_id, v_xp, 'venda', new.id::text,
      'Venda concluida: ' || coalesce(new.client_name, 'cliente'));
  end if;

  return null;
exception when others then
  raise warning 'desfecho da venda % nao gravado: %', new.id, sqlerrm;
  return null;
end $$;

comment on function public.fn_sales_desfecho_e_xp() is
  'Grava deal_outcomes quando a venda fecha (completed=won, cancelled=lost) e credita XP na venda ganha.';

revoke all on function public.fn_sales_desfecho_e_xp() from public;
revoke all on function public.fn_sales_desfecho_e_xp() from anon;
revoke all on function public.fn_sales_desfecho_e_xp() from authenticated;

drop trigger if exists trg_sales_desfecho_e_xp on public.sales;
create trigger trg_sales_desfecho_e_xp
  after insert or update of status on public.sales
  for each row execute function public.fn_sales_desfecho_e_xp();

-- 7.3 XP por atividade registrada. Os pesos seguem o custo de cada canal.
create or replace function public.fn_sales_activities_xp()
returns trigger
language plpgsql
security definer
set search_path = public, pg_catalog
as $$
declare
  v_xp integer;
begin
  if new.salesperson_id is null then
    return null;
  end if;
  v_xp := case new.activity_type
            when 'meeting' then 15
            when 'call' then 5
            when 'linkedin' then 3
            when 'whatsapp' then 3
            when 'email' then 2
            else 1
          end;
  perform public.fn_xp_conceder(
    new.salesperson_id, v_xp, 'atividade', new.id::text,
    'Atividade: ' || new.activity_type::text);
  return null;
exception when others then
  raise warning 'XP da atividade % nao creditado: %', new.id, sqlerrm;
  return null;
end $$;

comment on function public.fn_sales_activities_xp() is
  'Credita XP a cada public.sales_activities inserida (reuniao 15, ligacao 5, linkedin/whatsapp 3, email 2).';

revoke all on function public.fn_sales_activities_xp() from public;
revoke all on function public.fn_sales_activities_xp() from anon;
revoke all on function public.fn_sales_activities_xp() from authenticated;

drop trigger if exists trg_sales_activities_xp on public.sales_activities;
create trigger trg_sales_activities_xp
  after insert on public.sales_activities
  for each row execute function public.fn_sales_activities_xp();

-- 7.4 XP por conquista (public.achievements, 2 linhas em producao e nenhum
-- consumidor antes desta migration).
create or replace function public.fn_achievements_xp()
returns trigger
language plpgsql
security definer
set search_path = public, pg_catalog
as $$
begin
  perform public.fn_xp_conceder(
    new.salesperson_id, 25, 'conquista', new.id::text,
    'Conquista: ' || coalesce(new.achievement_type, 'daily_goal'));
  return null;
exception when others then
  raise warning 'XP da conquista % nao creditado: %', new.id, sqlerrm;
  return null;
end $$;

comment on function public.fn_achievements_xp() is
  'Credita 25 XP a cada conquista registrada em public.achievements.';

revoke all on function public.fn_achievements_xp() from public;
revoke all on function public.fn_achievements_xp() from anon;
revoke all on function public.fn_achievements_xp() from authenticated;

drop trigger if exists trg_achievements_xp on public.achievements;
create trigger trg_achievements_xp
  after insert on public.achievements
  for each row execute function public.fn_achievements_xp();

-- ---------------------------------------------------------------------------
-- 8. Participacao por categoria: o unico produtor de category_metrics
-- ---------------------------------------------------------------------------
create or replace function public.fn_vendas_metricas_categoria_recalcular(p_data date default current_date)
returns integer
language plpgsql
security definer
set search_path = public, pg_catalog
as $$
declare
  v_dia date := coalesce(p_data, current_date);
  v_total numeric;
  v_linhas integer;
begin
  select coalesce(sum(s.amount), 0) into v_total
    from public.sales s
   where s.deleted_at is null
     and (s.created_at at time zone 'America/Sao_Paulo')::date = v_dia;

  if v_total <= 0 then
    delete from public.category_metrics where date = v_dia;
    return 0;
  end if;

  insert into public.category_metrics (date, category, percentage)
  select v_dia, s.category, round(100 * sum(s.amount) / v_total, 2)
    from public.sales s
   where s.deleted_at is null
     and (s.created_at at time zone 'America/Sao_Paulo')::date = v_dia
   group by s.category
  on conflict (date, category) do update
    set percentage = excluded.percentage;

  delete from public.category_metrics cm
   where cm.date = v_dia
     and not exists (
       select 1 from public.sales s
        where s.deleted_at is null
          and (s.created_at at time zone 'America/Sao_Paulo')::date = v_dia
          and s.category = cm.category);

  select count(*) into v_linhas from public.category_metrics where date = v_dia;
  return v_linhas;
end $$;

comment on function public.fn_vendas_metricas_categoria_recalcular(date) is
  'Recalcula a participacao percentual de cada categoria de public.sales no dia informado. Idempotente.';

revoke all on function public.fn_vendas_metricas_categoria_recalcular(date) from public;
revoke all on function public.fn_vendas_metricas_categoria_recalcular(date) from anon;
grant execute on function public.fn_vendas_metricas_categoria_recalcular(date) to authenticated, service_role;

-- ---------------------------------------------------------------------------
-- 9. RPCs da tela
-- ---------------------------------------------------------------------------

-- 9.1 Painel: XP, nivel, meta do dia x realizado, preferencia e placar.
create or replace function public.fn_vendas_desempenho_painel()
returns table (
  salesperson_id uuid,
  nome text,
  total_xp integer,
  nivel integer,
  xp_proximo_nivel integer,
  calls_goal integer,
  emails_goal integer,
  meetings_goal integer,
  linkedin_goal integer,
  whatsapp_goal integer,
  calls_hoje integer,
  emails_hoje integer,
  meetings_hoje integer,
  linkedin_hoje integer,
  whatsapp_hoje integer,
  sound_enabled boolean,
  sound_volume numeric,
  celebration_sound text,
  notification_sound text,
  conquistas integer,
  vendas_ganhas integer,
  vendas_perdidas integer
)
language plpgsql
security definer
set search_path = public, pg_catalog
as $$
declare
  v_sp uuid;
  v_hoje date := (now() at time zone 'America/Sao_Paulo')::date;
begin
  if (select auth.uid()) is null then
    raise exception 'sem sessao' using errcode = '42501';
  end if;
  v_sp := public.fn_vendas_meu_vendedor();
  if v_sp is null then
    return;
  end if;
  perform public.fn_vendas_garantir_conta(v_sp);

  return query
  with atividade as (
    select
      count(*) filter (where a.activity_type = 'call')::integer as calls,
      count(*) filter (where a.activity_type = 'email')::integer as emails,
      count(*) filter (where a.activity_type = 'meeting')::integer as meetings,
      count(*) filter (where a.activity_type = 'linkedin')::integer as linkedin,
      count(*) filter (where a.activity_type = 'whatsapp')::integer as whatsapp
    from public.sales_activities a
    where a.salesperson_id = v_sp
      and a.deleted_at is null
      and (a.created_at at time zone 'America/Sao_Paulo')::date = v_hoje
  )
  select
    v_sp,
    sp.name,
    x.total_xp,
    x.current_level,
    x.xp_to_next_level,
    g.calls_goal, g.emails_goal, g.meetings_goal, g.linkedin_goal, g.whatsapp_goal,
    atv.calls, atv.emails, atv.meetings, atv.linkedin, atv.whatsapp,
    p.sound_enabled, p.sound_volume, p.celebration_sound, p.notification_sound,
    (select count(*)::integer from public.achievements ac where ac.salesperson_id = v_sp),
    (select count(*)::integer from public.deal_outcomes o where o.salesperson_id = v_sp and o.outcome = 'won'),
    (select count(*)::integer from public.deal_outcomes o where o.salesperson_id = v_sp and o.outcome = 'lost')
  from public.salespeople sp
  cross join atividade atv
  left join public.salesperson_xp x on x.salesperson_id = sp.id
  left join public.activity_goals g on g.salesperson_id = sp.id
  left join public.salesperson_preferences p on p.salesperson_id = sp.id
  where sp.id = v_sp;
end $$;

comment on function public.fn_vendas_desempenho_painel() is
  'Painel de desempenho do proprio vendedor: XP, nivel, meta x realizado do dia, preferencia de som e placar.';

revoke all on function public.fn_vendas_desempenho_painel() from public;
revoke all on function public.fn_vendas_desempenho_painel() from anon;
grant execute on function public.fn_vendas_desempenho_painel() to authenticated, service_role;

-- 9.2 Meta de atividade do proprio vendedor.
create or replace function public.fn_vendas_definir_metas_atividade(
  p_calls integer,
  p_emails integer,
  p_meetings integer,
  p_linkedin integer,
  p_whatsapp integer
)
returns void
language plpgsql
security definer
set search_path = public, pg_catalog
as $$
declare
  v_sp uuid;
begin
  if (select auth.uid()) is null then
    raise exception 'sem sessao' using errcode = '42501';
  end if;
  v_sp := public.fn_vendas_meu_vendedor();
  if v_sp is null then
    raise exception 'usuario sem cadastro de vendedor' using errcode = '42501';
  end if;
  if least(p_calls, p_emails, p_meetings, p_linkedin, p_whatsapp) < 0
     or greatest(p_calls, p_emails, p_meetings, p_linkedin, p_whatsapp) > 500 then
    raise exception 'meta diaria fora da faixa permitida (0 a 500)' using errcode = '22023';
  end if;

  insert into public.activity_goals
    (salesperson_id, calls_goal, emails_goal, meetings_goal, linkedin_goal, whatsapp_goal)
  values (v_sp, p_calls, p_emails, p_meetings, p_linkedin, p_whatsapp)
  on conflict (salesperson_id) do update
    set calls_goal = excluded.calls_goal,
        emails_goal = excluded.emails_goal,
        meetings_goal = excluded.meetings_goal,
        linkedin_goal = excluded.linkedin_goal,
        whatsapp_goal = excluded.whatsapp_goal,
        updated_at = now();
end $$;

comment on function public.fn_vendas_definir_metas_atividade(integer, integer, integer, integer, integer) is
  'Define a meta diaria de atividade do proprio vendedor (0 a 500 por canal).';

revoke all on function public.fn_vendas_definir_metas_atividade(integer, integer, integer, integer, integer) from public;
revoke all on function public.fn_vendas_definir_metas_atividade(integer, integer, integer, integer, integer) from anon;
grant execute on function public.fn_vendas_definir_metas_atividade(integer, integer, integer, integer, integer) to authenticated, service_role;

-- 9.3 Preferencia de som do proprio vendedor.
create or replace function public.fn_vendas_definir_preferencias(
  p_sound_enabled boolean,
  p_sound_volume numeric,
  p_celebration_sound text,
  p_notification_sound text
)
returns void
language plpgsql
security definer
set search_path = public, pg_catalog
as $$
declare
  v_sp uuid;
  v_sons text[] := array['default', 'aplauso', 'sino', 'moeda', 'silencioso'];
begin
  if (select auth.uid()) is null then
    raise exception 'sem sessao' using errcode = '42501';
  end if;
  v_sp := public.fn_vendas_meu_vendedor();
  if v_sp is null then
    raise exception 'usuario sem cadastro de vendedor' using errcode = '42501';
  end if;
  if p_sound_volume is null or p_sound_volume < 0 or p_sound_volume > 1 then
    raise exception 'volume deve ficar entre 0 e 1' using errcode = '22023';
  end if;
  if not (coalesce(p_celebration_sound, 'default') = any (v_sons))
     or not (coalesce(p_notification_sound, 'default') = any (v_sons)) then
    raise exception 'som fora da lista permitida' using errcode = '22023';
  end if;

  insert into public.salesperson_preferences
    (salesperson_id, sound_enabled, sound_volume, celebration_sound, notification_sound)
  values (v_sp, coalesce(p_sound_enabled, true), round(p_sound_volume, 2),
          coalesce(p_celebration_sound, 'default'), coalesce(p_notification_sound, 'default'))
  on conflict (salesperson_id) do update
    set sound_enabled = excluded.sound_enabled,
        sound_volume = excluded.sound_volume,
        celebration_sound = excluded.celebration_sound,
        notification_sound = excluded.notification_sound,
        updated_at = now();
end $$;

comment on function public.fn_vendas_definir_preferencias(boolean, numeric, text, text) is
  'Define som e volume de celebracao/notificacao do proprio vendedor.';

revoke all on function public.fn_vendas_definir_preferencias(boolean, numeric, text, text) from public;
revoke all on function public.fn_vendas_definir_preferencias(boolean, numeric, text, text) from anon;
grant execute on function public.fn_vendas_definir_preferencias(boolean, numeric, text, text) to authenticated, service_role;

-- 9.4 Desfecho escrito por pessoa (prevalece sobre o motivo do gatilho).
create or replace function public.fn_vendas_registrar_desfecho(
  p_sale uuid,
  p_outcome text,
  p_reason text,
  p_notes text default null
)
returns void
language plpgsql
security definer
set search_path = public, pg_catalog
as $$
declare
  v_sp uuid;
begin
  if (select auth.uid()) is null then
    raise exception 'sem sessao' using errcode = '42501';
  end if;
  v_sp := public.fn_vendas_meu_vendedor();
  if v_sp is null then
    raise exception 'usuario sem cadastro de vendedor' using errcode = '42501';
  end if;
  if p_outcome not in ('won', 'lost') then
    raise exception 'desfecho deve ser won ou lost' using errcode = '22023';
  end if;
  if coalesce(btrim(p_reason), '') = '' then
    raise exception 'informe o motivo do desfecho' using errcode = '22023';
  end if;
  if not exists (select 1 from public.sales s where s.id = p_sale and s.salesperson_id = v_sp) then
    raise exception 'venda nao encontrada na sua carteira' using errcode = '42501';
  end if;

  insert into public.deal_outcomes (sale_id, salesperson_id, outcome, reason, notes)
  values (p_sale, v_sp, p_outcome, btrim(p_reason), nullif(btrim(coalesce(p_notes, '')), ''))
  on conflict (sale_id) do update
    set outcome = excluded.outcome,
        salesperson_id = excluded.salesperson_id,
        reason = excluded.reason,
        notes = excluded.notes;
end $$;

comment on function public.fn_vendas_registrar_desfecho(uuid, text, text, text) is
  'Registra ou corrige o desfecho de uma venda da propria carteira, com motivo obrigatorio.';

revoke all on function public.fn_vendas_registrar_desfecho(uuid, text, text, text) from public;
revoke all on function public.fn_vendas_registrar_desfecho(uuid, text, text, text) from anon;
grant execute on function public.fn_vendas_registrar_desfecho(uuid, text, text, text) to authenticated, service_role;

-- 9.5 Perguntas e respostas sobre o negocio.
create or replace function public.fn_vendas_registrar_pergunta(p_sale uuid, p_question text)
returns uuid
language plpgsql
security definer
set search_path = public, pg_catalog
as $$
declare
  v_sp uuid;
  v_id uuid;
begin
  if (select auth.uid()) is null then
    raise exception 'sem sessao' using errcode = '42501';
  end if;
  v_sp := public.fn_vendas_meu_vendedor();
  if v_sp is null then
    raise exception 'usuario sem cadastro de vendedor' using errcode = '42501';
  end if;
  if coalesce(btrim(p_question), '') = '' then
    raise exception 'escreva a pergunta' using errcode = '22023';
  end if;
  if length(btrim(p_question)) > 2000 then
    raise exception 'pergunta acima de 2000 caracteres' using errcode = '22023';
  end if;
  if not exists (select 1 from public.sales s where s.id = p_sale and s.salesperson_id = v_sp) then
    raise exception 'venda nao encontrada na sua carteira' using errcode = '42501';
  end if;

  insert into public.deal_chat_history (deal_id, salesperson_id, question)
  values (p_sale, v_sp, btrim(p_question))
  returning id into v_id;
  return v_id;
end $$;

comment on function public.fn_vendas_registrar_pergunta(uuid, text) is
  'Registra uma pergunta sobre venda da propria carteira em deal_chat_history.';

revoke all on function public.fn_vendas_registrar_pergunta(uuid, text) from public;
revoke all on function public.fn_vendas_registrar_pergunta(uuid, text) from anon;
grant execute on function public.fn_vendas_registrar_pergunta(uuid, text) to authenticated, service_role;

create or replace function public.fn_vendas_responder_pergunta(p_id uuid, p_response text)
returns void
language plpgsql
security definer
set search_path = public, pg_catalog
as $$
declare
  v_sp uuid;
begin
  if (select auth.uid()) is null then
    raise exception 'sem sessao' using errcode = '42501';
  end if;
  v_sp := public.fn_vendas_meu_vendedor();
  if v_sp is null then
    raise exception 'usuario sem cadastro de vendedor' using errcode = '42501';
  end if;
  if coalesce(btrim(p_response), '') = '' then
    raise exception 'escreva a resposta' using errcode = '22023';
  end if;

  update public.deal_chat_history h
     set response = btrim(p_response)
   where h.id = p_id
     and (h.salesperson_id = v_sp
          or exists (select 1 from public.sales s where s.id = h.deal_id and s.salesperson_id = v_sp));
  if not found then
    raise exception 'pergunta nao encontrada na sua carteira' using errcode = '42501';
  end if;
end $$;

comment on function public.fn_vendas_responder_pergunta(uuid, text) is
  'Preenche a resposta de uma pergunta de deal_chat_history da propria carteira.';

revoke all on function public.fn_vendas_responder_pergunta(uuid, text) from public;
revoke all on function public.fn_vendas_responder_pergunta(uuid, text) from anon;
grant execute on function public.fn_vendas_responder_pergunta(uuid, text) to authenticated, service_role;

-- ---------------------------------------------------------------------------
-- 10. Backfill do que ja existe (medido em 09/12/2026: 12 vendedores,
--     5 atividades, 2 conquistas, 0 vendas). Idempotente.
-- ---------------------------------------------------------------------------
do $$
declare
  r record;
  v_dia date;
begin
  for r in select sp.id from public.salespeople sp loop
    perform public.fn_vendas_garantir_conta(r.id);
  end loop;

  for r in
    select a.id, a.salesperson_id, a.activity_type
      from public.sales_activities a
     where a.salesperson_id is not null and a.deleted_at is null
  loop
    perform public.fn_xp_conceder(
      r.salesperson_id,
      case r.activity_type
        when 'meeting' then 15 when 'call' then 5
        when 'linkedin' then 3 when 'whatsapp' then 3
        when 'email' then 2 else 1
      end,
      'atividade', r.id::text, 'Atividade: ' || r.activity_type::text);
  end loop;

  for r in select ac.id, ac.salesperson_id, ac.achievement_type from public.achievements ac loop
    perform public.fn_xp_conceder(
      r.salesperson_id, 25, 'conquista', r.id::text,
      'Conquista: ' || coalesce(r.achievement_type, 'daily_goal'));
  end loop;

  insert into public.deal_stage_history (sale_id, stage, entered_at)
  select s.id, s.status, coalesce(s.created_at, now())
    from public.sales s
   where s.deleted_at is null
     and not exists (select 1 from public.deal_stage_history h where h.sale_id = s.id);

  for r in
    select s.id, s.salesperson_id, s.status, s.amount, s.client_name, s.delete_reason
      from public.sales s
     where s.deleted_at is null and s.status in ('completed', 'cancelled')
  loop
    insert into public.deal_outcomes (sale_id, salesperson_id, outcome, reason)
    values (
      r.id, r.salesperson_id,
      case when r.status = 'completed' then 'won' else 'lost' end,
      coalesce(nullif(btrim(r.delete_reason), ''),
               case when r.status = 'completed' then 'venda concluida' else 'nao informado' end))
    on conflict (sale_id) do nothing;
    if r.status = 'completed' and r.salesperson_id is not null then
      perform public.fn_xp_conceder(
        r.salesperson_id,
        greatest(10, least(500, floor(coalesce(r.amount, 0) / 100)::integer)),
        'venda', r.id::text, 'Venda concluida: ' || coalesce(r.client_name, 'cliente'));
    end if;
  end loop;

  for v_dia in
    select distinct (s.created_at at time zone 'America/Sao_Paulo')::date
      from public.sales s
     where s.deleted_at is null
       and s.created_at >= now() - interval '180 days'
  loop
    perform public.fn_vendas_metricas_categoria_recalcular(v_dia);
  end loop;
end $$;

-- ---------------------------------------------------------------------------
-- 11. Recalculo diario da participacao por categoria.
--     03:22 escolhido por estar livre: nenhum dos 47 jobs de producao usa o
--     minuto 22 (os vizinhos sao 15 3, 30 3, 0 4 e 37 4).
-- ---------------------------------------------------------------------------
do $$
begin
  if exists (select 1 from pg_extension where extname = 'pg_cron') then
    perform cron.unschedule('vendas-metricas-categoria-diario')
      where exists (select 1 from cron.job where jobname = 'vendas-metricas-categoria-diario');
    perform cron.schedule(
      'vendas-metricas-categoria-diario',
      '22 3 * * *',
      $CRON$ SELECT public.fn_vendas_metricas_categoria_recalcular(((now() AT TIME ZONE 'America/Sao_Paulo')::date - 1)); $CRON$
    );
  end if;
end $$;

comment on table public.salesperson_xp is 'XP acumulado e nivel do vendedor. Escrita so por public.fn_xp_conceder.';
comment on table public.xp_history is 'Extrato de XP do vendedor, uma linha por origem (venda, atividade, conquista).';
comment on table public.activity_goals is 'Meta diaria de atividade por canal; os canais sao os valores do enum activity_type.';
comment on table public.salesperson_preferences is 'Som e volume de celebracao/notificacao do vendedor.';
comment on table public.category_metrics is 'Participacao percentual de cada categoria de public.sales por dia.';
comment on table public.deal_stage_history is 'Trilha de estagio da venda: uma linha por status, com entrada e saida.';
comment on table public.deal_outcomes is 'Desfecho da venda (won/lost) com motivo. Uma linha por venda.';
comment on table public.deal_chat_history is 'Perguntas e respostas registradas sobre a venda.';
