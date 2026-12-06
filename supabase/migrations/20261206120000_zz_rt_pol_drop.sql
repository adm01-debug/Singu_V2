-- Remove a tabela de teste zz_rt_pol (verificado no canonico em 2026-12-06:
-- era a unica tabela public sem RLS, resquicio de teste de reativacao).
-- Idempotente: nao falha se ja nao existir.
DROP TABLE IF EXISTS public.zz_rt_pol;
