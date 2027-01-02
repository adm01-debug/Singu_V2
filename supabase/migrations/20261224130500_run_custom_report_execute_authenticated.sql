-- run_custom_report(p_report_id uuid) e a unica das quatro funcoes de resumo com defeito real em
-- producao: ela existe, o corpo esta correto, mas `authenticated` nao tem EXECUTE
-- (verificado com has_function_privilege('authenticated', oid, 'EXECUTE') = false,
-- 2026-12-24). As outras tres (suggest_triggers_for_contact, get_notification_summary,
-- generate_daily_digest) ja responderam a chamada real com o corpo e o grant corretos.
--
-- Origem: a migration 20261209160000 consertou o corpo, mas o EXECUTE foi revogado em
-- 20260723103825 e nunca reconcedido. Quem chama a RPC recebe 42501
-- "permission denied for function run_custom_report".
--
-- A funcao e SECURITY DEFINER e confere o dono dentro do corpo (_user_id); o grant
-- abaixo vale so para `authenticated`, nao para anon.
-- Registra, no primeiro aplicar, quem executava antes: a volta devolve exatamente isso.
CREATE TABLE IF NOT EXISTS public._historico_volta (chave text PRIMARY KEY, valor text, criado_em timestamptz DEFAULT now());
-- Tabela interna de registro da volta: so service_role enxerga. Fechada na criacao (o conferente
-- acusa "tabela sem protecao de linha" quando ela nasce aberta).
ALTER TABLE public._historico_volta ENABLE ROW LEVEL SECURITY;
DROP POLICY IF EXISTS _historico_volta_servico ON public._historico_volta;
CREATE POLICY _historico_volta_servico ON public._historico_volta
  FOR ALL TO service_role USING (true) WITH CHECK (true);
REVOKE ALL ON TABLE public._historico_volta FROM PUBLIC, anon, authenticated;
GRANT SELECT, INSERT, UPDATE, DELETE ON TABLE public._historico_volta TO service_role;
INSERT INTO public._historico_volta (chave, valor)
-- So as entradas de EXECUTE (privilegiadof = 'EXECUTE'): aclexplode devolve tambem as linhas de
-- REFERENCES/TRIGGER/MAINTAIN, e o GRANT da volta virava invalido. E agrega por papel, sem
-- DISTINCT: com DISTINCT o string_agg sobre a mesma expressao descarta papel que repete nome,
-- e o registro saia so com o dono ("postgres"), perdendo authenticated e service_role.
SELECT 'run_custom_report_execute',
       coalesce(string_agg(quote_ident((grantee::regrole)::text), ',' ORDER BY quote_ident((grantee::regrole)::text)), '-')
  FROM aclexplode(coalesce((SELECT proacl FROM pg_proc WHERE oid = 'public.run_custom_report(uuid)'::regprocedure), acldefault('f', (SELECT proowner FROM pg_proc WHERE oid = 'public.run_custom_report(uuid)'::regprocedure)))) AS a(grantor, grantee, privilege_type, is_grantable)
 WHERE privilege_type = 'EXECUTE'
   AND grantee <> 0
 ON CONFLICT (chave) DO NOTHING;
REVOKE ALL ON FUNCTION public.run_custom_report(p_report_id uuid) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.run_custom_report(p_report_id uuid) TO authenticated;  -- [singu-idem]
