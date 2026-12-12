-- =====================================================================================
-- As views do negócio liam a cópia arquivada da tabela, e o arquivo estava sem RLS
-- =====================================================================================
--
-- CAUSA
-- Em 21/03/2026 a migration 20260321192912 levou 223 tabelas vazias para o esquema
-- `_dormant`. Em 07/12/2026 a 20261207260000/262000 recuperou de produção as relações
-- e as views "somente produção" — e copiou junto a qualificação `_dormant.` que a
-- produção havia adquirido. O repositório passou a declarar, como estado desejado,
-- views em `public` lendo tabelas do arquivo.
--
-- MEDIDO EM PRODUÇÃO (09/12/2026)
--   * 11 views de `public` dependem, por OID, de 4 tabelas de `_dormant`:
--       _dormant.deals ................ vw_deals_full, vw_pipeline_stats, vw_forecast_mensal
--       _dormant.notifications ........ vw_pending_notifications, vw_notification_dashboard
--       _dormant.inactivity_alerts .... vw_active_alerts, vw_notification_dashboard
--       _dormant.alertas_inativacao ... vw_alertas_vendedor, vw_alertas_pendentes_vendedor,
--                                       vw_historico_alertas, vw_resumo_alertas_vendedor
--   * `_dormant.deals` tem 0 linhas. `public.deals` tem 3, e é onde o aplicativo escreve:
--     10 pontos de chamada em 5 hooks e 4 edge functions, 7 gatilhos, 9 policies de dono,
--     e a RPC `move_deal_atomic(p_deal_id uuid, p_new_stage text, p_new_probability integer)`.
--   * `src/hooks/useDealsFullView.ts` lê `vw_deals_full` e alimenta o cartão
--     "Pipeline de Deals & Leads" da aba comercial do contato. Ele sempre mostrou vazio.
--   * As duas tabelas são gerações diferentes do mesmo conceito: `public.deals` tem 16
--     colunas (status text, CHECK aberto|negociando|proposta|ganho|perdido|arquivado) e
--     `_dormant.deals` tem 34 (pipeline_id, stage_id, SLA, valor_ponderado, descontos,
--     status enum deal_status). Os 3 gatilhos que geram código, histórico e valor do
--     negócio estão na cópia arquivada — então quem cadastra pela tela viva não recebe
--     código, nem histórico, nem valor calculado.
--   * 107 das 195 tabelas de `_dormant` estão com RLS DESLIGADA e com SELECT para
--     `anon` e `authenticated`. As views acima são `security_invoker='true'`, ou seja,
--     leem com o privilégio de quem consulta: enquanto as tabelas estão vazias nada
--     vaza, mas qualquer linha que apareça ali fica visível a todo usuário logado, sem
--     filtro de dono. A 20260721200110_dormant_explicit_deny_all_policies cobriu 88.
--
-- O QUE ESTA MIGRATION FAZ
--   1. `public.fn_etapa_slug(text)`: normaliza nome de etapa (acento, caixa, separador),
--      a ponte entre o `pipeline_stage` text da tabela viva e `public.pipeline_stages`.
--   2. Recria as 3 views de negócio sobre `public.deals`, mantendo o contrato de colunas.
--      Onde a tabela viva não tem equivalente, a coluna vem NULL — e cada NULL está
--      comentado. Onde o valor é derivável, é derivado (valor_ponderado, dias_no_pipeline).
--   3. Deixa as três views somente leitura para o aplicativo: GRANT SELECT e
--      REVOKE das escritas. Elas vinham com INSERT/UPDATE/DELETE
--      para `authenticated` desde a recuperação de 07/12, privilégio morto: view com
--      LATERAL e com agregado não é atualizável, e `vw_deals_full` está em
--      USER_RLS_READ_ONLY_TABLES na edge `external-data`.
--   4. Liga RLS com negação explícita nas tabelas de `_dormant` que estão sem RLS,
--      fechando a porta das outras 7 views sem mexer em GRANT (revogar GRANT faria
--      `vw_notification_dashboard` falhar com "permission denied"; a negação por policy
--      devolve 0 linhas, que é exatamente o que ela já devolve hoje).
--
-- O QUE ESTA MIGRATION NÃO FAZ, DE PROPÓSITO
--   * Não apaga nem esvazia nada em `_dormant`. `_dormant.deals` continua com as 34
--     colunas, os 3 gatilhos e as FKs — é o registro do modelo rico, e decidir entre
--     os dois modelos é do dono, não desta migration.
--   * Não repontua `vw_pending_notifications` nem `vw_notification_dashboard` para
--     `public.notifications`: a tabela viva tem 10 colunas contra 28 da arquivada, as
--     duas têm 0 linhas e nenhuma função ou edge escreve em nenhuma das duas. Trocar
--     a base ali seria inventar 18 colunas de semântica. Fica registrado como leitor
--     sem escritor.
--   * Não toca `_dormant.inactivity_alerts`: a 20261013033428 a cria ali de propósito,
--     com policy de dono `dashboard_alert_owner_select` e GRANT próprio. Ela já tem RLS,
--     então o laço do item 3 não a alcança.
--
-- ROLLBACK MANUAL (nada aqui apaga dado; reverter é voltar as views e soltar as policies)
--   -- 1) voltar as 3 views para a cópia arquivada: reaplicar os blocos
--   --    `CREATE OR REPLACE VIEW public.vw_deals_full` / `vw_forecast_mensal` /
--   --    `vw_pipeline_stats` de supabase/migrations/20261207262000_recupera_views_somente_producao.sql
--   --    (precedidos de DROP VIEW, porque vw_deals_full.status muda de text para deal_status).
--   -- 2) soltar a negação do arquivo:
--   --    DO $r$ DECLARE t text; BEGIN
--   --      FOR t IN SELECT c.relname FROM pg_class c JOIN pg_namespace n ON n.oid=c.relnamespace
--   --               WHERE n.nspname='_dormant' AND c.relkind='r' LOOP
--   --        EXECUTE format('DROP POLICY IF EXISTS %I ON _dormant.%I', 'dormant_deny_all_'||t, t);
--   --      END LOOP;
--   --    END $r$;
--   -- 3) DROP FUNCTION IF EXISTS public.fn_etapa_slug(text);
--   --    DROP FUNCTION IF EXISTS public.fn_negocio_em_jogo(text);
-- =====================================================================================

-- -------------------------------------------------------------------------------------
-- 1. Ponte entre o `pipeline_stage` text da tabela viva e `public.pipeline_stages.nome`
-- -------------------------------------------------------------------------------------
-- Medido: public.deals.pipeline_stage guarda 'fechamento' e 'proposta'; pipeline_stages
-- guarda 'Fechamento', 'Proposta', 'Qualificação', 'Negociação', 'Novo Lead',
-- 'Primeiro Contato', 'Ganho', 'Perdido'. A ponte precisa dobrar acento, caixa e
-- separador. SECURITY INVOKER de propósito: roda sob RLS e não entra na allowlist de
-- SECURITY DEFINER (tests/rls/functions_authenticated_allowlist.sql).
CREATE OR REPLACE FUNCTION public.fn_etapa_slug(p_texto text)
RETURNS text
LANGUAGE sql
IMMUTABLE
PARALLEL SAFE
SET search_path = public, pg_catalog
AS $$
  SELECT nullif(
    btrim(
      regexp_replace(
        lower(
          translate(
            coalesce(p_texto, ''),
            'ÁÀÂÃÄÉÈÊËÍÌÎÏÓÒÔÕÖÚÙÛÜÇáàâãäéèêëíìîïóòôõöúùûüç',
            'AAAAAEEEEIIIIOOOOOUUUUCaaaaaeeeeiiiiooooouuuuc'
          )
        ),
        '[^a-z0-9]+', '_', 'g'
      ),
      '_'
    ),
    ''
  );
$$;

COMMENT ON FUNCTION public.fn_etapa_slug(text) IS
  'Normaliza nome de etapa de pipeline (dobra acento, caixa e separador) para casar o '
  'pipeline_stage text de public.deals com public.pipeline_stages.nome.';

REVOKE ALL ON FUNCTION public.fn_etapa_slug(text) FROM public;
REVOKE ALL ON FUNCTION public.fn_etapa_slug(text) FROM anon;
GRANT EXECUTE ON FUNCTION public.fn_etapa_slug(text) TO authenticated, service_role;

-- Regra única de "negócio em jogo", para a soma de pipeline não divergir entre SQL e front.
-- Medido em produção: o CHECK `deals_status_check` de public.deals aceita
-- aberto | negociando | proposta | ganho | perdido | arquivado. Em jogo são os três
-- primeiros. (A 20261207340000 alargou esse CHECK no repositório para também tolerar
-- os rótulos em inglês open/won/lost/on_hold, resíduo da geração anterior da tabela;
-- produção não os tem, então a regra fica no vocabulário que a produção usa.)
-- O espelho em TypeScript é STATUS_EM_JOGO em src/hooks/useTeamDashboard.ts.
CREATE OR REPLACE FUNCTION public.fn_negocio_em_jogo(p_status text)
RETURNS boolean
LANGUAGE sql
IMMUTABLE
PARALLEL SAFE
SET search_path = public, pg_catalog
AS $$
  SELECT coalesce(p_status, '') IN ('aberto', 'negociando', 'proposta');
$$;

COMMENT ON FUNCTION public.fn_negocio_em_jogo(text) IS
  'Verdadeiro para negócio de public.deals ainda em jogo (aberto, negociando, proposta). '
  'Espelho de STATUS_EM_JOGO em src/hooks/useTeamDashboard.ts.';

REVOKE ALL ON FUNCTION public.fn_negocio_em_jogo(text) FROM public;
REVOKE ALL ON FUNCTION public.fn_negocio_em_jogo(text) FROM anon;
GRANT EXECUTE ON FUNCTION public.fn_negocio_em_jogo(text) TO authenticated, service_role;

-- -------------------------------------------------------------------------------------
-- 2. As 3 views do negócio passam a ler public.deals
-- -------------------------------------------------------------------------------------
-- DROP e CREATE, não CREATE OR REPLACE: `status` muda de deal_status para text, e
-- CREATE OR REPLACE não troca o tipo de uma coluna. Medido em 09/12: nenhuma view,
-- função ou policy depende destas três, então o DROP não cascateia nada.
DROP VIEW IF EXISTS public.vw_deals_full;
DROP VIEW IF EXISTS public.vw_forecast_mensal;
DROP VIEW IF EXISTS public.vw_pipeline_stats;

CREATE VIEW public.vw_deals_full WITH (security_invoker = 'true') AS
SELECT
  d.id,
  NULL::varchar            AS codigo,                   -- gerador tr_deal_codigo está na cópia arquivada
  d.titulo,
  ps.pipeline_id,                                       -- deduzido da etapa casada por nome
  ps.id                    AS stage_id,                 -- idem
  d.status,                                             -- text: aberto|negociando|proposta|ganho|perdido|arquivado
  d.company_id,
  d.contact_id,
  NULL::uuid               AS lead_id,                  -- public.deals não liga lead
  NULL::uuid               AS source_id,                -- nem fonte
  d.valor,
  NULL::numeric            AS valor_mensal_recorrente,   -- sem modelo de recorrência na tabela viva
  NULL::numeric            AS desconto_percentual,       -- sem modelo de desconto
  NULL::numeric            AS desconto_valor,            -- idem
  d.valor                  AS valor_final,               -- sem desconto, final = valor
  d.probabilidade,
  round(coalesce(d.valor, 0) * coalesce(d.probabilidade, 0) / 100.0, 2) AS valor_ponderado,
  d.previsao_fechamento    AS data_previsao_fechamento,
  d.closed_at              AS data_fechamento,
  d.user_id                AS owner_id,
  NULL::uuid               AS created_by_id,             -- public.deals não guarda quem criou
  d.loss_reason_id,
  d.motivo_perda           AS loss_reason_detalhe,
  NULL::text               AS concorrente_vencedor,
  NULL::timestamptz        AS sla_expira_em,             -- SLA só existe no modelo arquivado
  NULL::varchar            AS sla_status,                -- idem
  NULL::varchar            AS prioridade,                -- idem
  NULL::text               AS descricao,
  NULL::text               AS proximos_passos,
  d.notas                  AS observacoes,
  NULL::text[]             AS tags_array,
  d.metadata               AS dados_extras,
  greatest(0, (coalesce(d.closed_at, now())::date - d.created_at::date))::integer AS dias_no_pipeline,
  NULL::integer            AS dias_no_estagio_atual,     -- sem registro de troca de etapa na tabela viva
  d.created_at,
  d.updated_at,
  NULL::timestamptz        AS deleted_at,                -- public.deals não tem exclusão lógica
  p.nome                   AS pipeline_nome,
  ps.nome                  AS stage_nome,
  ps.cor                   AS stage_cor,
  NULL::varchar            AS source_nome,
  lr.nome                  AS loss_reason_nome,
  c.nome_crm               AS company_nome,
  c.cnpj                   AS company_cnpj,
  ct.full_name             AS contact_nome
FROM public.deals d
-- LATERAL com LIMIT 1: garante no máximo uma etapa por negócio, então a view nunca
-- multiplica linha mesmo se dois pipelines tiverem etapa de mesmo nome.
LEFT JOIN LATERAL (
  SELECT s.id, s.nome, s.cor, s.pipeline_id, s.ordem
  FROM public.pipeline_stages s
  WHERE public.fn_etapa_slug(s.nome) = public.fn_etapa_slug(d.pipeline_stage)
  ORDER BY s.ordem
  LIMIT 1
) ps ON true
LEFT JOIN public.pipelines p    ON p.id = ps.pipeline_id
LEFT JOIN public.loss_reasons lr ON lr.id = d.loss_reason_id
LEFT JOIN public.companies c     ON c.id = d.company_id
LEFT JOIN public.contacts ct     ON ct.id = d.contact_id;

COMMENT ON VIEW public.vw_deals_full IS
  'Negócios de public.deals (a tabela que o aplicativo escreve) com pipeline, etapa, '
  'motivo de perda, empresa e contato resolvidos. Colunas do modelo arquivado que a '
  'tabela viva não tem vêm NULL. Lia _dormant.deals, que tem 0 linhas e nenhum escritor.';

GRANT SELECT ON public.vw_deals_full TO authenticated;
GRANT ALL ON public.vw_deals_full TO service_role;

CREATE VIEW public.vw_forecast_mensal WITH (security_invoker = 'true') AS
SELECT
  date_trunc('month', (d.previsao_fechamento)::timestamptz) AS mes,
  ps.pipeline_id,
  p.nome        AS pipeline_nome,
  d.user_id     AS owner_id,
  count(*)      AS total_deals,
  sum(d.valor)  AS valor_total,
  sum(round(coalesce(d.valor, 0) * coalesce(d.probabilidade, 0) / 100.0, 2)) AS valor_ponderado,
  avg(d.probabilidade) AS probabilidade_media
FROM public.deals d
LEFT JOIN LATERAL (
  SELECT s.id, s.pipeline_id, s.ordem
  FROM public.pipeline_stages s
  WHERE public.fn_etapa_slug(s.nome) = public.fn_etapa_slug(d.pipeline_stage)
  ORDER BY s.ordem
  LIMIT 1
) ps ON true
JOIN public.pipelines p ON p.id = ps.pipeline_id
-- Em jogo pela regra única. O original filtrava `status = 'aberto'::deal_status`
-- porque o enum da cópia arquivada não tem 'negociando' nem 'proposta'.
WHERE public.fn_negocio_em_jogo(d.status)
  AND d.previsao_fechamento IS NOT NULL
GROUP BY date_trunc('month', (d.previsao_fechamento)::timestamptz), ps.pipeline_id, p.nome, d.user_id
ORDER BY date_trunc('month', (d.previsao_fechamento)::timestamptz), p.nome;

COMMENT ON VIEW public.vw_forecast_mensal IS
  'Previsão mensal a partir de public.deals. Em jogo = aberto, negociando ou proposta. '
  'valor_ponderado = valor x probabilidade. Lia _dormant.deals, vazia.';

GRANT SELECT ON public.vw_forecast_mensal TO authenticated;
GRANT ALL ON public.vw_forecast_mensal TO service_role;

CREATE VIEW public.vw_pipeline_stats WITH (security_invoker = 'true') AS
SELECT
  p.id    AS pipeline_id,
  p.nome  AS pipeline_nome,
  ps.id   AS stage_id,
  ps.nome AS stage_nome,
  ps.ordem,
  ps.cor,
  ps.probabilidade,
  count(DISTINCT l.id) FILTER (WHERE l.deleted_at IS NULL) AS total_leads,
  count(DISTINCT d.id) AS total_deals,
  COALESCE(sum(d.valor), 0::numeric) AS valor_total,
  COALESCE(sum(round(coalesce(d.valor, 0) * coalesce(d.probabilidade, 0) / 100.0, 2)), 0::numeric) AS valor_ponderado
FROM public.pipelines p
JOIN public.pipeline_stages ps ON ps.pipeline_id = p.id
LEFT JOIN public.leads l ON l.stage_id = ps.id
-- O negócio entra pela etapa casada por nome e só se estiver em jogo. O FILTER do
-- original virou condição do JOIN para não contar negócio fechado como etapa ocupada.
LEFT JOIN public.deals d
  ON public.fn_etapa_slug(d.pipeline_stage) = public.fn_etapa_slug(ps.nome)
 AND public.fn_negocio_em_jogo(d.status)
WHERE p.is_active = true
GROUP BY p.id, p.nome, ps.id, ps.nome, ps.ordem, ps.cor, ps.probabilidade
ORDER BY p.ordem, ps.ordem;

COMMENT ON VIEW public.vw_pipeline_stats IS
  'Leads e negócios por etapa do pipeline. Negócio vem de public.deals, casado pela '
  'etapa normalizada, só em jogo. Lia _dormant.deals, vazia.';

GRANT SELECT ON public.vw_pipeline_stats TO authenticated;
GRANT ALL ON public.vw_pipeline_stats TO service_role;

-- As views recém-criadas herdam o privilégio padrão do esquema (ALL para
-- authenticated), então `GRANT SELECT` sozinho não as torna somente leitura: era
-- isso que deixava `vw_deals_full` com INSERT/UPDATE/DELETE. Revogar é o contrato
-- que a edge `external-data` (USER_RLS_READ_ONLY_TABLES) e o teste
-- `tests/rls/views_negocio_tabela_viva.sql` exigem.
REVOKE INSERT, UPDATE, DELETE, TRUNCATE, REFERENCES, TRIGGER
  ON public.vw_deals_full, public.vw_forecast_mensal, public.vw_pipeline_stats
  FROM authenticated, anon;

-- -------------------------------------------------------------------------------------
-- 3. Fecha o arquivo: negação explícita nas tabelas de _dormant que estão sem RLS
-- -------------------------------------------------------------------------------------
-- Idempotente e sem tocar em GRANT: a policy de negação já devolve 0 linhas para
-- anon e authenticated, e manter o GRANT evita que uma view de `public` que lê o
-- arquivo passe a falhar com "permission denied" em vez de devolver vazio.
-- service_role tem BYPASSRLS, então continua podendo ler o arquivo.
-- Alcança dois casos: tabela com RLS desligada e tabela com RLS ligada mas SEM
-- policy nenhuma (`_dormant.company_tags` em producao, 11/12/2026) — nesse caso a
-- tabela ja nega tudo por omissao, mas sem registro de intencao. Quem tem policy
-- propria fica intacta: `_dormant.inactivity_alerts`, que a 20261013033428 serve de
-- proposito com policy de dono.
DO $$
DECLARE
  t text;
  ligadas int := 0;
BEGIN
  FOR t IN
    SELECT c.relname
    FROM pg_class c
    JOIN pg_namespace n ON n.oid = c.relnamespace
    WHERE n.nspname = '_dormant'
      AND c.relkind = 'r'
      AND (
        NOT c.relrowsecurity
        OR NOT EXISTS (SELECT 1 FROM pg_policy pol WHERE pol.polrelid = c.oid)
      )
    ORDER BY c.relname
  LOOP
    EXECUTE format('ALTER TABLE _dormant.%I ENABLE ROW LEVEL SECURITY', t);
    IF NOT EXISTS (
      SELECT 1 FROM pg_policy pol
      WHERE pol.polrelid = format('_dormant.%I', t)::regclass
        AND pol.polname = 'dormant_deny_all_' || t
    ) THEN
      EXECUTE format(
        'CREATE POLICY %I ON _dormant.%I FOR ALL TO anon, authenticated USING (false) WITH CHECK (false)',
        'dormant_deny_all_' || t, t
      );
    END IF;
    ligadas := ligadas + 1;
  END LOOP;
  RAISE NOTICE 'Tabelas de _dormant que receberam RLS com negacao explicita: %', ligadas;
END $$;

-- Prova no próprio apply: nenhuma tabela de _dormant pode ficar sem RLS.
DO $$
DECLARE
  faltando text;
BEGIN
  SELECT string_agg(c.relname, ', ' ORDER BY c.relname) INTO faltando
  FROM pg_class c JOIN pg_namespace n ON n.oid = c.relnamespace
  WHERE n.nspname = '_dormant' AND c.relkind = 'r' AND NOT c.relrowsecurity;
  IF faltando IS NOT NULL THEN
    RAISE EXCEPTION 'tabelas de _dormant continuam sem RLS: %', faltando;
  END IF;

  SELECT string_agg(c.relname, ', ' ORDER BY c.relname) INTO faltando
  FROM pg_class c JOIN pg_namespace n ON n.oid = c.relnamespace
  WHERE n.nspname = '_dormant' AND c.relkind = 'r'
    AND NOT EXISTS (SELECT 1 FROM pg_policy pol WHERE pol.polrelid = c.oid);
  IF faltando IS NOT NULL THEN
    RAISE EXCEPTION 'tabelas de _dormant com RLS e sem policy nenhuma (negam tudo por omissao, mas sem registro): %', faltando;
  END IF;
END $$;
