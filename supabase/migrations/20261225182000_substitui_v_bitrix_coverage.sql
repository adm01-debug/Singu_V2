-- SUBSTITUICAO DO BITRIX24.
--
-- v_bitrix_coverage e a ultima dependencia estrutural do Bitrix no banco: uma view que so
-- agrega contacts (total / com_vinculo / sem_vinculo por bitrix_contact_id). O Bitrix24 nao
-- tem mais RPC, cron, edge function nem webhook (conferido em pg_proc, cron.job e
-- supabase/functions/). O dado bitrix_contact_id permanece como historico da migracao e
-- continua servindo a mesma metrica de cobertura — so deixa de viver num nome do fornecedor.
--
-- A tela de Qualidade Cadastral passa a ler v_cobertura_vinculo_legado. A view antiga e
-- mantida por uma release como ponte (algum cliente/relatorio pode consultar direto) e sai
-- na migration seguinte, depois de conferido que ninguem mais le.
CREATE OR REPLACE VIEW public.v_cobertura_vinculo_legado
WITH (security_invoker = true) AS
SELECT count(*) AS total,
       count(*) FILTER (WHERE bitrix_contact_id IS NOT NULL) AS com_vinculo,
       count(*) FILTER (WHERE bitrix_contact_id IS NULL) AS sem_vinculo
FROM public.contacts c
WHERE deleted_at IS NULL;

REVOKE ALL ON public.v_cobertura_vinculo_legado FROM PUBLIC, anon;
GRANT SELECT ON public.v_cobertura_vinculo_legado TO authenticated, service_role;
