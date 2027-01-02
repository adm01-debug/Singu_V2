-- Volta de 20261224170000_vak_update_policy_ausente: tira as duas policies de UPDATE que ela criou.
-- E o estado anterior real (as duas nao existiam em producao).
-- ATENCAO: e este mesmo estado que 20261224130100_historico_append_only_remove_policies quer manter.
-- Se as duas entrarem, esta volta desfaz aquela. Nao aplicar as duas juntas.
DO $v$
BEGIN
  IF EXISTS (SELECT 1 FROM pg_policies WHERE schemaname='public' AND tablename='vak_analysis_history'
              AND policyname='Users can update their own vak_analysis_history') THEN
    DROP POLICY "Users can update their own vak_analysis_history" ON public.vak_analysis_history;
  END IF;
  IF EXISTS (SELECT 1 FROM pg_policies WHERE schemaname='public' AND tablename='metaprogram_analysis'
              AND policyname='Users can update their own metaprogram_analysis') THEN
    DROP POLICY "Users can update their own metaprogram_analysis" ON public.metaprogram_analysis;
  END IF;
  RAISE NOTICE 'volta: policies de UPDATE de vak_analysis_history e metaprogram_analysis retiradas (a validacao VAK volta a falhar)';
END $v$;
