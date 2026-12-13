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

DO $$
DECLARE
  v_sigs text[] := ARRAY[
    'public.fn_evento_cadastro_em_carga()',
    'public.fn_evento_empresa_dados(companies)',
    'public.fn_evento_contato_dados(contacts)'
  ];
  s text;
  v_tem_postgres boolean := EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'postgres');
BEGIN
  FOREACH s IN ARRAY v_sigs LOOP
    -- Guarda para banco que ainda nao recebeu 20261209190000.
    IF to_regprocedure(s) IS NULL THEN
      CONTINUE;
    END IF;
    EXECUTE format('REVOKE EXECUTE ON FUNCTION %s FROM PUBLIC, anon, authenticated', s);
    -- Os gatilhos sao SECURITY DEFINER e rodam como dono; o grant explicito
    -- mantem o caminho mesmo se o owner da tabela mudar.
    IF v_tem_postgres THEN
      EXECUTE format('GRANT EXECUTE ON FUNCTION %s TO postgres', s);
    END IF;
  END LOOP;
END $$;

-- ============================================================================
-- Reversao:
--   GRANT EXECUTE ON FUNCTION public.fn_evento_cadastro_em_carga() TO PUBLIC;
--   GRANT EXECUTE ON FUNCTION public.fn_evento_empresa_dados(public.companies) TO PUBLIC;
--   GRANT EXECUTE ON FUNCTION public.fn_evento_contato_dados(public.contacts) TO PUBLIC;
-- ============================================================================
