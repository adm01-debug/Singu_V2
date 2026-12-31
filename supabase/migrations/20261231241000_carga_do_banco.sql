-- Carga do banco: a leitura das telas deixa de varrer a tabela inteira.
--
-- Medido em producao (pg_stat_statements, desde 09/12):
--   get_overdue_tasks leu 925 GB em 26.542 chamadas; health_alerts por contact_id leu 550 GB
--   em 4.084 chamadas; a lista de companies leu 195 GB em 48.768 chamadas.
--   O contador de get_overdue_tasks esta parado (os testes de navegador que rodavam contra a
--   producao ate a #1114 o alimentavam); com 95 pessoas usando, o peso volta. Prioridade 2.
--
-- O que esta entrega faz:
--   1) interactions: indice parcial ux_interactions_followup_atraso exatamente no filtro de
--      follow-up aberto de get_overdue_tasks: COALESCE(follow_up_date, data_followup::date) e a
--      regra de aberto. A expressao e escrita com AT TIME ZONE 'UTC'::text porque indice exige
--      funcao imutavel; o banco roda em UTC (conferido no ensaio: (data_followup AT TIME ZONE
--      'UTC')::date = data_followup::date em 139.000 de 139.000 linhas).
--   2) reminders: indice parcial ux_reminders_atrasados (reminder_date) WHERE nao concluido.
--   3) health_alerts: indice parcial idx_health_alerts_aberto_por_contato (user_id, contact_id)
--      WHERE dismissed = false - atende o contato 360 (pending_health_alerts) e
--      get_relationship_health sem tocar o heap.
--   4) companies: idx_companies_ic_reprovada (created_at DESC) WHERE ic_reprovada_em IS NULL.
--   5) get_overdue_tasks: SO as duas linhas de WHERE trocam a expressao de data pela mesma do
--      indice; SELECT, filtro de abertos, dias de atraso e prioridade ficam iguais. Sem a troca
--      o indice 1 nao era usado (o filtro usava data_followup::date, que depende do fuso da
--      sessao). Assinatura, retorno e ordem das linhas sao os mesmos.
--
-- health_alerts (164 MB em 4.017 linhas, ~40 KB cada) nao e indice: description e factors sao
-- grandes em TODAS as linhas, inclusive as ja dismissed (17 de cada 4017 no ensaio). O indice
-- novo nao guarda as dismissed. Apagar/arquivar dismissed antigos e decisao de produto: nao
-- esta aqui.
--
-- Reversivel: supabase/volta/20261231241000_carga_do_banco.volta.sql
-- Prova: tests/perf/carga_do_banco.sql (resultado antes/depois identico linha a linha).
SET lock_timeout TO '5s';

-- 1) interactions: fila de follow-up atrasado (o filtro de get_overdue_tasks)
CREATE INDEX IF NOT EXISTS ux_interactions_followup_atraso
  ON public.interactions ((COALESCE(follow_up_date, (data_followup AT TIME ZONE 'UTC'::text)::date)))
  WHERE COALESCE(followup_concluido, false) = false
    AND (COALESCE(follow_up_required, false) OR COALESCE(requer_followup, false));

-- 2) reminders atrasados
CREATE INDEX IF NOT EXISTS ux_reminders_atrasados
  ON public.reminders (reminder_date)
  WHERE COALESCE(is_completed, false) = false;

-- 3) health_alerts: alerta aberto por contato
CREATE INDEX IF NOT EXISTS idx_health_alerts_aberto_por_contato
  ON public.health_alerts (user_id, contact_id)
  WHERE dismissed = false;

-- 4) companies: a policy companies_reprovada_ic_restrita testa ic_reprovada_em IS NULL
CREATE INDEX IF NOT EXISTS idx_companies_ic_reprovada
  ON public.companies (created_at DESC)
  WHERE ic_reprovada_em IS NULL;

-- 5) get_overdue_tasks: os dois filtros de data usam a expressao do indice
DO $rpc$
DECLARE v_def text;
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_proc
    WHERE proname = 'get_overdue_tasks' AND pronamespace = 'public'::regnamespace
      AND position('COALESCE(i.follow_up_date::date, i.data_followup::date)' IN prosrc) > 0
  ) THEN
    RAISE NOTICE 'get_overdue_tasks ja usa a expressao do indice; nada a trocar';
    RETURN;
  END IF;
  v_def := pg_get_functiondef('public.get_overdue_tasks(uuid,integer)'::regprocedure);
  v_def := replace(v_def,
    'WHERE COALESCE(i.follow_up_date::date, i.data_followup::date) < CURRENT_DATE',
    'WHERE COALESCE(i.follow_up_date, (i.data_followup AT TIME ZONE ''UTC''::text)::date) < CURRENT_DATE');
  v_def := replace(v_def,
    'WHERE r.reminder_date::date < CURRENT_DATE AND COALESCE(r.is_completed, false) = false',
    'WHERE (r.reminder_date AT TIME ZONE ''UTC''::text)::date < CURRENT_DATE AND COALESCE(r.is_completed, false) = false');
  IF v_def NOT LIKE '%AT TIME ZONE ''UTC''::text)::date) < CURRENT_DATE%' OR v_def NOT LIKE '%(r.reminder_date AT TIME ZONE ''UTC''::text)::date < CURRENT_DATE%' THEN
    RAISE EXCEPTION 'get_overdue_tasks: texto do WHERE mudou; revisar a troca antes de aplicar';
  END IF;
  EXECUTE v_def;
END $rpc$;

ANALYZE public.interactions;
ANALYZE public.reminders;
ANALYZE public.health_alerts;
ANALYZE public.companies;
