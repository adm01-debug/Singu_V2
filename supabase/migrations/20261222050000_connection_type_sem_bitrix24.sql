-- FNC-007: o Bitrix24 foi descomissionado em 21/12/2026 (PR #914) e nao existe mais
-- nenhuma tela, edge ou teste que grave connection_type = 'bitrix24'.
-- Conferido em producao (22/12/2026): connection_configs tem 0 linhas.
ALTER TABLE public.connection_configs
  DROP CONSTRAINT IF EXISTS connection_configs_connection_type_check;

ALTER TABLE public.connection_configs
  ADD CONSTRAINT connection_configs_connection_type_check
  CHECK (connection_type = ANY (ARRAY['supabase_external'::text, 'n8n'::text, 'mcp_claude'::text, 'custom'::text]));
