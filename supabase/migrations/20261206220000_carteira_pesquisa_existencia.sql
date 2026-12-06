-- Pesquisa de existência de empresa (dono, 06/12/2026; regras.md, seções 2 e 4).
--
-- O vendedor só vê a própria carteira, mas precisa saber, antes de cadastrar, se a empresa já existe.
-- A RPC carteira_pesquisar_existencia(termo) devolve SÓ o veredito por empresa encontrada:
--   NAO_CADASTRADA    → não existe; pode cadastrar na própria carteira;
--   SUA               → é da carteira de quem pesquisou (único caso com company_id e nome, para o link);
--   DE_OUTRO_VENDEDOR → está na carteira de outro vendedor (sem dado da empresa nem nome do colega);
--   SEM_RESPONSAVEL   → existe sem vendedor (fica com o gestor);
--   FORA_DO_PERFIL    → reprovada pela Inteligência Comercial: "já cadastrada, fora do perfil, fale com o gestor".
-- Busca por CNPJ (só dígitos, 14) ou por nome (mínimo 4 caracteres, no máximo 5 resultados).
-- Cada consulta fica registrada em carteira_pesquisas_existencia (quem, quando, termo, veredito);
-- só admin e gestor leem. Limite: 30 consultas a cada 10 minutos por usuário.
-- Carteira = customers.vendedor_id (users.id); o vendedor logado vem de fn_usuario_app_id() (PR #557).

CREATE TABLE IF NOT EXISTS public.carteira_pesquisas_existencia (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id uuid NOT NULL,
  vendedor_id integer,
  tipo text NOT NULL CHECK (tipo IN ('CNPJ', 'NOME')),
  termo text NOT NULL,
  vereditos text[] NOT NULL DEFAULT '{}',
  resultados integer NOT NULL DEFAULT 0,
  created_at timestamptz NOT NULL DEFAULT now()
);

COMMENT ON TABLE public.carteira_pesquisas_existencia IS
  'Auditoria da pesquisa de existência de empresa (quem, quando, termo, veredito). Escrita só pela RPC '
  'carteira_pesquisar_existencia; leitura só admin/gestor (dono, 06/12/2026).';

CREATE INDEX IF NOT EXISTS idx_carteira_pesquisas_usuario_data
  ON public.carteira_pesquisas_existencia (user_id, created_at DESC);
CREATE INDEX IF NOT EXISTS idx_carteira_pesquisas_data
  ON public.carteira_pesquisas_existencia (created_at DESC);

ALTER TABLE public.carteira_pesquisas_existencia ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS carteira_pesquisas_existencia_select_gestor ON public.carteira_pesquisas_existencia;
CREATE POLICY carteira_pesquisas_existencia_select_gestor ON public.carteira_pesquisas_existencia
  FOR SELECT TO authenticated
  USING (
    (SELECT public.has_role((SELECT auth.uid()), 'admin'::public.app_role))
    OR (SELECT public.has_role((SELECT auth.uid()), 'manager'::public.app_role))
  );

REVOKE ALL ON TABLE public.carteira_pesquisas_existencia FROM PUBLIC, anon, authenticated;
GRANT SELECT ON TABLE public.carteira_pesquisas_existencia TO authenticated;
GRANT ALL ON TABLE public.carteira_pesquisas_existencia TO service_role;

-- CNPJ só com dígitos: a busca compara pela expressão, então o índice precisa ser dela.
CREATE INDEX IF NOT EXISTS idx_companies_cnpj_digitos
  ON public.companies ((regexp_replace(cnpj, '\D', '', 'g')))
  WHERE cnpj IS NOT NULL AND deleted_at IS NULL;

CREATE OR REPLACE FUNCTION public.carteira_pesquisar_existencia(p_termo text)
RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'pg_catalog'
AS $function$
DECLARE
  v_uid uuid := auth.uid();
  v_vendedor integer;
  v_termo text := btrim(COALESCE(p_termo, ''));
  v_digitos text;
  v_tipo text;
  v_padrao text;
  v_recentes int;
  v_resultados jsonb := '[]'::jsonb;
  v_vereditos text[] := '{}';
  v_linha RECORD;
  v_veredito text;
BEGIN
  IF v_uid IS NULL THEN
    RETURN jsonb_build_object('status', 'error', 'code', 'NAO_AUTENTICADO');
  END IF;

  v_digitos := regexp_replace(v_termo, '\D', '', 'g');
  IF v_termo <> '' AND v_termo !~ '[[:alpha:]]' AND length(v_digitos) >= 8 THEN
    -- parece CNPJ (só dígitos e pontuação): precisa ter os 14 dígitos
    IF length(v_digitos) <> 14 THEN
      RETURN jsonb_build_object('status', 'error', 'code', 'CNPJ_INVALIDO',
        'message', 'O CNPJ precisa ter 14 dígitos');
    END IF;
    v_tipo := 'CNPJ';
  ELSE
    IF char_length(v_termo) < 4 THEN
      RETURN jsonb_build_object('status', 'error', 'code', 'TERMO_CURTO',
        'message', 'Digite pelo menos 4 letras do nome ou o CNPJ completo');
    END IF;
    v_termo := left(v_termo, 120);
    v_tipo := 'NOME';
  END IF;

  -- limite simples por usuário (serializa as consultas do mesmo usuário para a contagem valer)
  PERFORM pg_advisory_xact_lock(hashtext('carteira_pesquisa:' || v_uid::text));
  SELECT count(*) INTO v_recentes FROM public.carteira_pesquisas_existencia
  WHERE user_id = v_uid AND created_at > now() - interval '10 minutes';
  IF v_recentes >= 30 THEN
    RETURN jsonb_build_object('status', 'error', 'code', 'LIMITE_CONSULTAS',
      'message', 'Limite de 30 consultas a cada 10 minutos. Tente de novo em alguns minutos');
  END IF;

  v_vendedor := public.fn_usuario_app_id();

  IF v_tipo = 'NOME' THEN
    v_padrao := '%' || replace(replace(replace(v_termo, '\', '\\'), '%', '\%'), '_', '\_') || '%';
  END IF;

  FOR v_linha IN
    SELECT co.id, co.name, co.ic_reprovada_em, cu.vendedor_id, (cu.id IS NOT NULL) AS tem_carteira
    FROM public.companies co
    LEFT JOIN public.customers cu ON cu.company_id = co.id AND cu.deleted_at IS NULL
    WHERE co.deleted_at IS NULL
      AND (
        (v_tipo = 'CNPJ' AND co.cnpj IS NOT NULL AND regexp_replace(co.cnpj, '\D', '', 'g') = v_digitos)
        OR (v_tipo = 'NOME' AND (co.name ILIKE v_padrao OR co.nome_fantasia ILIKE v_padrao
                                 OR co.razao_social ILIKE v_padrao OR co.nome_crm ILIKE v_padrao))
      )
    ORDER BY (co.name ILIKE v_termo) DESC, co.name
    LIMIT 5
  LOOP
    v_veredito := CASE
      WHEN v_linha.ic_reprovada_em IS NOT NULL THEN 'FORA_DO_PERFIL'
      WHEN v_linha.vendedor_id IS NOT NULL AND v_linha.vendedor_id = v_vendedor THEN 'SUA'
      WHEN v_linha.vendedor_id IS NOT NULL THEN 'DE_OUTRO_VENDEDOR'
      ELSE 'SEM_RESPONSAVEL'
    END;
    v_vereditos := v_vereditos || v_veredito;
    v_resultados := v_resultados || CASE
      WHEN v_veredito = 'SUA' THEN
        jsonb_build_object('veredito', v_veredito, 'company_id', v_linha.id, 'nome', v_linha.name)
      ELSE jsonb_build_object('veredito', v_veredito)
    END;
  END LOOP;

  IF jsonb_array_length(v_resultados) = 0 THEN
    v_vereditos := ARRAY['NAO_CADASTRADA'];
    v_resultados := jsonb_build_array(jsonb_build_object('veredito', 'NAO_CADASTRADA'));
  END IF;

  INSERT INTO public.carteira_pesquisas_existencia (user_id, vendedor_id, tipo, termo, vereditos, resultados)
  VALUES (v_uid, v_vendedor, v_tipo, CASE WHEN v_tipo = 'CNPJ' THEN v_digitos ELSE v_termo END,
          v_vereditos, CASE WHEN v_vereditos = ARRAY['NAO_CADASTRADA'] THEN 0 ELSE cardinality(v_vereditos) END);

  RETURN jsonb_build_object('status', 'success', 'tipo', v_tipo,
    'cnpj', CASE WHEN v_tipo = 'CNPJ' THEN v_digitos END,
    'resultados', v_resultados);
END;
$function$;

REVOKE ALL ON FUNCTION public.carteira_pesquisar_existencia(text) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.carteira_pesquisar_existencia(text) TO authenticated, service_role;

-- DOWN MIGRATION (rollback manual; não roda sozinho)
-- BEGIN;
-- DROP FUNCTION IF EXISTS public.carteira_pesquisar_existencia(text);
-- DROP INDEX IF EXISTS public.idx_companies_cnpj_digitos;
-- DROP TABLE IF EXISTS public.carteira_pesquisas_existencia;
-- COMMIT;
