-- public tem ALTER DEFAULT PRIVILEGES concedendo EXECUTE a authenticated em toda
-- funcao nova. Por isso o REVOKE FROM PUBLIC de 20261206180000_upsert_company_from_champion
-- nao bastou: authenticated continuou com EXECUTE e o gate de RLS acusou a RPC
-- (tests/rls/functions_authenticated_allowlist.sql) fora da allowlist.
--
-- A RPC e o ponto de entrada do Promo Champions, chamada por edge function com
-- service_role autenticada por secret. Nenhum client chama direto.

REVOKE ALL ON FUNCTION public.upsert_company_from_champion(text, text, text, text, text) FROM authenticated, anon;
GRANT EXECUTE ON FUNCTION public.upsert_company_from_champion(text, text, text, text, text) TO service_role;
