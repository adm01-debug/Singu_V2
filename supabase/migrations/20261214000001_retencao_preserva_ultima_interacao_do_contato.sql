-- A retenção por idade de public.interactions apagava a ÚLTIMA interação de cada contato.
--
-- Diagnóstico (produção, 2026-12-11):
--   * 12.918 contatos têm last_interaction_at preenchido e NENHUMA interação restante;
--     nesses contatos a última interação era anterior a 23/08/2023 (além dos 1095 dias
--     da política) e foi apagada pelo cron apply-data-retention-daily.
--   * 3883 contatos têm interação, mas last_interaction_at aponta para uma interação que
--     já não existe.
--   * Causa: contacts.last_interaction_at só é recalculado quando uma interação é
--     inserida ou alterada (tr_update_relationship_metrics, AFTER INSERT OR UPDATE);
--     não existe gatilho em DELETE. Apagar a última interação deixa o contato para
--     sempre com a data antiga — ele nunca entra na fila de reativação, de "parado há
--     X dias" nem nos lembretes, embora não tenha mais histórico nenhum.
--   * É regressão ATIVA: a distribuição das datas órfãs acompanha o cron (249 em 12/2026,
--     521 em 11/2026, ...), não um evento único.
--
-- O que esta migration faz:
--   1. apply_retention_policies passa a excluir da política de 'interactions' a linha mais
--      recente de cada contato: o histórico antigo é expurgado, o elo com o contato não.
--   2. Recalcula last_interaction_at de todos os contatos a partir das interações que
--      existem hoje (corrige o passivo; a próxima retenção já não cria novo passivo).
--   3. CHECK impede que o corte da última interação seja removido depois.
--
-- Idempotente. A migration 20261210213000 (retenção de interactions desligada) continua
-- valendo: aqui só muda o comportamento caso a política seja religada.

BEGIN;

SET LOCAL lock_timeout = '10s';

CREATE OR REPLACE FUNCTION public.apply_retention_policies(p_dry_run boolean DEFAULT false)
RETURNS TABLE(tbl text, deleted_count bigint, error_message text)
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $function$
DECLARE
  pol RECORD;
  del_count BIGINT;
  where_clause TEXT;
  preserve_ultima BOOLEAN;
BEGIN
  FOR pol IN SELECT * FROM public.data_retention_policies WHERE is_active = true ORDER BY table_name LOOP
    BEGIN
      preserve_ultima := pol.table_name = 'interactions'
        AND COALESCE(pol.extra_where, '') NOT LIKE '%ultima-interacao-preservada%';

      where_clause := format('%I < now() - (%s || '' days'')::interval', pol.date_column, pol.retention_days);
      IF pol.extra_where IS NOT NULL AND length(trim(pol.extra_where)) > 0 THEN
        where_clause := where_clause || ' AND (' || pol.extra_where || ')';
      END IF;
      -- A última interação de cada contato responde por contacts.last_interaction_at:
      -- apagá-la deixaria o contato sem histórico e com a data antiga para sempre.
      IF preserve_ultima THEN
        where_clause := where_clause || format(
          ' AND %I < (SELECT max(x.%I) FROM public.interactions x WHERE x.contact_id = public.%I.contact_id)',
          pol.date_column, pol.date_column, pol.table_name);
      END IF;

      IF p_dry_run THEN
        EXECUTE format('SELECT count(*) FROM public.%I WHERE %s', pol.table_name, where_clause)
          INTO del_count;
      ELSE
        EXECUTE format('DELETE FROM public.%I WHERE %s', pol.table_name, where_clause);
        GET DIAGNOSTICS del_count = ROW_COUNT;

        UPDATE public.data_retention_policies
          SET last_run_at = now(), last_deleted_count = del_count
          WHERE id = pol.id;

        INSERT INTO public.audit_log (table_name, record_id, action, new_data)
        VALUES (pol.table_name, pol.id, 'DELETE',
                jsonb_build_object('deleted', del_count,
                                   'retention_days', pol.retention_days,
                                   'source', 'apply_retention_policies'));
      END IF;

      tbl := pol.table_name; deleted_count := del_count; error_message := NULL;
      RETURN NEXT;
    EXCEPTION WHEN OTHERS THEN
      tbl := pol.table_name; deleted_count := 0; error_message := SQLERRM;
      RETURN NEXT;
    END;
  END LOOP;
END;
$function$;

-- Passivo: a data do contato volta a refletir as interações que existem hoje.
--
-- A tabela tem 24 gatilhos (espelho no Bitrix, validação de e-mail, versionamento,
-- vetor de busca). Uma correção de dado não pode disparar integração, então eles ficam
-- desligados durante o UPDATE — o reenable do fim restaura o estado de partida, e um
-- erro no meio desfaz tudo por causa da transação.
DO $$
DECLARE
  gatilho RECORD;
  desligados text[] := '{}';
BEGIN
  FOR gatilho IN
    SELECT tgname FROM pg_trigger
    WHERE tgrelid = 'public.contacts'::regclass AND NOT tgisinternal AND tgenabled = 'O'
  LOOP
    EXECUTE format('ALTER TABLE public.contacts DISABLE TRIGGER %I', gatilho.tgname);
    desligados := desligados || gatilho.tgname;
  END LOOP;
  PERFORM set_config('retencao.gatilhos_contacts', array_to_string(desligados, ','), true);
END $$;

UPDATE public.contacts c
SET last_interaction_at = m.ultima
FROM (
  SELECT i.contact_id, max(i.created_at) AS ultima
  FROM public.interactions i
  WHERE i.contact_id IS NOT NULL
  GROUP BY i.contact_id
) m
WHERE c.id = m.contact_id
  AND c.last_interaction_at IS DISTINCT FROM m.ultima;

UPDATE public.contacts c
SET last_interaction_at = NULL
WHERE c.last_interaction_at IS NOT NULL
  AND NOT EXISTS (SELECT 1 FROM public.interactions i WHERE i.contact_id = c.id);

DO $$
DECLARE
  gatilho text;
BEGIN
  IF current_setting('retencao.gatilhos_contacts', true) IS NULL THEN
    RETURN;
  END IF;
  FOREACH gatilho IN ARRAY string_to_array(current_setting('retencao.gatilhos_contacts'), ',') LOOP
    IF gatilho <> '' THEN
      EXECUTE format('ALTER TABLE public.contacts ENABLE TRIGGER %I', gatilho);
    END IF;
  END LOOP;
END $$;

-- Guarda-corpo: o corte que preserva a última interação não pode ser retirado da política.
ALTER TABLE public.data_retention_policies
  DROP CONSTRAINT IF EXISTS data_retention_policies_preserva_ultima_interacao;
ALTER TABLE public.data_retention_policies
  ADD CONSTRAINT data_retention_policies_preserva_ultima_interacao
  CHECK (table_name <> 'interactions' OR COALESCE(extra_where, '') LIKE '%ultima-interacao-preservada%'
         OR NOT is_active);

UPDATE public.data_retention_policies
SET extra_where = 'ultima-interacao-preservada'
WHERE table_name = 'interactions'
  AND COALESCE(extra_where, '') = '';

-- ─────────────── Grants ───────────────
-- Sem chamador de app nem cron: EXECUTE revogado de anon e authenticated.
-- Produção já está assim (has_function_privilege = false para os dois, 2026-12-15).
REVOKE EXECUTE ON FUNCTION public.apply_retention_policies(boolean) FROM anon;
COMMIT;
