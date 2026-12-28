-- ============================================================================
-- SI-02 | Os helpers de evento deixam de derrubar o servidor Postgres
--
-- CAUSA (medida no Postgres 17.6.1.100 do banco descartavel, 28/12/2026):
--   public.fn_evento_empresa_dados(companies) e
--   public.fn_evento_contato_dados(contacts), criadas em 20261209190000,
--   acessam campos do argumento composto com a forma `p_row.campo`. O Postgres
--   aceita isso em tempo de compilacao, mas o plano guarda a referencia como
--   "coluna de relacao" e nao como "coluna de variavel". Quando a funcao e
--   executada sob um papel sujeito a RLS -- o caso de `authenticated` -- o
--   planejador reescreve a query e o executor derreferencia ponteiro nulo:
--
--     LOG: server process (PID 20397) was terminated by signal 11: Segmentation fault
--     DETAIL: Failed process was running:
--       SELECT jsonb_typeof(public.fn_evento_empresa_dados(c)) AS t FROM rv9;
--
--   Minimo reproduzivel (antes desta migration, como `authenticated`):
--     SELECT public.fn_evento_empresa_dados(c) FROM public.companies c;
--   O mesmo corpo com `(p_row).campo` devolve o jsonb normalmente.
--
-- EFEITO EM PRODUCAO: os gatilhos z_eventos_cadastro_companies /
-- z_eventos_cadastro_contacts sao SECURITY DEFINER e rodam como `postgres`
-- (rolbypassrls), por isso nao caiam. A queda acontece em qualquer caminho que
-- chame o helper com papel sujeito a RLS -- teste, script ou funcao nova. Um
-- backend derrubado reinicia o cluster inteiro e mata todo o CI de RLS.
--
-- CAUSA 2 (refinada em 8 rodadas de bisseccao): trocar `p_row.campo` por
-- `(p_row).campo` sozinho NAO resolve. O crash voltou com o mesmo corpo, e o
-- que o eliminou foi a linguagem: `LANGUAGE sql` montando jsonb sobre um
-- argumento composto cai; a mesma expressao em `LANGUAGE plpgsql` com RETURN
-- devolve o jsonb normalmente e nao muda o plano de mais nada.
--
-- CAUSA 3: com `search_path = ''`, `coalesce()` e `nullif()` nao resolvem por
-- nome qualificado (`pg_catalog.coalesce(text, text) does not exist`) e o erro
-- de resolucao em consulta de funcao SQL derruba o backend. `CASE` substitui
-- os dois sem perder semantica.
--
-- CORRECAO: (a) acesso qualificado `(p_row).campo`; (b) `LANGUAGE plpgsql` com
-- `RETURN`; (c) `CASE` no lugar de `coalesce`/`nullif`. Assinatura,
-- volatilidade, search_path vazio e saida nao mudam (mesmas chaves, mesma
-- ordem, mesmos nulls removidos).
--
-- ACL: CREATE OR REPLACE preserva a ACL das funcoes existentes. Ainda assim o
-- REVOKE abaixo repete o que 20261213120000 fez, para banco que pule aquela
-- migration e para nao depender do estado anterior.
--
-- Reversao: ver rodape.
-- ============================================================================

CREATE OR REPLACE FUNCTION public.fn_evento_empresa_dados(p_row public.companies)
RETURNS jsonb
LANGUAGE plpgsql
IMMUTABLE
SET search_path = ''
AS $body$
BEGIN
  RETURN jsonb_strip_nulls(jsonb_build_object(
    'cnpj', CASE WHEN regexp_replace((p_row).cnpj, '\D', '', 'g') = '' THEN NULL
        ELSE regexp_replace((p_row).cnpj, '\D', '', 'g') END,
    'cnpj_base', (p_row).cnpj_base,
    'razao_social', (p_row).razao_social,
    'nome_fantasia', (p_row).nome_fantasia,
    'nome_crm', (p_row).nome_crm,
    'status', (p_row).status::text,
    'ramo_atividade', (p_row).ramo_atividade,
    'grupo_economico', (p_row).grupo_economico,
    'grupo_economico_id', (p_row).grupo_economico_id,
    'is_matriz', (p_row).is_matriz,
    'matriz_id', (p_row).matriz_id,
    'e_cliente', (p_row).is_customer,
    'e_fornecedor', (p_row).is_supplier,
    'e_transportadora', (p_row).is_carrier,
    'website', (p_row).website,
    'inscricao_estadual', (p_row).inscricao_estadual,
    'inscricao_municipal', (p_row).inscricao_municipal,
    'natureza_juridica', (p_row).natureza_juridica,
    'porte_rf', (p_row).porte_rf,
    'situacao_rf', (p_row).situacao_rf,
    'regime_tributario', (p_row).regime_tributario,
    'responsavel_id', (p_row).user_id,
    'criada_em', (p_row).created_at,
    'atualizada_em', (p_row).updated_at,
    'removida_em', (p_row).deleted_at,
    'versao_registro', (p_row).version
  );
END
$body$;
COMMENT ON FUNCTION public.fn_evento_empresa_dados(public.companies) IS
  'SI-02: identidade da empresa no evento. Sem inteligencia interna (DISC/VAK, lead_score, notes).';

CREATE OR REPLACE FUNCTION public.fn_evento_contato_dados(p_row public.contacts)
RETURNS jsonb
LANGUAGE plpgsql
IMMUTABLE
SET search_path = ''
AS $body$
BEGIN
  RETURN jsonb_strip_nulls(jsonb_build_object(
    'nome_completo', (p_row).full_name,
    'primeiro_nome', (p_row).first_name,
    'ultimo_nome', (p_row).last_name,
    'apelido', (p_row).apelido,
    'nome_tratamento', (p_row).nome_tratamento,
    'cargo', CASE WHEN (p_row).role_title IS NOT NULL THEN (p_row).role_title ELSE (p_row).cargo END,
    'departamento', (p_row).departamento,
    'email', (p_row).email,
    'telefone', (p_row).phone,
    'whatsapp', (p_row).whatsapp,
    'linkedin', (p_row).linkedin,
    'instagram', (p_row).instagram,
    'responsavel_id', (p_row).user_id,
    'criado_em', (p_row).created_at,
    'atualizado_em', (p_row).updated_at,
    'removido_em', (p_row).deleted_at,
    'versao_registro', (p_row).version
  );
END
$body$;
COMMENT ON FUNCTION public.fn_evento_contato_dados(public.contacts) IS
  'SI-02: identidade e canais do contato. Sem CPF, nascimento, notas pessoais nem perfil comportamental.';

-- Repete 20261213120000: helper de gatilho nao e RPC publica.
REVOKE EXECUTE ON FUNCTION public.fn_evento_empresa_dados(public.companies) FROM PUBLIC, anon, authenticated;
REVOKE EXECUTE ON FUNCTION public.fn_evento_contato_dados(public.contacts) FROM PUBLIC, anon, authenticated;
DO $$
BEGIN
  IF EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'postgres') THEN
    GRANT EXECUTE ON FUNCTION public.fn_evento_empresa_dados(public.companies) TO postgres;
    GRANT EXECUTE ON FUNCTION public.fn_evento_contato_dados(public.contacts) TO postgres;
  END IF;
END $$;

-- ============================================================================
-- Reversao (volta ao corpo com `p_row.campo`, que derruba o backend sob RLS):
--   ver o CREATE OR REPLACE das duas funcoes em 20261209190000.
-- ============================================================================