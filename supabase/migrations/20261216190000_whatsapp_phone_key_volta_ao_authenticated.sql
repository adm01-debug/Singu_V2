-- whatsapp_phone_key volta a ser executavel pelo role que le o cadastro.
--
-- Sintoma (CI, 15/12/2026, run 49624193875 da PR #859): a fixture
-- `contact_relations_owner_scope.sql` falhou com
--   ERROR: permission denied for function whatsapp_phone_key
-- ao rodar `INSERT INTO public.contact_phones(contact_id,numero)` como role
-- `authenticated` (fixture nova, linha 180). Na mesma matriz as insercoes de telefone
-- das demais fixtures seguiram OK, entao a ACL so aparece quando o INSERT precisa
-- avaliar policy que consulta a tabela.
--
-- Causa: 20261207090000 (Zapp Web) criou a funcao com
--   REVOKE ALL ON FUNCTION public.whatsapp_phone_key(text) FROM PUBLIC, anon, authenticated;
--   GRANT EXECUTE ON FUNCTION public.whatsapp_phone_key(text) TO service_role;
-- A funcao e pura (recebe o numero, devolve DDD + 8 ultimos digitos) e a partir de
-- 20261213234000 e chamada por um indice de expressao em contact_phones. Quando a
-- policy RESTRICTIVE de dado pessoal consulta esse indice, a avaliacao da expressao
-- acontece no contexto de quem executa a query e o EXECUTE e checado para esse role.
--
-- O que muda: EXECUTE de `authenticated` (e so dele; `anon` continua sem). A funcao
-- recebe um unico texto e nao le nada: nao expoe dado nenhum.
--
-- Nao muda: assinatura, corpo, IMMUTABLE, search_path, o indice
-- idx_contact_phones_whatsapp_key nem qualquer policy.
--
-- Idempotente (GRANT repetido nao acumula permissao).
-- Reversao: ver rodape.

DO $grant$
BEGIN
  IF to_regprocedure('public.whatsapp_phone_key(text)') IS NULL THEN
    RAISE EXCEPTION 'pre-condicao: public.whatsapp_phone_key(text) ausente (aplicar 20261207090000 antes)';
  END IF;
END
$grant$;

GRANT EXECUTE ON FUNCTION public.whatsapp_phone_key(text) TO authenticated;

-- ============================================================================
-- Reversao (DOWN MIGRATION):
--   REVOKE EXECUTE ON FUNCTION public.whatsapp_phone_key(text) FROM authenticated;
-- Voltar atras reintroduz o `permission denied` da fixture.
-- ============================================================================
