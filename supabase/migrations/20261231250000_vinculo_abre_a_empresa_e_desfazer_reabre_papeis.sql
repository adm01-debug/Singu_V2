-- E245 — o que faltava para "um contato em várias empresas" valer de ponta a ponta.
--
-- A 20261226200000 fez o vínculo contato↔empresa e o card que o mantém. Aberto o teste em 30/12, três buracos:
--
--   A. O vínculo não abria a EMPRESA. As policies de companies só olhavam dono, carteira, gestor e admin,
--      então o contato ligado a uma segunda empresa recebia "não encontrada" mesmo com a função
--      empresa_contatos_vinculados entregando os dados comerciais. Decisão de escopo (mantém a regra do dono de
--      06/12): por causa do vínculo o contato vê a linha da empresa e LÊ as tabelas que dependem dela; não edita,
--      não encerra o próprio vínculo e continua sem ver a linha de contacts que não é dele. Por isso a policy nova é
--      FOR SELECT e não FOR ALL.
--
--   B. Desfazer a junção de empresas não reabria os papéis (CORRIGIR da #1108, 26/12). Ao juntar, o vínculo que
--      viraria repetido é encerrado, mas a junção não registrava isso; empresa_fusao_desfazer devolvia a empresa de
--      pé com o papel encerrado, e reabrir exige INSERT que a policy de encerrado não deixa. Agora a junção anota os
--      vínculos que encerrou em empresa_fusoes.retrato_arquivada.vinculos_encerrados e a volta reabre esses.
--
-- Reversível: a seção DOWN no fim devolve o banco ao estado anterior.

-- ── A. contato ligado enxerga a empresa ──
DROP POLICY IF EXISTS companies_vinculo_select ON public.companies;
DROP FUNCTION IF EXISTS public.fn_contato_em_alguma_empresa(uuid);
CREATE FUNCTION public.fn_contato_em_alguma_empresa(p_uid uuid)
RETURNS boolean
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $fn$
  SELECT EXISTS (
    SELECT 1
      FROM public.entity_relationships r
      JOIN public.companies c ON c.id = r.to_id AND c.deleted_at IS NULL
     WHERE p_uid IS NOT NULL
       AND r.from_type = 'contact' AND r.to_type = 'company'
       AND r.from_id IN (SELECT ct.id FROM public.contacts ct WHERE ct.user_id = p_uid AND ct.deleted_at IS NULL)
       AND (r.ended_at IS NULL OR r.ended_at > current_date))
$fn$;
COMMENT ON FUNCTION public.fn_contato_em_alguma_empresa(uuid) IS
  'RLS: responde sim/nao se o usuário tem contato próprio ligado a alguma empresa viva. Existe para a policy de companies nao ler contato_empresas sob RLS (ciclo de policies: contato_empresas le companies).';
REVOKE ALL ON FUNCTION public.fn_contato_em_alguma_empresa(uuid) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.fn_contato_em_alguma_empresa(uuid) TO authenticated, service_role;

DROP POLICY IF EXISTS companies_vinculo_select ON public.companies;
CREATE POLICY companies_vinculo_select ON public.companies FOR SELECT TO authenticated
  USING (public.fn_contato_em_alguma_empresa((SELECT auth.uid())));

-- A policy é de SELECT, mas fn_vinculo_ponta_minha (20261226200000) pergunta "esta empresa é minha?" consultando
-- public.companies sob a RLS: era por dono, carteira, gestor e admin. Com o vínculo aberto para leitura, o vendedor
-- passaria a ser dono de TODA empresa do contato dele e conseguiria encerrar os vínculos — justamente o que a
-- policy de leitura não dá. Restrito ao que a E245 abriu: o vínculo lê a empresa, não decide quem encerra vínculo.
-- Dono do cadastro sem contar vínculo nem compartilhamento. O ramo 'company' lia public.companies sob a RLS,
-- que agora inclui companies_vinculo_select: quem enxerga a empresa pelo vínculo passaria a contá-la como "minha"
-- e, pela policy de encerrar (created_by OU admin OU contato meu), a única coisa que ele ganharia é ler o vínculo —
-- mas a policy de criar (WITH CHECK nas duas pontas) fecharia e o critério ficaria ambíguo. Aqui fica explícito.
CREATE OR REPLACE FUNCTION public.fn_vinculo_ponta_minha(p_tipo public.entity_type, p_id uuid)
RETURNS boolean
LANGUAGE sql
STABLE
SECURITY INVOKER
SET search_path TO 'public', 'pg_temp'
AS $fn$
  SELECT public.has_role(auth.uid(), 'admin'::public.app_role)
    OR CASE p_tipo
         WHEN 'company' THEN EXISTS (SELECT 1 FROM public.companies c
                                      WHERE c.id = p_id AND c.deleted_at IS NULL
                                        AND ((SELECT auth.uid()) = c.user_id
                                             OR c.id IN (SELECT public.fn_carteira_minhas_empresas())
                                             OR public.has_role((SELECT auth.uid()), 'manager'::public.app_role)))
         ELSE EXISTS (SELECT 1 FROM public.contacts c
                       -- dono só da linha dele: contacts_carteira_select abre os contatos das empresas da
                       -- carteira, e sem isto qualquer vendedor "seria" dono dos contatos dessas empresas
                       WHERE c.id = p_id AND c.deleted_at IS NULL AND c.user_id = (SELECT auth.uid()))
       END
$fn$;

-- Quem liga o contato à empresa é quem responde por ele: encerrar fica com o dono do contato, com o criador do
-- vínculo e com o admin — não com quem só passou a enxergar a empresa pelo vínculo.
CREATE OR REPLACE FUNCTION public.fn_vinculo_contato_e_meu(p_from_type public.entity_type, p_from_id uuid, p_to_type public.entity_type, p_to_id uuid)
RETURNS boolean
LANGUAGE sql
STABLE
SECURITY INVOKER
SET search_path TO 'public', 'pg_temp'
AS $fn$
  SELECT EXISTS (SELECT 1 FROM public.contacts c
                  WHERE c.user_id = auth.uid()
                    AND c.id IN (CASE WHEN p_from_type = 'contact' THEN p_from_id END, CASE WHEN p_to_type = 'contact' THEN p_to_id END))
$fn$;
REVOKE ALL ON FUNCTION public.fn_vinculo_contato_e_meu(public.entity_type, uuid, public.entity_type, uuid) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.fn_vinculo_contato_e_meu(public.entity_type, uuid, public.entity_type, uuid) TO authenticated, service_role;

DROP POLICY IF EXISTS entity_relationships_leitura ON public.entity_relationships;
CREATE POLICY entity_relationships_leitura ON public.entity_relationships FOR SELECT TO authenticated
  USING (created_by = (SELECT auth.uid())
    OR (SELECT public.has_role((SELECT auth.uid()), 'admin'::public.app_role))
    OR (SELECT public.has_role((SELECT auth.uid()), 'manager'::public.app_role))
    OR public.fn_vinculo_contato_e_meu(from_type, from_id, to_type, to_id)
    OR (public.fn_vinculo_ponta_minha(from_type, from_id) AND public.fn_vinculo_ponta_minha(to_type, to_id)));
REVOKE ALL ON FUNCTION public.fn_vinculo_ponta_minha(public.entity_type, uuid) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.fn_vinculo_ponta_minha(public.entity_type, uuid) TO authenticated, service_role;

-- ── B. desfazer a junção reabre os vínculos que a junção encerrou ──
-- Ao juntar, o vínculo contato↔empresa que viraria repetido é encerrado. Quando a junção é desfeita, a empresa
-- volta de pé com o papel encerrado: reabrir exige INSERT e a policy de vínculo encerrado não deixa (regra da
-- #1108: quem encerra não reabre). Estas duas funções são do sistema e mexem só no que a própria junção fez:
--   fn_juncao_guardar_encerrados — no fim da junção, anota os vínculos sem fim que apontam para a arquivada;
--   fn_juncao_reabrir_encerrados — na volta da junção, reabre só esses, enquanto a arquivada estiver voltando.
CREATE OR REPLACE FUNCTION public.fn_juncao_guardar_encerrados(p_fusao_id uuid)
RETURNS integer
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $fn$
DECLARE
  v_arquivada uuid;
  v_ids jsonb;
BEGIN
  SELECT f.empresa_arquivada_id INTO v_arquivada
    FROM public.empresa_fusoes f
   WHERE f.id = p_fusao_id AND f.desfeita_em IS NULL;
  IF v_arquivada IS NULL OR v_arquivada::text = coalesce(current_setting('singu.desfazendo_fusao', true), '') THEN
    RETURN 0;
  END IF;
  SELECT coalesce(jsonb_agg(r.id ORDER BY r.id), '[]'::jsonb) INTO v_ids
    FROM public.entity_relationships r
   WHERE r.from_type = 'company' AND r.from_id = v_arquivada AND r.ended_at IS NULL;
  IF jsonb_array_length(v_ids) = 0 THEN
    RETURN 0;
  END IF;
  UPDATE public.empresa_fusoes SET retrato_arquivada = retrato_arquivada || jsonb_build_object('vinculos_encerrados', v_ids)
   WHERE id = p_fusao_id;
  RETURN jsonb_array_length(v_ids);
END;
$fn$;
COMMENT ON FUNCTION public.fn_juncao_guardar_encerrados(uuid) IS
  'Anota na junção os vínculos contato↔empresa sem fim que a junção encerrou, para a volta saber quais reabrir (E245).';
REVOKE ALL ON FUNCTION public.fn_juncao_guardar_encerrados(uuid) FROM PUBLIC, anon, authenticated;
GRANT EXECUTE ON FUNCTION public.fn_juncao_guardar_encerrados(uuid) TO service_role;

-- Gatilho do sistema: só age enquanto empresa_fusao_desfazer está rodando (singu.desfazendo_fusao carregado com o
-- id da arquivada que está voltando), e só nas linhas que a junção anotou. Fora disso não muda nada.
CREATE OR REPLACE FUNCTION public.fn_juncao_reabrir_encerrados()
RETURNS trigger
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $fn$
DECLARE
  v_ids jsonb;
BEGIN
  IF coalesce(current_setting('singu.desfazendo_fusao', true), '') <> NEW.id::text
     OR OLD.deleted_at IS NULL OR NEW.deleted_at IS NOT NULL THEN
    RETURN NULL;
  END IF;
  SELECT f.retrato_arquivada->'vinculos_encerrados' INTO v_ids
    FROM public.empresa_fusoes f
   WHERE f.empresa_arquivada_id = NEW.id AND f.desfeita_em IS NULL
   ORDER BY f.feita_em DESC
   LIMIT 1;
  IF v_ids IS NULL OR coalesce(jsonb_array_length(v_ids), 0) = 0 THEN
    RETURN NULL;
  END IF;
  UPDATE public.entity_relationships r
     SET ended_at = NULL,
         updated_at = now()
   WHERE r.id IN (SELECT (jsonb_array_elements_text(v_ids))::uuid)
     AND r.ended_at IS NOT NULL;
  RETURN NULL;
END;
$fn$;
REVOKE ALL ON FUNCTION public.fn_juncao_reabrir_encerrados() FROM PUBLIC, anon, authenticated;
DROP TRIGGER IF EXISTS trg_companies_juncao_reabrir ON public.companies;
CREATE TRIGGER trg_companies_juncao_reabrir AFTER UPDATE OF deleted_at ON public.companies
  FOR EACH ROW WHEN (OLD.deleted_at IS NOT NULL AND NEW.deleted_at IS NULL)
  EXECUTE FUNCTION public.fn_juncao_reabrir_encerrados();

-- A anotação entra no fim de empresa_juntar_duplicada, sem tocar em nenhuma outra linha. O corpo real é localizado
-- pelo RETURN jsonb_build_object('status', 'success', 'fusao_id', v_fusao ... que a função devolve.
DO $patch$
DECLARE
  v_def text;
BEGIN
  SELECT pg_get_functiondef(p.oid) INTO v_def
    FROM pg_proc p JOIN pg_namespace n ON n.oid = p.pronamespace
   WHERE n.nspname = 'public' AND p.proname = 'empresa_juntar_duplicada';
  IF v_def IS NULL THEN
    RAISE EXCEPTION 'empresa_juntar_duplicada não existe: rode 20261231210500 antes desta migration' USING ERRCODE = '42883';
  END IF;
  IF position('E245' in v_def) > 0 THEN
    RETURN;
  END IF;
  v_def := replace(v_def,
    $i$  RETURN jsonb_build_object('status', 'success', 'fusao_id', v_fusao$i$,
    $i$  PERFORM public.fn_juncao_guardar_encerrados(v_fusao);  -- E245
  RETURN jsonb_build_object('status', 'success', 'fusao_id', v_fusao$i$);
  IF position('E245' in v_def) = 0 THEN
    RAISE EXCEPTION 'não achei o RETURN de empresa_juntar_duplicada para anotar os vínculos encerrados' USING ERRCODE = 'P0001';
  END IF;
  EXECUTE v_def;
END;
$patch$;
REVOKE ALL ON FUNCTION public.empresa_juntar_duplicada(uuid, uuid, text, uuid) FROM PUBLIC, anon, authenticated;
GRANT EXECUTE ON FUNCTION public.empresa_juntar_duplicada(uuid, uuid, text, uuid) TO service_role;

-- ── C. volta (down) ──
DROP TRIGGER IF EXISTS trg_companies_juncao_reabrir ON public.companies;
DROP FUNCTION IF EXISTS public.fn_juncao_reabrir_encerrados();
DROP FUNCTION IF EXISTS public.fn_juncao_guardar_encerrados(uuid);
DO $unpatch$
DECLARE
  v_def text;
BEGIN
  SELECT pg_get_functiondef(p.oid) INTO v_def
    FROM pg_proc p JOIN pg_namespace n ON n.oid = p.pronamespace
   WHERE n.nspname = 'public' AND p.proname = 'empresa_juntar_duplicada';
  IF v_def IS NOT NULL THEN
    v_def := replace(v_def, $i$  PERFORM public.fn_juncao_guardar_encerrados(v_fusao);  -- E245$i$ || chr(10), '');
    EXECUTE v_def;
  END IF;
END;
$unpatch$;
CREATE OR REPLACE FUNCTION public.fn_vinculo_ponta_minha(p_tipo public.entity_type, p_id uuid)
RETURNS boolean
LANGUAGE sql
STABLE
SECURITY INVOKER
SET search_path TO 'public', 'pg_temp'
AS $fn$
  SELECT public.has_role(auth.uid(), 'admin'::public.app_role)
    OR CASE p_tipo
         WHEN 'company' THEN EXISTS (SELECT 1 FROM public.companies c WHERE c.id = p_id AND c.deleted_at IS NULL)
         ELSE EXISTS (SELECT 1 FROM public.contacts c
                       WHERE c.id = p_id AND c.deleted_at IS NULL
                         AND (c.user_id = auth.uid() OR c.company_id IN (SELECT public.fn_carteira_minhas_empresas())
                              OR public.has_role(auth.uid(), 'manager'::public.app_role)))
       END
$fn$;
REVOKE ALL ON FUNCTION public.fn_vinculo_ponta_minha(public.entity_type, uuid) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.fn_vinculo_ponta_minha(public.entity_type, uuid) TO authenticated, service_role;
DROP POLICY IF EXISTS companies_contato_vinculado_select ON public.companies;
DROP FUNCTION IF EXISTS public.fn_eu_sou_contato_da_empresa(uuid);
COMMENT ON TABLE public.companies IS NULL;
