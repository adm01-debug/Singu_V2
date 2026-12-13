-- ============================================================================
-- SI-02 | Helpers do barramento de cadastro deixam de ser RPC publica
--
-- Causa: fn_evento_empresa_dados(companies), fn_evento_contato_dados(contacts)
-- e fn_evento_cadastro_em_carga() foram criadas em 20261209190000 com o grant
-- padrao do Postgres (EXECUTE para PUBLIC). Como toda funcao nasce com EXECUTE
-- para PUBLIC, anon herdou o privilegio e o gate
-- tests/rls/functions_authenticated_allowlist.sql passou a falhar:
--
--   anon executa funcao(oes) fora da allowlist publica:
--   fn_evento_cadastro_em_carga(), fn_evento_contato_dados(p_row contacts),
--   fn_evento_empresa_dados(p_row companies)
--
-- Efeito real: sao helpers puros (IMMUTABLE/STABLE, sem SECURITY DEFINER) que
-- apenas serializam a linha recebida, entao nao vazam dado de terceiro. Mesmo
-- assim, superficie de RPC publica sem necessidade contradiz a allowlist e
-- mantem o CI vermelho para todos os agentes.
--
-- Quem precisa de EXECUTE: apenas os gatilhos SECURITY DEFINER
-- trg_companies_eventos_cadastro / trg_contacts_eventos_cadastro, que rodam
-- como o dono da tabela. Ninguem em src/ nem em supabase/functions chama estas
-- funcoes.
--
-- Sem mudanca de comportamento para o app: nenhum chamador de cliente.
-- Reversao: ver rodape.
-- ============================================================================

REVOKE EXECUTE ON FUNCTION public.fn_evento_cadastro_em_carga() FROM PUBLIC, anon, authenticated;
REVOKE EXECUTE ON FUNCTION public.fn_evento_empresa_dados(public.companies) FROM PUBLIC, anon, authenticated;
REVOKE EXECUTE ON FUNCTION public.fn_evento_contato_dados(public.contacts) FROM PUBLIC, anon, authenticated;

-- Os gatilhos rodam como dono da tabela e nao dependem destes grants; o grant
-- explicito abaixo garante o caminho mesmo se o owner da tabela mudar.
DO $$
BEGIN
  IF EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'postgres') THEN
    GRANT EXECUTE ON FUNCTION public.fn_evento_cadastro_em_carga() TO postgres;
    GRANT EXECUTE ON FUNCTION public.fn_evento_empresa_dados(public.companies) TO postgres;
    GRANT EXECUTE ON FUNCTION public.fn_evento_contato_dados(public.contacts) TO postgres;
  END IF;
END $$;

-- ============================================================================
-- Reversao:
--   GRANT EXECUTE ON FUNCTION public.fn_evento_cadastro_em_carga() TO PUBLIC;
--   GRANT EXECUTE ON FUNCTION public.fn_evento_empresa_dados(public.companies) TO PUBLIC;
--   GRANT EXECUTE ON FUNCTION public.fn_evento_contato_dados(public.contacts) TO PUBLIC;
-- ============================================================================
