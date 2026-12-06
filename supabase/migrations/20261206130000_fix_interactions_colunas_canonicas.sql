-- Agenda, follow-ups e próximas ações: 12 funções deixam de falhar com 42703.
--
-- CAUSA
--   `public.interactions` NÃO tem as colunas `followup_pendente`,
--   `resumo_interacao`, `tipo_interacao` nem `canal` (verificado em
--   information_schema.columns no projeto canônico pgxfvjmuubtbowutlide).
--   O mapeamento real já constava do cabeçalho da migration
--   20261008120000_fix_frontend_rpcs_canonical.sql; 12 funções continuaram lendo
--   os nomes antigos e estouram `42703` em toda chamada, o que hoje derruba:
--   agenda do dia, agenda e dashboard do vendedor, agenda e plano semanais,
--   próximas ações urgentes, sugestões inteligentes, alertas inteligentes,
--   notificações pendentes, análise de oportunidades perdidas, atividade
--   recente e a listagem paginada de interações.
--
-- MAPEAMENTO (com o que a base mostra, em 10.461 interações)
--   i.tipo_interacao   -> i.type      (10.461 preenchidas)
--   i.canal            -> i.channel   (10.461 preenchidas)
--   i.resumo_interacao -> COALESCE(i.resumo, i.assunto)
--       `resumo` tem só 5 linhas preenchidas; `assunto` tem 10.458. Usar apenas
--       `resumo` deixaria a linha da agenda vazia em 99,9% dos casos.
--   i.followup_pendente -> COALESCE(i.follow_up_required, i.requer_followup, false)
--                          AND NOT COALESCE(i.followup_concluido, false)
--   i.data_followup     -> COALESCE(i.data_followup, i.follow_up_date)
--       A tabela tem o par em português (`requer_followup`, `data_followup`) e o
--       par em inglês (`follow_up_required`, `follow_up_date`). Quem ESCREVE é o
--       aplicativo, e ele usa só o par em inglês: src/components/forms/
--       InteractionForm.tsx:48-49,209, supabase/functions/evolution-webhook/
--       messages.ts:197, bitrix24-webhook/index.ts:155, e as edges
--       smart-reminders, check-notifications e weekly-digest leem
--       `follow_up_required`. As funções liam só o par em português, que ninguém
--       grava. Ler os dois fecha o caminho de ponta a ponta.
--
-- ESTADO ATUAL DOS DADOS (honestidade sobre o resultado)
--   Hoje nenhuma interação tem follow-up marcado em NENHUM dos dois pares
--   (`requer_followup` = 0 linhas, `follow_up_required` = 0 linhas,
--   `follow_up_date` = 1 linha). Então, depois desta migration, essas telas
--   passam de ERRO para VAZIO CORRETO, e passam a mostrar conteúdo assim que
--   alguém marcar um follow-up no formulário de interação. A correção é da
--   leitura; não inventa dado que não existe.
--
-- CORREÇÃO
--   A substituição é feita sobre a definição viva de cada função
--   (`pg_get_functiondef`), trocando só o trecho da coluna. Nada mais do corpo é
--   reescrito: mesma assinatura, grants e SECURITY INVOKER preservados.
--
-- IDEMPOTÊNCIA
--   Reaplicar não muda nada: o laço só toca funções cujo corpo ainda referencia
--   uma das colunas inexistentes. Em banco novo (preview/CI), no-op.
--
-- FORA DESTE ESCOPO
--   - `get_company_notes` e `search_notes` filtram `i.tipo_interacao = 'nota'`.
--     Os valores reais de `interactions.type` são call, commercial, email,
--     meeting, social, system e whatsapp — não existe 'nota'. Trocar o nome da
--     coluna faria as duas devolverem ZERO linha, o que é pior que o erro, pois
--     pareceria "sem notas". As notas moram em `contact_notes` e `quick_notes`:
--     essas duas precisam ser reescritas contra a tabela certa, não renomeadas.
--   - `get_company_notes`, `get_recent_activity` e `list_interactions_paginated`
--     também leem `s.nome` (salespeople.name): dependem da PR #529.
--
-- ROLLBACK (comentado)
--   DO $rb$
--   DECLARE r record; novo text;
--   BEGIN
--     FOR r IN SELECT p.oid FROM pg_proc p JOIN pg_namespace n ON n.oid = p.pronamespace
--              WHERE n.nspname = 'public'
--                AND p.prosrc ~ 'COALESCE\(i\.follow_up_required, i\.requer_followup, false\)'
--     LOOP
--       novo := pg_get_functiondef(r.oid);
--       novo := replace(novo, '(COALESCE(i.follow_up_required, i.requer_followup, false) AND NOT COALESCE(i.followup_concluido, false))', 'i.followup_pendente');
--       novo := replace(novo, 'COALESCE(i.data_followup, i.follow_up_date)', 'i.data_followup');
--       novo := replace(novo, 'COALESCE(i.resumo, i.assunto)', 'i.resumo_interacao');
--       novo := replace(novo, 'i.type', 'i.tipo_interacao');
--       novo := replace(novo, 'i.channel', 'i.canal');
--       EXECUTE novo;
--     END LOOP;
--   END $rb$;

DO $$
DECLARE
  r record;
  novo text;
  n integer := 0;
BEGIN
  FOR r IN
    SELECT p.oid, p.proname
    FROM pg_proc p
    JOIN pg_namespace ns ON ns.oid = p.pronamespace
    WHERE ns.nspname = 'public'
      AND p.proname IN (
        'generate_smart_alerts',
        'get_daily_agenda',
        'get_lost_opportunities_analysis',
        'get_pending_notifications',
        'get_recent_activity',
        'get_salesperson_agenda',
        'get_salesperson_dashboard',
        'get_smart_suggestions',
        'get_urgent_next_actions',
        'get_weekly_agenda',
        'get_weekly_plan',
        'list_interactions_paginated'
      )
      AND p.prosrc ~ '\yi\.(followup_pendente|resumo_interacao|tipo_interacao|canal)\M'
  LOOP
    novo := pg_get_functiondef(r.oid);
    novo := regexp_replace(novo, '\yi\.followup_pendente\M',
      '(COALESCE(i.follow_up_required, i.requer_followup, false) AND NOT COALESCE(i.followup_concluido, false))', 'g');
    novo := regexp_replace(novo, '\yi\.data_followup\M',
      'COALESCE(i.data_followup, i.follow_up_date)', 'g');
    novo := regexp_replace(novo, '\yi\.resumo_interacao\M', 'COALESCE(i.resumo, i.assunto)', 'g');
    novo := regexp_replace(novo, '\yi\.tipo_interacao\M',   'i.type',    'g');
    novo := regexp_replace(novo, '\yi\.canal\M',            'i.channel', 'g');
    EXECUTE novo;
    n := n + 1;
  END LOOP;
  RAISE NOTICE 'interactions: % funcoes corrigidas', n;
END $$;

-- ── Verificação: nenhuma das 12 pode continuar lendo coluna inexistente ─────

DO $$
DECLARE
  faltando text;
BEGIN
  SELECT string_agg(p.proname, ', ')
  INTO faltando
  FROM pg_proc p
  JOIN pg_namespace ns ON ns.oid = p.pronamespace
  WHERE ns.nspname = 'public'
    AND p.proname IN (
      'generate_smart_alerts','get_daily_agenda','get_lost_opportunities_analysis',
      'get_pending_notifications','get_recent_activity','get_salesperson_agenda',
      'get_salesperson_dashboard','get_smart_suggestions','get_urgent_next_actions',
      'get_weekly_agenda','get_weekly_plan','list_interactions_paginated'
    )
    AND p.prosrc ~ '\yi\.(followup_pendente|resumo_interacao|tipo_interacao|canal)\M';

  IF faltando IS NOT NULL THEN
    RAISE EXCEPTION 'funcoes ainda leem coluna inexistente de interactions: %', faltando;
  END IF;
END $$;
