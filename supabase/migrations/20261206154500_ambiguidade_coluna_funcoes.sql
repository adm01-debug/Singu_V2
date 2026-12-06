-- Nove funcoes do schema public recusam a chamada com 42702 (column reference is
-- ambiguous). Em todas, uma subconsulta le uma coluna sem qualificar a tabela, e
-- o mesmo nome existe tanto na tabela lida quanto no RETURNS TABLE da funcao (ou
-- na outra tabela do JOIN). O Postgres nao escolhe e aborta.
--
-- Mapa do que estava ambiguo e para onde cada leitura passa a apontar:
--   get_active_conversations   company_id   -> interactions.company_id
--   get_at_risk_accounts       company_id   -> interactions.company_id
--   get_hot_leads_ranked       company_id   -> interactions.company_id
--   get_channel_effectiveness  channel      -> interactions.channel
--   get_team_ranking           user_id      -> interactions.user_id
--   get_pending_duplicates     id           -> companies.id / contacts.id
--   get_related_companies      razao_social -> companies.razao_social (idem cnpj, id)
--   get_sales_forecasts        forecast_month, user_id -> sales_forecasts.*
--   get_whatsapp_stats         status       -> wm.status (whatsapp_messages)
--
-- Nenhuma assinatura, nenhum RETURNS e nenhuma regra de negocio muda: so o corpo
-- ganha o prefixo da tabela. Todas as colunas prefixadas foram conferidas em
-- pg_attribute antes desta migration.
--
-- find_companies_same_city tambem falha com 42702 em "id", mas depois disso cai
-- em companies.cidade/companies.uf, que e o cluster da PR #533. Fica de fora
-- desta migration para nao duplicar o trabalho daquela.
--
-- Idempotente: a funcao so e reescrita se ainda estiver reprovada por 42702.
-- Rollback: nao e necessario (o estado anterior e a funcao reprovando a chamada).
--   Para voltar, restaure a definicao anterior de cada funcao do backup.

DO $migra$
DECLARE
  r RECORD;
  v_def     text;
  v_pos     integer;
  v_cab     text;
  v_corpo   text;
  v_novo    text;
  v_oids    oid[] := '{}';
  v_nomes   text[] := '{}';
  v_i       integer;
  v_resta   text := '';
  v_outros  integer := 0;
BEGIN
  FOR r IN
    SELECT p.oid, p.proname
    FROM pg_proc p
    JOIN pg_namespace n ON n.oid = p.pronamespace
    WHERE n.nspname = 'public'
      AND p.prokind = 'f'
      AND p.prolang = (SELECT oid FROM pg_language WHERE lanname = 'plpgsql')
      AND p.proname IN (
        'get_active_conversations',
        'get_at_risk_accounts',
        'get_channel_effectiveness',
        'get_hot_leads_ranked',
        'get_pending_duplicates',
        'get_related_companies',
        'get_sales_forecasts',
        'get_team_ranking',
        'get_whatsapp_stats'
      )
      AND EXISTS (
        SELECT 1
        FROM plpgsql_check_function_tb(p.oid, fatal_errors => true) c
        WHERE (c).level = 'error' AND (c).message ~ 'is ambiguous'
      )
    ORDER BY p.proname
  LOOP
    v_def := pg_get_functiondef(r.oid);
    v_pos := strpos(v_def, 'AS $function$');
    CONTINUE WHEN v_pos = 0;

    v_cab   := left(v_def, v_pos + 12);
    v_corpo := substr(v_def, v_pos + 13);
    v_novo  := v_corpo;

    IF r.proname = 'get_active_conversations' THEN
      v_novo := replace(v_novo,
        'WHERE company_id = i.company_id',
        'WHERE interactions.company_id = i.company_id');

    ELSIF r.proname IN ('get_at_risk_accounts', 'get_hot_leads_ranked') THEN
      v_novo := replace(v_novo,
        'FROM interactions WHERE company_id = c.id',
        'FROM interactions WHERE interactions.company_id = c.id');

    ELSIF r.proname = 'get_channel_effectiveness' THEN
      v_novo := replace(v_novo,
        'GROUP BY channel) sub',
        'GROUP BY interactions.channel) sub');

    ELSIF r.proname = 'get_pending_duplicates' THEN
      v_novo := replace(v_novo,
        'FROM companies WHERE id = dc.',
        'FROM companies WHERE companies.id = dc.');
      v_novo := replace(v_novo,
        'FROM contacts WHERE id = dc.',
        'FROM contacts WHERE contacts.id = dc.');

    ELSIF r.proname = 'get_related_companies' THEN
      v_novo := replace(v_novo,
        'SELECT razao_social, LEFT(REGEXP_REPLACE(cnpj,',
        'SELECT companies.razao_social, LEFT(REGEXP_REPLACE(companies.cnpj,');
      v_novo := replace(v_novo,
        'FROM companies WHERE id = p_company_id',
        'FROM companies WHERE companies.id = p_company_id');

    ELSIF r.proname = 'get_sales_forecasts' THEN
      v_novo := replace(v_novo,
        'FROM sales_forecasts WHERE forecast_month = m.month',
        'FROM sales_forecasts WHERE sales_forecasts.forecast_month = m.month');
      v_novo := replace(v_novo,
        '(user_id = p_user_id OR (p_user_id IS NULL AND user_id IS NULL))',
        '(sales_forecasts.user_id = p_user_id OR (p_user_id IS NULL AND sales_forecasts.user_id IS NULL))');

    ELSIF r.proname = 'get_team_ranking' THEN
      v_novo := replace(v_novo,
        'SELECT DISTINCT user_id FROM interactions',
        'SELECT DISTINCT interactions.user_id FROM interactions');

    ELSIF r.proname = 'get_whatsapp_stats' THEN
      v_novo := replace(v_novo,
        'FILTER (WHERE status IN (',
        'FILTER (WHERE wm.status IN (');
      v_novo := replace(v_novo,
        'FILTER (WHERE status = ',
        'FILTER (WHERE wm.status = ');
    END IF;

    IF v_novo = v_corpo THEN
      RAISE EXCEPTION 'Nenhuma qualificacao aplicada em %: o corpo mudou desde a auditoria', r.proname;
    END IF;

    EXECUTE v_cab || v_novo;
    v_oids  := v_oids  || r.oid;
    v_nomes := v_nomes || r.proname;
  END LOOP;

  RAISE NOTICE 'Funcoes reescritas: % -> %', COALESCE(array_length(v_oids, 1), 0), v_nomes;

  -- Verificacao: nenhuma das funcoes reescritas pode continuar reprovada por 42702.
  FOR v_i IN 1 .. COALESCE(array_length(v_oids, 1), 0) LOOP
    IF EXISTS (
      SELECT 1
      FROM plpgsql_check_function_tb(v_oids[v_i], fatal_errors => true) c
      WHERE (c).level = 'error' AND (c).message ~ 'is ambiguous'
    ) THEN
      v_resta := v_resta || v_nomes[v_i] || ' ';
    ELSIF EXISTS (
      SELECT 1
      FROM plpgsql_check_function_tb(v_oids[v_i], fatal_errors => true) c
      WHERE (c).level = 'error'
    ) THEN
      v_outros := v_outros + 1;
    END IF;
  END LOOP;

  IF v_resta <> '' THEN
    RAISE EXCEPTION 'Funcoes ainda ambiguas depois da reescrita: %', v_resta;
  END IF;

  IF v_outros > 0 THEN
    RAISE NOTICE '% funcao(oes) reescrita(s) deixaram de ser ambiguas mas ainda tem erro de outro cluster', v_outros;
  END IF;
END
$migra$;
