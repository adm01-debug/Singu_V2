-- UP MIGRATION
-- Descricao: importacao dos leads do Bitrix24 (scripts/bitrix/importar_leads_bitrix.py).
--   1. leads.bitrix_lead_id: chave de idempotencia (um lead do Bitrix = no maximo um lead no Singu).
--   2. lead_sources: origens do Bitrix que nao tem equivalente no Singu. As demais sao mapeadas
--      para as 10 que ja existem (WhatsApp, Email Marketing, Google Ads, LinkedIn, Indicacao,
--      Evento, Site).
--
-- Idempotente: ADD COLUMN IF NOT EXISTS, CREATE UNIQUE INDEX IF NOT EXISTS, ON CONFLICT DO NOTHING.
-- Nao cria tabela, policy nem funcao: a coluna herda as policies de public.leads.

ALTER TABLE public.leads ADD COLUMN IF NOT EXISTS bitrix_lead_id integer;

COMMENT ON COLUMN public.leads.bitrix_lead_id IS
  'ID do lead no Bitrix24 (crm.lead). Preenchido so na importacao; unico quando preenchido.';

CREATE UNIQUE INDEX IF NOT EXISTS leads_bitrix_lead_id_key
  ON public.leads (bitrix_lead_id) WHERE bitrix_lead_id IS NOT NULL;

INSERT INTO public.lead_sources (nome, categoria, descricao) VALUES
  ('Prospecção SDR', 'outbound', 'Bitrix24: Prospecção | Comercial | SDR (WEBFORM)'),
  ('Prospecção Closer', 'outbound', 'Bitrix24: PROSPECÇÃO | COMERCIAL | CLOSER (3)'),
  ('Prospecção Agente IA', 'outbound', 'Bitrix24: PROSPECÇÃO | AGENTE IA (4)'),
  ('SMS', 'inbound', 'Bitrix24: MARKETING | SMS (1)'),
  ('Guias e Portais', 'pago', 'Bitrix24: PUBLICIDADE | GUIAS E PORTAIS (2)'),
  ('Instagram', 'pago', 'Bitrix24: Publicidade | Instagram (RC_GENERATOR)'),
  ('Google Orgânico', 'inbound', 'Bitrix24: Orgânico | Google (CALLBACK)')
ON CONFLICT (nome) DO NOTHING;

-- DOWN MIGRATION (rollback manual; so depois de remover os leads importados)
-- DELETE FROM public.lead_sources s
--  WHERE s.nome IN ('Prospecção SDR','Prospecção Closer','Prospecção Agente IA','SMS',
--                   'Guias e Portais','Instagram','Google Orgânico')
--    AND NOT EXISTS (SELECT 1 FROM public.leads l WHERE l.source_id = s.id);
-- DROP INDEX IF EXISTS public.leads_bitrix_lead_id_key;
-- ALTER TABLE public.leads DROP COLUMN IF EXISTS bitrix_lead_id;
