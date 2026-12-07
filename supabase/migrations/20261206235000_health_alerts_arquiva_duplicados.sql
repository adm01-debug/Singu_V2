-- UP MIGRATION
-- Descrição: limpa o acúmulo de alertas de saúde repetidos SEM apagar nada.
--
-- Causa (edge check-health-alerts, cron `singu-edge-check-health-alerts`, toda hora :17):
-- as consultas da edge vinham truncadas em 1.000 linhas pelo PostgREST; a deduplicação de 24 h
-- não enxergava a maioria dos alertas e criava ≈500 repetidos por hora (169.502 linhas para
-- ≈1.000 contatos em 06/12/2026). A edge corrigida (mesma PR) não repete alerta aberto.
--
-- Esta migration:
--  1. cria `arquivado_em` (quando o alerta foi arquivado pela limpeza, para distinguir de
--     "dispensado pelo usuário" e permitir desfazer);
--  2. mantém só o alerta ABERTO mais recente por usuário+contato+tipo; os demais abertos viram
--     dispensados (`dismissed = true`) com `arquivado_em` preenchido — a tela já lê só os não
--     dispensados (src/hooks/useHealthAlerts.ts);
--  3. arquiva os abertos de contato excluído ou cujo dono não existe em auth.users;
--  4. cria índice único parcial: no máximo 1 alerta aberto por usuário+contato+tipo.
-- Nenhuma linha é apagada. Idempotente: rodar de novo não muda nada.

ALTER TABLE public.health_alerts ADD COLUMN IF NOT EXISTS arquivado_em timestamptz;

COMMENT ON COLUMN public.health_alerts.arquivado_em IS
  'Preenchido quando o alerta foi arquivado automaticamente (duplicado, contato excluído ou sem dono). '
  'Arquivado também fica dismissed = true. Nulo = alerta normal. Nunca apagar alertas: arquivar.';

DO $$
DECLARE
  v_total bigint;
  v_abertos_antes bigint;
  v_duplicados bigint;
  v_sem_contato bigint;
  v_abertos_depois bigint;
BEGIN
  SELECT count(*), count(*) FILTER (WHERE NOT dismissed)
    INTO v_total, v_abertos_antes
    FROM public.health_alerts;

  WITH ranqueado AS (
    SELECT id,
           row_number() OVER (
             PARTITION BY user_id, contact_id, alert_type
             ORDER BY created_at DESC, id DESC
           ) AS posicao
      FROM public.health_alerts
     WHERE NOT dismissed
  )
  UPDATE public.health_alerts h
     SET dismissed = true,
         arquivado_em = now()
    FROM ranqueado r
   WHERE h.id = r.id
     AND r.posicao > 1;
  GET DIAGNOSTICS v_duplicados = ROW_COUNT;

  UPDATE public.health_alerts h
     SET dismissed = true,
         arquivado_em = now()
   WHERE NOT h.dismissed
     AND (
       EXISTS (SELECT 1 FROM public.contacts c WHERE c.id = h.contact_id AND c.deleted_at IS NOT NULL)
       OR NOT EXISTS (SELECT 1 FROM auth.users u WHERE u.id = h.user_id)
     );
  GET DIAGNOSTICS v_sem_contato = ROW_COUNT;

  SELECT count(*) FILTER (WHERE NOT dismissed) INTO v_abertos_depois FROM public.health_alerts;

  RAISE NOTICE 'health_alerts: total=% abertos_antes=% arquivados_duplicados=% arquivados_contato_excluido_ou_sem_dono=% abertos_depois=%',
    v_total, v_abertos_antes, v_duplicados, v_sem_contato, v_abertos_depois;
END $$;

CREATE UNIQUE INDEX IF NOT EXISTS ux_health_alerts_um_aberto_por_contato
  ON public.health_alerts (user_id, contact_id, alert_type)
  WHERE NOT dismissed;

-- DOWN MIGRATION (Rollback)
-- Devolve os arquivados ao estado anterior (abertos) e remove o índice e a coluna.
/*
DROP INDEX IF EXISTS public.ux_health_alerts_um_aberto_por_contato;
UPDATE public.health_alerts SET dismissed = false WHERE arquivado_em IS NOT NULL;
ALTER TABLE public.health_alerts DROP COLUMN IF EXISTS arquivado_em;
*/
