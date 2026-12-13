-- Realtime silenciosamente partido em 4 telas.
--
-- O front assina postgres_changes nas tabelas abaixo, mas nenhuma delas esta na
-- publication supabase_realtime. Resultado: o painel nunca recebe o evento e o
-- usuario so ve a mudanca depois de recarregar a pagina.
--
--   src/components/crm/CadenceRulesConfig.tsx:156        crm_cadence_rules (event *)
--   src/components/crm/RelationshipKPIsDashboard.tsx:197 crm_objection_intelligence (INSERT)
--   src/components/crm/RelationshipKPIsDashboard.tsx:212 neuro_behavioral_history (INSERT)
--   src/components/crm/RelationshipKPIsDashboard.tsx:182 stakeholder_alerts (INSERT)
--
-- As quatro tabelas tem RLS habilitado e policy de SELECT para o dono, que e o
-- que o Realtime respeita para entregar a linha.

DO $do$
DECLARE
  t text;
BEGIN
  FOREACH t IN ARRAY ARRAY['crm_cadence_rules','crm_objection_intelligence','neuro_behavioral_history','stakeholder_alerts']
  LOOP
    IF NOT EXISTS (
      SELECT 1 FROM pg_publication_tables
      WHERE pubname = 'supabase_realtime'
        AND schemaname = 'public'
        AND tablename = t
    ) THEN
      EXECUTE format('ALTER PUBLICATION supabase_realtime ADD TABLE public.%I', t);
    END IF;
  END LOOP;
END$do$;

-- Filtro por user_id com event '*' (UPDATE/DELETE) precisa da linha inteira no WAL.
ALTER TABLE public.crm_cadence_rules REPLICA IDENTITY FULL;
