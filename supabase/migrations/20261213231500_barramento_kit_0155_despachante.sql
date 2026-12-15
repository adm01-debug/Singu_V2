-- =============================================================================
-- Barramento do Singu: kit de eventos 0.15.5 + despachante agendado + rota do Finance
--
-- Por que existe (medido em produção, pgxfvjmuubtbowutlide, 13/12/2026, só SELECT):
--   * a fila do kit existe desde 20261207015200 (kit 0.4.0), mas nenhum cron chama
--     a edge `eventos-despachante` (`cron.job` com 'eventos-despachante' = 0) e
--     `evento_destinos` tem 0 linhas. O Singu publica e ninguém entrega.
--   * o registro de contratos do kit (contratos/registro.json, 0.15.5) diz que o
--     Singu é dono de `fornecedor.chave_pix.validada` (destino Finance) e
--     `fornecedor.chave_pix.bloqueada` (destinos Finance e Supply). O produtor já
--     existe (20261207015300_chave_pix_fornecedor).
--
-- O que faz, em ordem:
--   0. Abre espaço para o kit: o painel (20261209123000) criou
--      eventos_reenfileirar(uuid, text) RETURNS text; o kit 0.15.5 traz
--      eventos_reenfileirar(uuid, text DEFAULT NULL) RETURNS int. Mesmos argumentos
--      e retorno diferente: o CREATE OR REPLACE do kit falharia. A função do painel
--      sai e volta, igual, como eventos_painel_reenfileirar (item 3).
--   1. Cópia literal do modelo do kit 0.15.5 (supabase/promo-tarefas/
--      promo_eventos_modelo.sql, travada por .promo-tarefas.lock). Idempotente e
--      escrita para reaplicação sobre a 0.4.0: chave de negócio obrigatória,
--      status 'erro', tabela evento_publicacao_falha, view evento_fila_saude e os
--      RPCs de volta (reenfileirar, reprocessar entrada, reenviar janela).
--   2. Ajuste do Singu: policy só para service_role nas 5 tabelas (o gate
--      scripts/migration/verify/rls-coverage.sql exige policy em todo public.*).
--   3. Painel: conta 'erro' como "ainda por entregar" e aceita o filtro 'erro'.
--      Sem isso a entrega que falhou uma vez sumia da tela.
--   4. Rota do Finance para os dois tipos de chave PIX. A rota do Supply NÃO entra:
--      a edge `eventos-inbox` do Supply só trata `pagamento.efetuado` e recusaria o
--      evento, que morreria na 7ª tentativa.
--   5. Cron `singu-eventos-despachante-1min`, no padrão do Singu (URL fixa, segredo
--      `singu_cron_secret` do Vault em x-cron-secret). Só chama a edge quando há
--      entrega vencida, então não gasta 1.440 chamadas por dia à toa.
--
-- Mudança de comportamento do kit 0.15.5 que o Singu herda: sem destino ativo que
-- assine o tipo, eventos_publicar NÃO grava na outbox; registra a tentativa em
-- evento_publicacao_falha (motivo 'sem_destino') e devolve null. Vale para
-- empresa.*, contato.* e responsavel.alterado (20261209190000), que ainda não têm
-- destino. outbox tem 0 linhas em produção: nada guardado se perde.
--
-- Segredos (só os NOMES; o valor é do dono, nunca no banco):
--   * edge eventos-despachante: PROMO_EVENTOS_CRON_SECRET = o mesmo valor do Vault
--     `singu_cron_secret`; PROMO_EVENTOS_FINANCE = um segredo novo, que o Finance
--     também acrescenta em PROMO_EVENTOS_WEBHOOK_SECRETS (separado por vírgula).
--   Sem PROMO_EVENTOS_CRON_SECRET a edge responde 500 e nada sai da fila; sem
--   PROMO_EVENTOS_FINANCE a entrega falha com `sem_segredo:PROMO_EVENTOS_FINANCE`,
--   vira 'morto' na 7ª tentativa e volta com eventos_painel_reenfileirar.
--
-- ESTADO: NÃO APLICADA. DDL em produção é do dono (AGENTS.md, Fluxo Git regra 8).
-- Idempotente: aplicada 2× seguidas em Postgres 16 descartável sem erro.
-- Reversão: ver -- DOWN MIGRATION no fim.
-- =============================================================================

-- -----------------------------------------------------------------------------
-- 0. A função do painel com o nome que o kit passa a usar sai (volta no item 3).
--
-- O guarda compara pela assinatura de TIPOS (uuid, text), não pelos nomes dos
-- parâmetros: `pg_get_function_identity_arguments` ignora os nomes e devolve
-- 'uuid, text', então a comparação anterior com 'p_evento_id uuid, p_destino text'
-- nunca casava e o DROP não acontecia. Como 20261209123000 roda antes e cria a
-- versão RETURNS text, o CREATE OR REPLACE da linha seguinte falhava com
-- "cannot change return type of existing function" e abortava a transação das
-- migrations pendentes. Com o DROP efetivo, a troca text -> int passa.
-- -----------------------------------------------------------------------------
DO $$
BEGIN
  IF EXISTS (
    SELECT 1 FROM pg_catalog.pg_proc p JOIN pg_catalog.pg_namespace n ON n.oid = p.pronamespace
     WHERE n.nspname = 'public' AND p.proname = 'eventos_reenfileirar'
       AND p.oid = to_regprocedure('public.eventos_reenfileirar(uuid, text)')
       AND p.prorettype = 'text'::regtype
  ) THEN
    DROP FUNCTION public.eventos_reenfileirar(uuid, text);
  END IF;
END $$;

-- ===== INÍCIO DA CÓPIA DO KIT (0.15.5, Promo_Tarefas_Integra-o_Sistemas@3c51599) =====
-- =============================================================================
-- promo-tarefas — kit de EVENTOS, migration-MODELO (RB-004 · Parte 7 §3)
--
-- Fila de saída (outbox) + entrega assinada por destino + caixa de entrada (inbox),
-- a partir do que já funciona: Champions `webhook_outbox` (claim com SKIP LOCKED,
-- backoff exponencial, dead após N tentativas), Supply `process-outbox` (lease para
-- execução sobreposta do cron) e Design `dequeue_integration_events` (fila por destino).
--
-- Legado ensina (N1 resumo item 2): 21 chamadas Bitrix → n8n sem credencial e os
-- webhooks de pagamento do n8n sem senha. Aqui TODA entrega sai assinada (HMAC) e
-- todo recebedor recusa evento sem assinatura válida.
--
-- Cada sistema copia este arquivo para `supabase/migrations/<versão>_promo_eventos.sql`
-- na PR de adoção. Não é aplicado daqui: este repositório não tem banco.
--
-- Envelope único (o que vai no corpo do POST):
--   { "evento_id": uuid, "tipo": "pagamento.solicitado", "versao": 1,
--     "origem": "supply", "ocorrido_em": iso,
--     "ids": { "supply_pedido_compra_id": "...", "champions_pedido_id": "..." },  -- Parte 2.5
--     "dados": { ... } }
-- =============================================================================

-- -----------------------------------------------------------------------------
-- 1. Destinos (quem assina quais tipos). O SEGREDO nunca fica no banco: só o
--    NOME da variável de ambiente da edge que guarda o segredo daquele destino.
-- -----------------------------------------------------------------------------
create table if not exists public.evento_destinos (
  nome          text primary key,                     -- ex.: 'finance.tarefas'
  url           text not null check (url ~ '^https?://'),
  tipos         text[] not null default '{}',         -- tipos assinados; '*' = todos
  -- só variáveis com o prefixo do kit (a edge recusa ler qualquer outra)
  segredo_env   text not null check (segredo_env ~ '^PROMO_EVENTOS_[A-Z0-9_]+$'),
  -- NOME da chave dentro daquele segredo. O segredo pode guardar várias
  -- ({"ativa":"...","proxima":"..."}): o destino confere com todas e o
  -- despachante assina com esta. Rotação = trocar o nome aqui, sem apagão.
  nome_chave    text not null default 'ativa' check (nome_chave ~ '^[a-z][a-z0-9_]*$'),
  ativo         boolean not null default true,
  max_tentativas int not null default 7 check (max_tentativas between 1 and 20),
  criado_em     timestamptz not null default now()
);
-- Reaplicação em banco que já tinha a tabela (o create acima não mexe nela).
alter table public.evento_destinos add column if not exists nome_chave text not null default 'ativa';
-- E016: 7 tentativas (1, 2, 4, 8, 16, 32 min) e a 7a falha mata a entrega. Linha
-- que ja existe mantem o valor dela: so o padrao de destino novo muda.
alter table public.evento_destinos alter column max_tentativas set default 7;

-- -----------------------------------------------------------------------------
-- 2. Outbox: o evento nasce na MESMA transação do fato (um INSERT, barato).
-- -----------------------------------------------------------------------------
create table if not exists public.outbox (
  evento_id    uuid primary key default gen_random_uuid(),
  tipo         text not null check (tipo ~ '^[a-z0-9_]+(\.[a-z0-9_]+)+$'),
  versao       int not null default 1,
  origem       text not null,
  ocorrido_em  timestamptz not null default now(),
  ids          jsonb not null default '{}'::jsonb check (jsonb_typeof(ids) = 'object'),
  dados        jsonb not null default '{}'::jsonb check (jsonb_typeof(dados) = 'object'),
  -- Idempotência na ORIGEM (E015): a chave de NEGÓCIO do fato, OBRIGATÓRIA. O mesmo
  -- fato publicado 2× (gatilho que roda de novo, botão clicado 2×) vira um evento
  -- só; ciclo, remessa e tentativa de pagamento sempre geram chave NOVA, senão a
  -- idempotência apaga fato novo (arte reprovada que volta, pedido em 3 remessas,
  -- pagamento estornado e refeito). Formatos por tipo: campo `chave_negocio` de
  -- contratos/registro.json e edge/_shared/promo-tarefas/chaveNegocio.ts
  --   venda:{id} | os:{id}:v{ciclo} | pedido:{id}:remessa:{remessa_id}
  --   compra:{oc}:parcela:{k}:pagamento:{pagamento_id}
  chave_unica  text not null
);
create index if not exists outbox_tipo_idx on public.outbox (tipo, ocorrido_em);
-- Única por TIPO, não global: dois tipos podem usar a mesma chave sem se atropelar
-- (e 'venda:4471' do Champions não colide com 'venda:4471' de outro domínio).
-- Reaplicação em banco que já tinha a tabela com o unique global:
alter table public.outbox drop constraint if exists outbox_chave_unica_key;
create unique index if not exists outbox_tipo_chave_idx
  on public.outbox (tipo, chave_unica) where chave_unica is not null;
-- `set not null` só onde não há linha antiga sem chave: assim a reaplicação não
-- quebra num banco com histórico (lá a chave segue opcional até o backfill).
do $$ begin
  if not exists (select 1 from public.outbox where chave_unica is null) then
    alter table public.outbox alter column chave_unica set not null;
  end if;
end $$;

-- Uma linha por (evento, destino): um destino fora do ar não segura os outros.
create table if not exists public.outbox_entregas (
  evento_id            uuid not null references public.outbox(evento_id),
  destino              text not null references public.evento_destinos(nome),
  -- 'pendente' nunca saiu | 'enviando' reservada | 'erro' falhou e espera a vez
  -- | 'entregue' | 'morto' acabaram as tentativas (fila morta, so sai por RPC)
  status               text not null default 'pendente'
                       check (status in ('pendente', 'enviando', 'erro', 'entregue', 'morto')),
  tentativas           int not null default 0,
  proxima_tentativa_em timestamptz not null default now(),
  reservado_em         timestamptz,
  ultimo_erro          text,
  entregue_em          timestamptz,
  primary key (evento_id, destino)
);
-- Reaplicação: a trava de status antiga não conhecia 'erro'.
do $$ begin
  if exists (select 1 from pg_constraint
              where conrelid = 'public.outbox_entregas'::regclass
                and conname = 'outbox_entregas_status_check'
                and pg_get_constraintdef(oid) not like '%''erro''%') then
    alter table public.outbox_entregas drop constraint outbox_entregas_status_check;
    alter table public.outbox_entregas add constraint outbox_entregas_status_check
      check (status in ('pendente', 'enviando', 'erro', 'entregue', 'morto'));
  end if;
end $$;
-- O índice da vez passa a cobrir 'erro' (o `if not exists` não corrige o antigo).
drop index if exists public.outbox_entregas_vez_idx;
create index if not exists outbox_entregas_vez_idx on public.outbox_entregas (proxima_tentativa_em)
  where status in ('pendente', 'enviando', 'erro');

-- -----------------------------------------------------------------------------
-- 3. Inbox genérica do recebedor (o inbox de tarefas tem a sua: tarefa_inbox).
--    Cada sistema liga o que fazer com cada tipo por gatilho nesta tabela.
-- -----------------------------------------------------------------------------
create table if not exists public.evento_inbox (
  evento_id    uuid primary key,                      -- trava contra duplicata
  tipo         text not null,
  origem       text,
  ocorrido_em  timestamptz,
  ids          jsonb not null default '{}'::jsonb,
  dados        jsonb not null default '{}'::jsonb,
  recebido_em  timestamptz not null default now(),
  processado_em timestamptz
);
create index if not exists evento_inbox_tipo_idx on public.evento_inbox (tipo, recebido_em);

-- -----------------------------------------------------------------------------
-- 3.1 Publicação que não virou entrega (E016). Publicar um tipo que NENHUM
--     destino ativo assina era indistinguível de sucesso: 1 linha na outbox, 0
--     entregas, erro nenhum, e o evento ficava lá para sempre. Agora a tentativa
--     fica registrada aqui e a view evento_fila_saude a mostra.
-- -----------------------------------------------------------------------------
create table if not exists public.evento_publicacao_falha (
  id             bigserial primary key,
  evento_id      uuid,                                -- null: nem chegou à outbox
  tipo           text not null,
  chave_negocio  text,
  origem         text,
  motivo         text not null,                       -- 'sem_destino'
  criado_em      timestamptz not null default now()
);
create index if not exists evento_publicacao_falha_vez_idx
  on public.evento_publicacao_falha (criado_em desc);

-- -----------------------------------------------------------------------------
-- 4. Funções
-- -----------------------------------------------------------------------------
-- Publicar: chamada pelos gatilhos/funções do sistema de origem. Devolve o
-- evento_id (o existente, se a chave_unica já foi publicada).
--
-- p_versao (0.15.0): versao do CONTRATO do evento (contratos/registro.json), que
-- vai em outbox.versao e no envelope. Padrao 1, entao quem ja chama com 5
-- argumentos (posicionais ou nomeados) segue igual. A assinatura antiga de 5
-- argumentos sai antes do create: com as duas no banco, toda chamada de 5
-- argumentos ficaria ambigua. Reaplicavel: na 2a vez o drop nao acha nada.
drop function if exists public.eventos_publicar(text, text, jsonb, jsonb, text);
create or replace function public.eventos_publicar(
  p_tipo text,
  p_origem text,
  p_dados jsonb default '{}'::jsonb,
  p_ids jsonb default '{}'::jsonb,
  p_chave_unica text default null,
  p_versao int default 1
)
returns uuid
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_id uuid;
  v_chave text := nullif(btrim(coalesce(p_chave_unica, '')), '');
begin
  -- Sem chave de negócio não há idempotência: publicar assim é o caminho do
  -- pagamento em dobro. Recusar é mais barato que descobrir depois.
  if v_chave is null then
    raise exception 'chave_negocio_obrigatoria: %', p_tipo using errcode = '22023';
  end if;
  if p_versao is null or p_versao < 1 then
    raise exception 'versao_invalida: % v%', p_tipo, p_versao using errcode = '22023';
  end if;

  -- Sem destino ativo que assine o tipo não há o que entregar: registrar a
  -- tentativa e sair SEM gravar na outbox (era aqui que o evento se perdia em
  -- silêncio). Devolve null; o motivo fica em evento_publicacao_falha e aparece
  -- na coluna `sem_destino` de evento_fila_saude.
  if not exists (
    select 1 from public.evento_destinos d
     where d.ativo and (p_tipo = any (d.tipos) or '*' = any (d.tipos))
  ) then
    insert into public.evento_publicacao_falha (tipo, chave_negocio, origem, motivo)
    values (p_tipo, v_chave, p_origem, 'sem_destino');
    raise warning 'sem_destino_ativo: %', p_tipo;
    return null;
  end if;

  insert into public.outbox (tipo, versao, origem, dados, ids, chave_unica)
  values (p_tipo, p_versao, p_origem, coalesce(p_dados, '{}'::jsonb), coalesce(p_ids, '{}'::jsonb), v_chave)
  on conflict (tipo, chave_unica) where chave_unica is not null do nothing
  returning evento_id into v_id;

  if v_id is null then
    select o.evento_id into v_id from public.outbox o
      where o.tipo = p_tipo and o.chave_unica = v_chave;
    return v_id;                                       -- já publicado: nada novo a entregar
  end if;

  insert into public.outbox_entregas (evento_id, destino)
  select v_id, d.nome
    from public.evento_destinos d
   where d.ativo and (p_tipo = any (d.tipos) or '*' = any (d.tipos));
  return v_id;
end;
$$;
revoke all on function public.eventos_publicar(text, text, jsonb, jsonb, text, int) from public, anon, authenticated;
grant execute on function public.eventos_publicar(text, text, jsonb, jsonb, text, int) to service_role;

-- Reservar um lote para o despachante. SKIP LOCKED: dois despachantes ao mesmo
-- tempo nunca pegam a mesma entrega; reserva parada há 5 min (despachante caiu)
-- volta para a fila.
create or replace function public.eventos_reservar_lote(p_limite int default 25)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  v jsonb;
begin
  with vez as (
    select e.evento_id, e.destino
      from public.outbox_entregas e
      join public.evento_destinos d on d.nome = e.destino and d.ativo
     where (e.status in ('pendente', 'erro') and e.proxima_tentativa_em <= now())
        or (e.status = 'enviando' and e.reservado_em < now() - interval '5 minutes')
     order by e.proxima_tentativa_em
     limit greatest(coalesce(p_limite, 25), 1)
       for update of e skip locked
  ), reservadas as (
    update public.outbox_entregas e
       set status = 'enviando', tentativas = e.tentativas + 1, reservado_em = now()
      from vez
     where e.evento_id = vez.evento_id and e.destino = vez.destino
    returning e.evento_id, e.destino, e.tentativas
  )
  select coalesce(jsonb_agg(jsonb_build_object(
           'evento_id', r.evento_id,
           'destino', r.destino,
           'tentativas', r.tentativas,
           'url', d.url,
           'segredo_env', d.segredo_env,
           'nome_chave', d.nome_chave,
           'envelope', jsonb_build_object(
             'evento_id', o.evento_id, 'tipo', o.tipo, 'versao', o.versao, 'origem', o.origem,
             'ocorrido_em', o.ocorrido_em, 'ids', o.ids, 'dados', o.dados)
         ) order by o.ocorrido_em), '[]'::jsonb)
    into v
    from reservadas r
    join public.outbox o on o.evento_id = r.evento_id
    join public.evento_destinos d on d.nome = r.destino;
  return v;
end;
$$;
revoke all on function public.eventos_reservar_lote(int) from public, anon, authenticated;
grant execute on function public.eventos_reservar_lote(int) to service_role;

-- Desfecho de uma entrega: 'entregue'; 'erro' com espera crescente de 1, 2, 4, 8,
-- 16 e 32 min (teto 32); ou 'morto' quando acabam as tentativas do destino (7 por
-- padrão, ou seja a 7ª falha mata). Linha morta só volta por eventos_reenfileirar.
-- `p_erro` guarda o corpo da resposta do destino, truncado: sem ele o motivo da
-- fila parada ficava só no log da edge, que ninguém lê.
create or replace function public.eventos_finalizar(
  p_evento_id uuid,
  p_destino text,
  p_ok boolean,
  p_erro text default null
)
returns text
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_status text;
begin
  update public.outbox_entregas e
     set status = case when p_ok then 'entregue'
                       when e.tentativas >= d.max_tentativas then 'morto'
                       else 'erro' end,
         entregue_em = case when p_ok then now() else e.entregue_em end,
         ultimo_erro = case when p_ok then null else left(coalesce(p_erro, 'desconhecido'), 1000) end,
         proxima_tentativa_em = case when p_ok or e.tentativas >= d.max_tentativas then e.proxima_tentativa_em
                                     else now() + least(power(2, greatest(e.tentativas, 1) - 1)::int, 32) * interval '1 minute' end,
         reservado_em = null
    from public.evento_destinos d
   where d.nome = e.destino and e.evento_id = p_evento_id and e.destino = p_destino
     and e.status = 'enviando'                         -- só quem reservou finaliza
  returning e.status into v_status;
  return v_status;                                     -- null = não estava reservada
end;
$$;
revoke all on function public.eventos_finalizar(uuid, text, boolean, text) from public, anon, authenticated;
grant execute on function public.eventos_finalizar(uuid, text, boolean, text) to service_role;

-- Receber (edge `eventos-inbox`, depois de conferir a assinatura): true = novo,
-- false = repetido (responde 200 e não faz nada).
create or replace function public.eventos_receber(
  p_evento_id uuid,
  p_tipo text,
  p_origem text,
  p_ocorrido_em timestamptz,
  p_ids jsonb,
  p_dados jsonb
)
returns boolean
language plpgsql
security definer
set search_path = ''
as $$
begin
  insert into public.evento_inbox (evento_id, tipo, origem, ocorrido_em, ids, dados)
  values (p_evento_id, p_tipo, p_origem, p_ocorrido_em, coalesce(p_ids, '{}'::jsonb), coalesce(p_dados, '{}'::jsonb))
  on conflict (evento_id) do nothing;
  return found;
end;
$$;
revoke all on function public.eventos_receber(uuid, text, text, timestamptz, jsonb, jsonb) from public, anon, authenticated;
grant execute on function public.eventos_receber(uuid, text, text, timestamptz, jsonb, jsonb) to service_role;

-- -----------------------------------------------------------------------------
-- 4.1 Caminho de volta (E016). Fila morta sem caminho de volta é dado perdido:
--     estes três RPCs são o que o operador chama, sem UPDATE à mão em produção.
-- -----------------------------------------------------------------------------
-- Linha morta (ou com erro) volta para a fila com as tentativas zeradas. Sem
-- p_destino, vale para todos os destinos daquele evento. Devolve quantas voltaram.
create or replace function public.eventos_reenfileirar(
  p_evento_id uuid,
  p_destino text default null
)
returns int
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_n int;
begin
  update public.outbox_entregas e
     set status = 'pendente',
         tentativas = 0,
         proxima_tentativa_em = now(),
         reservado_em = null
   where e.evento_id = p_evento_id
     and (p_destino is null or e.destino = p_destino)
     and e.status in ('erro', 'morto');
  get diagnostics v_n = row_count;
  return v_n;
end;
$$;
revoke all on function public.eventos_reenfileirar(uuid, text) from public, anon, authenticated;
grant execute on function public.eventos_reenfileirar(uuid, text) to service_role;

-- Evento já recebido volta a ser processado pelo gatilho da inbox (correção de
-- regra, bug no processador). Não re-recebe nada: só limpa o processado_em.
create or replace function public.eventos_reprocessar_entrada(p_evento_id uuid)
returns boolean
language plpgsql
security definer
set search_path = ''
as $$
begin
  update public.evento_inbox i set processado_em = null
   where i.evento_id = p_evento_id and i.processado_em is not null;
  return found;
end;
$$;
revoke all on function public.eventos_reprocessar_entrada(uuid) from public, anon, authenticated;
grant execute on function public.eventos_reprocessar_entrada(uuid) to service_role;

-- Banco do destino restaurado de um dump perde o que já havia recebido, e para a
-- origem aquelas entregas estão 'entregue': nada reenvia. Este RPC devolve para a
-- fila as entregas de uma JANELA de tempo. O destino não duplica nada: a inbox de
-- lá deduplica por evento_id. Passo escrito em infra/bancos.md.
create or replace function public.eventos_reenviar_janela(
  p_destino text,
  p_de timestamptz,
  p_ate timestamptz
)
returns int
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_n int;
begin
  if p_destino is null or p_de is null or p_ate is null or p_de > p_ate then
    raise exception 'janela_invalida' using errcode = '22023';
  end if;
  update public.outbox_entregas e
     set status = 'pendente',
         tentativas = 0,
         proxima_tentativa_em = now(),
         reservado_em = null,
         entregue_em = null,
         ultimo_erro = 'reenvio_janela'
   where e.destino = p_destino
     and e.status = 'entregue'
     and e.entregue_em >= p_de and e.entregue_em <= p_ate;
  get diagnostics v_n = row_count;
  return v_n;
end;
$$;
revoke all on function public.eventos_reenviar_janela(text, timestamptz, timestamptz) from public, anon, authenticated;
grant execute on function public.eventos_reenviar_janela(text, timestamptz, timestamptz) to service_role;

-- -----------------------------------------------------------------------------
-- 4.2 Saúde da fila (E016): uma linha por destino. `sem_destino` é o total de
--     publicações que não tinham destino ativo — essas não têm destino por
--     definição, então o número repete em todas as linhas de propósito.
--     `idade_minutos` é a idade da mensagem mais velha ainda por entregar.
-- -----------------------------------------------------------------------------
create or replace view public.evento_fila_saude as
select d.nome                                                           as destino,
       d.ativo,
       count(*) filter (where e.status = 'pendente')                    as pendentes,
       count(*) filter (where e.status in ('erro', 'enviando') and e.ultimo_erro is not null) as com_erro,
       count(*) filter (where e.status = 'morto')                       as mortos,
       (select count(*) from public.evento_publicacao_falha f where f.motivo = 'sem_destino') as sem_destino,
       coalesce(round(extract(epoch from (now() - min(o.ocorrido_em)
         filter (where e.status in ('pendente', 'erro', 'enviando')))) / 60.0, 2), 0) as idade_minutos
  from public.evento_destinos d
  left join public.outbox_entregas e on e.destino = d.nome
  left join public.outbox o on o.evento_id = e.evento_id
 group by d.nome, d.ativo;
revoke all on public.evento_fila_saude from public, anon, authenticated;
grant select on public.evento_fila_saude to service_role;

-- -----------------------------------------------------------------------------
-- 5. GRANT + RLS + policy: só service_role (edges e gatilhos). O app não lê nem
--    escreve a fila; painel de saúde da fila, se vier, entra com o promo-acessos.
-- -----------------------------------------------------------------------------
alter table public.evento_destinos enable row level security;
alter table public.outbox          enable row level security;
alter table public.outbox_entregas enable row level security;
alter table public.evento_inbox    enable row level security;
alter table public.evento_publicacao_falha enable row level security;
revoke all on public.evento_destinos, public.outbox, public.outbox_entregas, public.evento_inbox,
  public.evento_publicacao_falha from anon, authenticated;
revoke all on sequence public.evento_publicacao_falha_id_seq from anon, authenticated;
grant all on public.evento_destinos, public.outbox, public.outbox_entregas, public.evento_inbox,
  public.evento_publicacao_falha to service_role;
grant usage on sequence public.evento_publicacao_falha_id_seq to service_role;
-- Sem policy para anon/authenticated = nenhuma linha (deny por padrão); service_role ignora RLS.
-- ===== FIM DA CÓPIA DO KIT =====

-- -----------------------------------------------------------------------------
-- 2. Ajuste do Singu: policy explícita só para service_role (o app não lê nem
--    escreve a fila). Agora são 5 tabelas: entra evento_publicacao_falha.
-- -----------------------------------------------------------------------------
DO $$
DECLARE
  t text;
BEGIN
  FOREACH t IN ARRAY ARRAY['evento_destinos', 'outbox', 'outbox_entregas', 'evento_inbox',
                           'evento_publicacao_falha'] LOOP
    EXECUTE format('DROP POLICY IF EXISTS %I ON public.%I', t || '_service_role', t);
    EXECUTE format('CREATE POLICY %I ON public.%I FOR ALL TO service_role USING (true) WITH CHECK (true)',
                   t || '_service_role', t);
  END LOOP;
END $$;

-- -----------------------------------------------------------------------------
-- 3. Painel (20261209123000) no kit 0.15.5. Só muda o que o status 'erro' pede;
--    o resto do corpo é o mesmo da 20261209123000.
-- -----------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION public.eventos_painel_resumo()
RETURNS jsonb
LANGUAGE plpgsql
STABLE
SECURITY DEFINER
SET search_path = ''
AS $fn$
DECLARE
  v jsonb;
BEGIN
  IF NOT public.has_role_interno(auth.uid(), 'admin'::public.app_role) THEN
    RAISE EXCEPTION 'barramento: somente admin' USING ERRCODE = '42501';
  END IF;

  SELECT jsonb_build_object(
    'destinos_total',     (SELECT count(*) FROM public.evento_destinos),
    'destinos_ativos',    (SELECT count(*) FROM public.evento_destinos WHERE ativo),
    'eventos_total',      (SELECT count(*) FROM public.outbox),
    -- 'erro' = falhou e espera a próxima tentativa: para o operador, ainda pendente.
    'saida_pendente',     (SELECT count(*) FROM public.outbox_entregas WHERE status IN ('pendente', 'erro')),
    'saida_enviando',     (SELECT count(*) FROM public.outbox_entregas WHERE status = 'enviando'),
    'saida_entregue',     (SELECT count(*) FROM public.outbox_entregas WHERE status = 'entregue'),
    'saida_morta',        (SELECT count(*) FROM public.outbox_entregas WHERE status = 'morto'),
    -- Idade da entrega vencida mais velha: é o sinal de "o despachante parou".
    'atraso_minutos',     (SELECT COALESCE(
                             round(max(extract(epoch FROM (now() - e.proxima_tentativa_em)) / 60)::numeric, 1), 0)
                             FROM public.outbox_entregas e
                            WHERE e.status IN ('pendente', 'erro', 'enviando')
                              AND e.proxima_tentativa_em <= now()),
    'ultima_entrega_em',  (SELECT max(entregue_em) FROM public.outbox_entregas),
    'entrada_total',      (SELECT count(*) FROM public.evento_inbox),
    'entrada_processada', (SELECT count(*) FROM public.evento_inbox WHERE processado_em IS NOT NULL),
    'entrada_pendente',   (SELECT count(*) FROM public.evento_inbox WHERE processado_em IS NULL),
    'medido_em',          now()
  ) INTO v;
  RETURN v;
END
$fn$;

CREATE OR REPLACE FUNCTION public.eventos_painel_destinos()
RETURNS TABLE (
  nome text, url text, tipos text[], segredo_env text, ativo boolean,
  max_tentativas integer, criado_em timestamptz,
  pendentes bigint, entregues bigint, mortos bigint, ultima_entrega_em timestamptz,
  ultimo_erro text
)
LANGUAGE plpgsql
STABLE
SECURITY DEFINER
SET search_path = ''
AS $fn$
BEGIN
  IF NOT public.has_role_interno(auth.uid(), 'admin'::public.app_role) THEN
    RAISE EXCEPTION 'barramento: somente admin' USING ERRCODE = '42501';
  END IF;

  RETURN QUERY
  SELECT d.nome, d.url, d.tipos, d.segredo_env, d.ativo, d.max_tentativas, d.criado_em,
         COALESCE(f.pendentes, 0), COALESCE(f.entregues, 0), COALESCE(f.mortos, 0),
         f.ultima_entrega_em, f.ultimo_erro
    FROM public.evento_destinos d
    LEFT JOIN (
      SELECT e.destino,
             count(*) FILTER (WHERE e.status IN ('pendente', 'erro', 'enviando')) AS pendentes,
             count(*) FILTER (WHERE e.status = 'entregue')                         AS entregues,
             count(*) FILTER (WHERE e.status = 'morto')                            AS mortos,
             max(e.entregue_em)                                                    AS ultima_entrega_em,
             (ARRAY_AGG(e.ultimo_erro ORDER BY e.reservado_em DESC NULLS LAST)
                FILTER (WHERE e.ultimo_erro IS NOT NULL))[1]                       AS ultimo_erro
        FROM public.outbox_entregas e
       GROUP BY e.destino
    ) f ON f.destino = d.nome
   ORDER BY d.nome;
END
$fn$;

CREATE OR REPLACE FUNCTION public.eventos_painel_fila(
  p_status text DEFAULT NULL,
  p_limite integer DEFAULT 100
)
RETURNS TABLE (
  evento_id uuid, destino text, status text, tentativas integer,
  proxima_tentativa_em timestamptz, reservado_em timestamptz, entregue_em timestamptz,
  ultimo_erro text, tipo text, origem text, ocorrido_em timestamptz
)
LANGUAGE plpgsql
STABLE
SECURITY DEFINER
SET search_path = ''
AS $fn$
BEGIN
  IF NOT public.has_role_interno(auth.uid(), 'admin'::public.app_role) THEN
    RAISE EXCEPTION 'barramento: somente admin' USING ERRCODE = '42501';
  END IF;
  IF p_status IS NOT NULL AND p_status NOT IN ('pendente', 'enviando', 'erro', 'entregue', 'morto') THEN
    RAISE EXCEPTION 'barramento: status inválido (%)', p_status USING ERRCODE = '22023';
  END IF;

  RETURN QUERY
  SELECT e.evento_id, e.destino, e.status, e.tentativas,
         e.proxima_tentativa_em, e.reservado_em, e.entregue_em, e.ultimo_erro,
         o.tipo, o.origem, o.ocorrido_em
    FROM public.outbox_entregas e
    JOIN public.outbox o ON o.evento_id = e.evento_id
   WHERE p_status IS NULL OR e.status = p_status
   ORDER BY e.proxima_tentativa_em DESC
   LIMIT LEAST(GREATEST(COALESCE(p_limite, 100), 1), 500);
END
$fn$;

-- O reenfileirar do painel, com o nome novo (item 0). Mesma regra 6 da 20261209123000:
-- só o que está 'morto', ato humano depois de consertar o destino.
CREATE OR REPLACE FUNCTION public.eventos_painel_reenfileirar(
  p_evento_id uuid,
  p_destino text
)
RETURNS text
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = ''
AS $fn$
DECLARE
  v_status text;
BEGIN
  IF NOT public.has_role_interno(auth.uid(), 'admin'::public.app_role) THEN
    RAISE EXCEPTION 'barramento: somente admin' USING ERRCODE = '42501';
  END IF;

  UPDATE public.outbox_entregas e
     SET status = 'pendente',
         tentativas = 0,
         proxima_tentativa_em = now(),
         reservado_em = NULL
   WHERE e.evento_id = p_evento_id
     AND e.destino = p_destino
     AND e.status = 'morto'
  RETURNING e.status INTO v_status;

  IF v_status IS NULL THEN
    RAISE EXCEPTION 'barramento: entrega % para % não está morta (ou não existe)',
      p_evento_id, p_destino USING ERRCODE = '22023';
  END IF;
  RETURN v_status;
END
$fn$;

REVOKE ALL ON FUNCTION public.eventos_painel_resumo()                FROM PUBLIC, anon;
REVOKE ALL ON FUNCTION public.eventos_painel_destinos()              FROM PUBLIC, anon;
REVOKE ALL ON FUNCTION public.eventos_painel_fila(text, integer)     FROM PUBLIC, anon;
REVOKE ALL ON FUNCTION public.eventos_painel_reenfileirar(uuid, text) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.eventos_painel_resumo()                TO authenticated;
GRANT EXECUTE ON FUNCTION public.eventos_painel_destinos()              TO authenticated;
GRANT EXECUTE ON FUNCTION public.eventos_painel_fila(text, integer)     TO authenticated;
GRANT EXECUTE ON FUNCTION public.eventos_painel_reenfileirar(uuid, text) TO authenticated;
COMMENT ON FUNCTION public.eventos_painel_reenfileirar(uuid, text) IS
  'Painel do barramento: devolve à fila uma entrega morta, zerando as tentativas. Ato humano. '
  'Era eventos_reenfileirar até o kit 0.15.5, que usa esse nome para o RPC de service_role.';

-- -----------------------------------------------------------------------------
-- 4. Rota do Finance (registro: os dois tipos de chave PIX vão ao Finance).
--    ON CONFLICT DO NOTHING: reaplicar não desfaz o que o admin mudou pelo painel.
-- -----------------------------------------------------------------------------
INSERT INTO public.evento_destinos (nome, url, tipos, segredo_env)
VALUES ('finance',
        'https://bwwbeyolnnzppeuhgkcd.supabase.co/functions/v1/eventos-inbox',
        ARRAY['fornecedor.chave_pix.validada', 'fornecedor.chave_pix.bloqueada'],
        'PROMO_EVENTOS_FINANCE')
ON CONFLICT (nome) DO NOTHING;

-- Evento de chave PIX que nasceu antes da rota (kit 0.4.0 guardava sem entrega)
-- ganha a entrega agora. Em 13/12 a outbox tinha 0 linhas; isto é só para não
-- depender disso.
INSERT INTO public.outbox_entregas (evento_id, destino)
SELECT o.evento_id, 'finance'
  FROM public.outbox o
 WHERE o.tipo IN ('fornecedor.chave_pix.validada', 'fornecedor.chave_pix.bloqueada')
ON CONFLICT DO NOTHING;

-- -----------------------------------------------------------------------------
-- 5. Despachante a cada minuto (só onde pg_cron e pg_net existem).
-- -----------------------------------------------------------------------------
DO $cron$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_catalog.pg_extension WHERE extname = 'pg_cron')
     OR to_regnamespace('net') IS NULL THEN
    RAISE NOTICE 'eventos-despachante: pg_cron/pg_net ausentes, agendamento não criado';
    RETURN;
  END IF;
  PERFORM cron.unschedule(jobid) FROM cron.job WHERE jobname = 'singu-eventos-despachante-1min';
  -- Sem entrega vencida (pendente, com erro e na vez, ou reserva parada há 5 min),
  -- o job não chama a edge.
  PERFORM cron.schedule('singu-eventos-despachante-1min', '* * * * *', $job$
    SELECT net.http_post(
      url     := 'https://pgxfvjmuubtbowutlide.supabase.co/functions/v1/eventos-despachante',
      headers := jsonb_build_object(
        'Content-Type', 'application/json',
        'x-cron-secret', coalesce((SELECT decrypted_secret FROM vault.decrypted_secrets WHERE name = 'singu_cron_secret'), '')
      ),
      body    := '{}'::jsonb,
      timeout_milliseconds := 30000
    )
     WHERE EXISTS (SELECT 1 FROM public.outbox_entregas e
                    WHERE (e.status IN ('pendente', 'erro') AND e.proxima_tentativa_em <= now())
                       OR (e.status = 'enviando' AND e.reservado_em < now() - interval '5 minutes'));
  $job$);
END
$cron$;

-- -----------------------------------------------------------------------------
-- 6. Conferência: falha a transação se faltar peça.
-- -----------------------------------------------------------------------------
DO $$
BEGIN
  IF to_regclass('public.evento_publicacao_falha') IS NULL
     OR to_regclass('public.evento_fila_saude') IS NULL
     OR to_regprocedure('public.eventos_publicar(text, text, jsonb, jsonb, text, integer)') IS NULL
     OR to_regprocedure('public.eventos_reenfileirar(uuid, text)') IS NULL
     OR to_regprocedure('public.eventos_painel_reenfileirar(uuid, text)') IS NULL
     OR NOT EXISTS (SELECT 1 FROM public.evento_destinos WHERE nome = 'finance') THEN
    RAISE EXCEPTION 'barramento 0.15.5: peça faltando depois da migration';
  END IF;
  RAISE NOTICE 'barramento do Singu no kit 0.15.5, com rota do Finance';
END $$;

-- =============================================================================
-- DOWN MIGRATION (manual; volta o painel ao nome antigo e para o despachante.
-- As colunas, a tabela evento_publicacao_falha e os RPCs novos do kit ficam:
-- são aditivos e o kit 0.4.0 convive com eles.)
--
-- SELECT cron.unschedule(jobid) FROM cron.job WHERE jobname = 'singu-eventos-despachante-1min';
-- UPDATE public.evento_destinos SET ativo = false WHERE nome = 'finance';
-- DROP FUNCTION IF EXISTS public.eventos_painel_reenfileirar(uuid, text);
-- DROP FUNCTION IF EXISTS public.eventos_reenfileirar(uuid, text);
--   (e recriar o eventos_reenfileirar do painel a partir da 20261209123000, item 5)
-- =============================================================================
