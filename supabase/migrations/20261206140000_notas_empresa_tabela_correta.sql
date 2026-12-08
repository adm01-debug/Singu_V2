-- =====================================================================
-- get_company_notes e search_notes passam a ler a tabela de notas real
-- =====================================================================
--
-- CAUSA
-- As duas funcoes leem `interactions` filtrando `i.tipo_interacao = 'nota'`
-- e devolvem `i.resumo_interacao` como nota. Nenhuma das duas colunas
-- existe em `interactions` (erro 42703 em toda chamada), e o filtro nao
-- teria sentido mesmo depois de renomeado: os valores reais de
-- `interactions.type` sao call, commercial, email, meeting, social,
-- system e whatsapp -- nao existe 'nota'. Renomear a coluna faria as duas
-- devolverem zero linha em silencio, o que e pior que o erro, porque a
-- tela mostraria "sem notas" em vez de falhar.
--
-- ONDE AS NOTAS MORAM DE VERDADE
-- `public.quick_notes` (company_id, user_id, content, note_type,
-- is_pinned, is_archived, created_at, updated_at), com FK para companies
-- e profiles. RLS ativa, com as 4 politicas por usuario autor
-- (`auth.uid() = user_id` em select, insert, update e delete).
-- `public.contact_notes` guarda o equivalente por contato (contact_id) e
-- nao tem vinculo com empresa, por isso fica fora destas duas funcoes.
--
-- O QUE MUDA
-- 1. get_company_notes(uuid, integer): mesma assinatura e mesmas colunas
--    de retorno; passa a ler quick_notes da empresa, ignora nota
--    arquivada, mostra a fixada primeiro e traz o autor de profiles.
-- 2. search_notes(text, integer): a primeira coluna deixa de se chamar
--    `interaction_id` e passa a `nota_id`, porque o id agora e de nota.
--    Trocar nome de coluna de retorno exige DROP + CREATE; os grants sao
--    restaurados logo em seguida, iguais aos de hoje
--    (authenticated e service_role).
--
-- SEGURANCA
-- As duas continuam SECURITY INVOKER (prosecdef = false), de proposito:
-- a RLS de quick_notes e por autor, entao cada usuario ve apenas as
-- proprias notas, como a tabela foi desenhada. Nao ha escalonamento.
--
-- IDEMPOTENCIA
-- CREATE OR REPLACE e DROP ... IF EXISTS: pode rodar quantas vezes
-- quiser. Em banco novo (preview/CI) cria as funcoes na forma correta.
--
-- ROLLBACK (volta ao estado de erro 42703, so se for necessario)
--   -- as definicoes antigas estao em
--   -- supabase/migrations/20261008120000_fix_frontend_rpcs_canonical.sql
--
-- FORA DE ESCOPO
-- A tela de notas: nao existe nenhuma hoje (nem `quick_notes` nem
-- `contact_notes` aparecem em src/ ou supabase/functions/). A aba de
-- notas da ficha da empresa depende de src/pages/EmpresaDetalhe.tsx,
-- arquivo que esta dentro da PR #508 e por isso nao pode ser tocado
-- agora.
-- =====================================================================

-- 1. Notas da empresa -------------------------------------------------

CREATE OR REPLACE FUNCTION public.get_company_notes(
  p_company_id uuid,
  p_limit integer DEFAULT 20
)
RETURNS TABLE(
  id uuid,
  nota text,
  vendedor_nome text,
  created_at timestamp with time zone
)
LANGUAGE sql
STABLE
SET search_path TO 'public'
AS $function$
  SELECT
    qn.id,
    qn.content::text AS nota,
    COALESCE(pr.full_name, pr.email)::text AS vendedor_nome,
    qn.created_at
  FROM quick_notes qn
  LEFT JOIN profiles pr ON pr.id = qn.user_id
  WHERE qn.company_id = p_company_id
    AND COALESCE(qn.is_archived, false) = false
  ORDER BY COALESCE(qn.is_pinned, false) DESC, qn.created_at DESC
  LIMIT p_limit;
$function$;

COMMENT ON FUNCTION public.get_company_notes(uuid, integer) IS
  'Notas da empresa em quick_notes, fixadas primeiro, sem as arquivadas. SECURITY INVOKER: a RLS por autor limita o resultado ao usuario logado.';

-- 2. Busca em notas ---------------------------------------------------
-- DROP + CREATE porque a primeira coluna de retorno muda de nome.

DROP FUNCTION IF EXISTS public.search_notes(text, integer);

CREATE FUNCTION public.search_notes(
  p_query text,
  p_limit integer DEFAULT 50
)
RETURNS TABLE(
  nota_id uuid,
  company_id uuid,
  nome_crm text,
  nota text,
  created_at timestamp with time zone
)
LANGUAGE sql
STABLE
SET search_path TO 'public'
AS $function$
  SELECT
    qn.id AS nota_id,
    qn.company_id,
    c.nome_crm::text,
    qn.content::text AS nota,
    qn.created_at
  FROM quick_notes qn
  LEFT JOIN companies c ON c.id = qn.company_id
  WHERE COALESCE(qn.is_archived, false) = false
    AND qn.content ILIKE '%' || COALESCE(p_query, '') || '%'
  ORDER BY qn.created_at DESC
  LIMIT p_limit;
$function$;

COMMENT ON FUNCTION public.search_notes(text, integer) IS
  'Busca texto nas notas de quick_notes. SECURITY INVOKER: a RLS por autor limita o resultado ao usuario logado.';

GRANT EXECUTE ON FUNCTION public.search_notes(text, integer) TO authenticated, service_role;

-- 3. Verificacao ------------------------------------------------------
-- Falha a migration se alguma das duas continuar lendo coluna que nao existe.

DO $$
DECLARE
  v_restantes text;
BEGIN
  SELECT string_agg(p.oid::regprocedure::text, ', ')
    INTO v_restantes
  FROM pg_proc p
  JOIN pg_namespace n ON n.oid = p.pronamespace
  WHERE n.nspname = 'public'
    AND p.proname IN ('get_company_notes', 'search_notes')
    AND p.prosrc ~ '\y(tipo_interacao|resumo_interacao)\M';

  IF v_restantes IS NOT NULL THEN
    RAISE EXCEPTION 'Funcoes de nota ainda leem coluna inexistente de interactions: %', v_restantes;
  END IF;
END;
$$;
