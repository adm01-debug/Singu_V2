-- MARK-029 / FLX-03: o vocabulario de gatilho da UI precisa passar pelo CHECK.
--
-- Nurturing.tsx oferece tag_added, stage_changed, score_below e score_above, e o
-- motor de gatilhos (20261205210000_nurturing_motor_de_gatilhos.sql) avalia
-- exatamente esses quatro. Mas o CHECK de nurturing_workflows.trigger_type em
-- producao so aceita o vocabulario antigo (score_change, segment_change,
-- inactivity, event, manual, custom), entao criar qualquer workflow que nao seja
-- manual falhava com 23514 e o motor nunca tinha workflow para avaliar.
--
-- Aqui o CHECK passa a aceitar a UNIAO dos dois vocabularios: os quatro tipos
-- implementados pelo motor e os seis legados (que ficam validos para as linhas
-- ja existentes). Nenhuma linha e reescrita.

DO $$
DECLARE
  _constraint RECORD;
BEGIN
  -- O CHECK foi criado fora de migration, sem nome previsivel: derruba qualquer
  -- CHECK da tabela cuja definicao cite trigger_type.
  FOR _constraint IN
    SELECT conname
      FROM pg_constraint
     WHERE conrelid = 'public.nurturing_workflows'::regclass
       AND contype = 'c'
       AND pg_get_constraintdef(oid) ILIKE '%trigger_type%'
  LOOP
    EXECUTE format('ALTER TABLE public.nurturing_workflows DROP CONSTRAINT %I', _constraint.conname);
  END LOOP;

  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint
     WHERE conrelid = 'public.nurturing_workflows'::regclass
       AND conname = 'nurturing_workflows_trigger_type_check'
  ) THEN
    ALTER TABLE public.nurturing_workflows
      ADD CONSTRAINT nurturing_workflows_trigger_type_check
      CHECK (trigger_type = ANY (ARRAY[
        -- avaliados pelo motor de gatilhos (trigger em contacts)
        'tag_added'::text,
        'stage_changed'::text,
        'score_below'::text,
        'score_above'::text,
        -- legados mantidos para nao invalidar linhas existentes
        'score_change'::text,
        'segment_change'::text,
        'inactivity'::text,
        'event'::text,
        'manual'::text,
        'custom'::text
      ]));
  END IF;
END
$$;
