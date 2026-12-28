-- ============================================================================
-- SI-02 | Helpers de evento: nome de campo qualificado e EXECUTE de volta
--
-- CAUSA 1 (medida no Postgres 17.6 do banco descartavel, 28/12/2026)
--   public.fn_evento_empresa_dados(companies) e
--   public.fn_evento_contato_dados(contacts), criadas em 20261209190000,
--   acessavam os campos do argumento composto como `p_row.campo`. Em funcao
--   esse acesso nao e resolvido como coluna da variavel: o Postgres so aceita
--   a forma qualificada `(p_row).campo`. Com `p_row.campo` em SQL comum sai
--   `missing FROM-clause entry for table "p_row"`; dentro do corpo da funcao
--   a falha aparece como plano invalido.
--
-- CAUSA 2 -- a que realmente derruba o cluster
--   20261213120000_helpers_de_evento_sem_execute_publico.sql revogou EXECUTE
--   destas duas funcoes de PUBLIC, anon e authenticated, justificado como
--   "helper de gatilho nao e RPC publica". Com a ACL revogada, a chamada feita
--   por `authenticated` nao gera erro de permissao: o backend termina com
--   signal 11. Minimo reproduzivel, sem RLS e sem depender do corpo:
--
--     CREATE FUNCTION public.zz(p public.companies) RETURNS int
--       LANGUAGE sql IMMUTABLE AS $b$ SELECT 1 $b$;
--     REVOKE EXECUTE ON FUNCTION public.zz(public.companies)
--       FROM PUBLIC, anon, authenticated;
--     BEGIN; SET LOCAL ROLE authenticated;
--     SELECT public.zz(ROW(c.*)::public.companies) FROM public.companies c;
--     ROLLBACK;
--     -- LOG: server process ... terminated by signal 11: Segmentation fault
--
--   Controles medidos na mesma sessao:
--     - mesmo corpo SEM o REVOKE (EXECUTE concedido a authenticated): OK;
--     - funcao de argumento primitivo sem EXECUTE: erro limpo
--       `permission denied for function`, sem queda;
--     - funcao de argumento em tipo composto puro (CREATE TYPE) sem EXECUTE:
--       mesma mensagem limpa, sem queda;
--     - SECURITY DEFINER com EXECUTE revogado: tambem cai.
--   Ou seja: a queda acontece quando o papel nao tem EXECUTE e o argumento e o
--   tipo composto de uma TABELA. E bug do servidor, nao do corpo da funcao --
--   mexer em `p_row.campo` nunca ia resolver.
--
--   O gatilho z_eventos_cadastro_companies / z_eventos_cadastro_contacts e
--   SECURITY DEFINER e roda como `postgres`, que nao foi alvo do REVOKE; por
--   isso producao nao caiu em uso normal. A queda aparece em qualquer caminho
--   que chame o helper com papel sujeito a RLS -- teste, script, funcao nova
--   ou um SELECT de diagnostico -- e um backend derrubado reinicia o cluster e
--   mata o CI inteiro.
--
-- CORRECAO
--   (a) devolve EXECUTE a anon e authenticated, que e o estado anterior a
--       20261213120000. O argumento `public.companies`/`public.contacts` so
--       pode ser montado com colunas que o chamador ja consegue ler da tabela,
--       entao conceder EXECUTE nao aumenta superficie de leitura;
--   (b) troca `p_row.campo` por `(p_row).campo` nos dois corpos, que e a forma
--       que o Postgres resolve de fato para argumento composto;
--   (c) mantem LANGUAGE sql, IMMUTABLE, SET search_path = '' e
--       coalesce/nullif no corpo: nada disso causa a queda (os controles
--       acima rodaram com search_path vazio e linguagem sql).
--
-- Reversao: ver rodape.
-- ============================================================================

CREATE OR REPLACE FUNCTION public.fn_evento_empresa_dados(p_row public.companies)
RETURNS jsonb
LANGUAGE sql
IMMUTABLE
SET search_path = ''
AS $body$
  SELECT jsonb_strip_nulls(jsonb_build_object(
    'cnpj', nullif(regexp_replace((p_row).cnpj, '\D', '', 'g'), ''),
    'cnpj_base', (p_row).cnpj_base,
    'razao_social', (p_row).razao_social,
    'nome_fantasia', (p_row).nome_fantasia,
    'nome_crm', (p_row).nome_crm,
    'removida_em', (p_row).deleted_at,
    'versao_registro', (p_row).version
  ));
$body$;

CREATE OR REPLACE FUNCTION public.fn_evento_contato_dados(p_row public.contacts)
RETURNS jsonb
LANGUAGE sql
IMMUTABLE
SET search_path = ''
AS $body$
  SELECT jsonb_strip_nulls(jsonb_build_object(
    'nome_completo', (p_row).full_name,
    'primeiro_nome', (p_row).first_name,
    'ultimo_nome', (p_row).last_name,
    'apelido', (p_row).apelido,
    'nome_tratamento', (p_row).nome_tratamento,
    'cargo', coalesce((p_row).role_title, (p_row).cargo),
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
  ));
$body$;

-- (a) Desfaz o REVOKE de 20261213120000. Este GRANT e o que impede o signal 11.
GRANT EXECUTE ON FUNCTION public.fn_evento_empresa_dados(public.companies) TO anon, authenticated;
GRANT EXECUTE ON FUNCTION public.fn_evento_contato_dados(public.contacts) TO anon, authenticated;

COMMENT ON FUNCTION public.fn_evento_empresa_dados(public.companies) IS
  'SI-02: identidade da empresa no evento. Sem inteligencia interna (DISC/VAK, lead_score, notes). Nao revogar EXECUTE de authenticated: com argumento composto de tabela, o Postgres 17 cai com signal 11 em vez de negar.';

COMMENT ON FUNCTION public.fn_evento_contato_dados(public.contacts) IS
  'SI-02: identidade e canais do contato. Sem CPF, nascimento, notas pessoais nem perfil comportamental. Nao revogar EXECUTE de authenticated: com argumento composto de tabela, o Postgres 17 cai com signal 11 em vez de negar.';

-- ============================================================================
-- Reversao:
--   REVOKE EXECUTE ON FUNCTION public.fn_evento_empresa_dados(public.companies) FROM anon, authenticated;
--   REVOKE EXECUTE ON FUNCTION public.fn_evento_contato_dados(public.contacts) FROM anon, authenticated;
--   ATENCAO: a reversao reintroduz o signal 11. Ver 20261213120000.
-- ============================================================================