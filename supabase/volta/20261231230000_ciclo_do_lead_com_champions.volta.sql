-- Volta de 20261231230000_ciclo_do_lead_com_champions.
-- A ida cria lead_repasses, as colunas de atribuicao em lead_entradas, oito funcoes e cinco gatilhos do ciclo do
-- lead com o Champions. A volta derruba gatilhos, funcoes e tabela. As colunas de atribuicao ficam em vez de cair:
-- A volta recusa antes de tudo se essas colunas tiverem entrega, repasse ou volta registrada.
-- Como rodar: psql -v ON_ERROR_STOP=1 --single-transaction -f <este arquivo>

BEGIN;

DROP TRIGGER IF EXISTS trg_leads_movimento_vendedor ON public.leads;
DROP TRIGGER IF EXISTS trg_lead_entradas_movimento_triagem ON public.lead_entradas;
DROP TRIGGER IF EXISTS trg_lead_entradas_movimento_entrada ON public.lead_entradas;

DROP FUNCTION IF EXISTS public.fn_evento_inbox_reprocessar(uuid);
DROP FUNCTION IF EXISTS public.eventos_tratador_do_sistema();
DROP FUNCTION IF EXISTS public.leads_publicar_pendentes();
DROP FUNCTION IF EXISTS public.fn_lead_responder_repasse(text);
DROP FUNCTION IF EXISTS public.fn_evento_inbox_aplicar_repasse(evento_inbox);
DROP FUNCTION IF EXISTS public.fn_lead_movimento_triagem();
DROP FUNCTION IF EXISTS public.fn_lead_movimento_vendedor();
DROP FUNCTION IF EXISTS public.fn_lead_movimento_entrada();
DROP FUNCTION IF EXISTS public.fn_lead_publicar_atribuicao(uuid, text, boolean);
DROP FUNCTION IF EXISTS public.fn_lead_publicar_fila(uuid, text, integer, text, uuid);
DO $g$ DECLARE r record; BEGIN
  FOR r IN SELECT p.oid::regprocedure AS s FROM pg_proc p
            WHERE p.pronamespace='public'::regnamespace AND p.proname='fn_instante_iso'
  LOOP EXECUTE format('DROP FUNCTION IF EXISTS %s', r.s); END LOOP;
END $g$;

DROP POLICY IF EXISTS lead_repasses_servico ON public.lead_repasses;

DO $g$
BEGIN
  IF to_regclass('public.lead_repasses') IS NULL THEN
    RETURN;
  END IF;
  IF EXISTS (SELECT 1 FROM public.lead_repasses) THEN
    RAISE EXCEPTION 'desfazer recusado: lead_repasses tem passagem registrada; apague o dado antes se for mesmo isso';
  END IF;
  DROP TABLE public.lead_repasses;
END $g$;

DO $g$ BEGIN
  IF to_regclass('public.lead_entradas') IS NOT NULL AND EXISTS (
    SELECT 1 FROM public.lead_entradas
     WHERE atribuicao_id IS NOT NULL OR atribuicao_anterior_id IS NOT NULL
        OR atribuicao_publicada_em IS NOT NULL OR volta <> 0
  ) THEN
    RAISE EXCEPTION 'desfazer recusado: lead_entradas tem entrega, repasse ou volta registrada; apague antes se for mesmo isso';
  END IF;
END $g$;

ALTER TABLE IF EXISTS public.lead_entradas DROP COLUMN IF EXISTS atribuicao_publicada_em;
ALTER TABLE IF EXISTS public.lead_entradas DROP COLUMN IF EXISTS atribuicao_anterior_id;
ALTER TABLE IF EXISTS public.lead_entradas DROP COLUMN IF EXISTS atribuicao_id;
ALTER TABLE IF EXISTS public.lead_entradas DROP COLUMN IF EXISTS volta;

COMMIT;
