-- Volta de 20261231230000_ciclo_do_lead_com_champions.
-- A ida cria lead_repasses, as colunas de atribuicao em lead_entradas, oito funcoes e cinco gatilhos do ciclo do
-- lead com o Champions. A volta derruba gatilhos, funcoes e tabela. As colunas de atribuicao ficam em vez de cair:
-- guardam a entrega em vigor; se o ciclo voltar, o dado continua la. Dropar so apos conferir que estao vazias.
-- Como rodar: psql -v ON_ERROR_STOP=1 --single-transaction -f <este arquivo>

BEGIN;

DROP TRIGGER IF EXISTS trg_leads_movimento_vendedor ON public.leads;
DROP TRIGGER IF EXISTS trg_lead_entradas_movimento_triagem ON public.lead_entradas;
DROP TRIGGER IF EXISTS trg_lead_entradas_movimento_entrada ON public.lead_entradas;

DROP FUNCTION IF EXISTS public.fn_evento_inbox_reprocessar(uuid);
DROP FUNCTION IF EXISTS public.eventos_tratador_do_sistema();
DROP FUNCTION IF EXISTS public.leads_publicar_pendentes();
DROP FUNCTION IF EXISTS public.fn_lead_responder_repasse(text);
DROP FUNCTION IF EXISTS public.fn_evento_inbox_aplicar_repasse();
DROP FUNCTION IF EXISTS public.fn_lead_movimento_triagem();
DROP FUNCTION IF EXISTS public.fn_lead_movimento_vendedor();
DROP FUNCTION IF EXISTS public.fn_lead_movimento_entrada();
DROP FUNCTION IF EXISTS public.fn_lead_publicar_atribuicao(uuid, text, boolean);
DROP FUNCTION IF EXISTS public.fn_lead_publicar_fila(uuid, text, integer, text, uuid);
DROP FUNCTION IF EXISTS public.fn_instante_iso();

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

COMMIT;
