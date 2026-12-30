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
-- Reversível: a seção DOWN logo abaixo devolve o banco ao estado anterior.

-- ── DOWN (volta): desfaz esta migration ──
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
DROP POLICY IF EXISTS companies_vinculo_select ON public.companies;
DROP FUNCTION IF EXISTS public.fn_empresa_por_vinculo_do_contato(uuid);

-- ── UP ──

-- ── A. contato ligado enxerga a empresa ──
DROP POLICY IF EXISTS companies_vinculo_select ON public.companies;
DROP FUNCTION IF EXISTS public.fn_empresa_por_vinculo_do_contato(uuid);

-- Fecha o efeito colateral da policy de vínculo. fn_vinculo_ponta_minha (20261226200000) responde "este cadastro é
-- meu?"; ela roda como INVOKER, então a subconsulta em companies é filtrada pela RLS de QUEM CHAMA. Com a policy nova
-- de companies, quem só tem vínculo passaria a "ser dono" da empresa, e a leitura/escrita de entity_relationships
-- (que exige ponta minha nas duas pontas) liberaria os vínculos de qualquer empresa ligada ao contato dele — o
-- vendedor enxergaria e encerraria o papel de outra pessoa. Aqui o critério fica escrito e não cresce com policy nova
-- de companies: dono, carteira, gestor e admin. O ramo de contato é o mesmo de antes (user_id, carteira, gestor).
-- SECURITY DEFINER é o que impede a subconsulta de ler companies pela RLS (e evita o ciclo de policy).
-- O vínculo abre a empresa; não decide quem é dono dela nem encerra vínculo.
CREATE OR REPLACE FUNCTION public.fn_vinculo_ponta_minha(p_tipo public.entity_type, p_id uuid)
RETURNS boolean
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $fn$
  SELECT p_id IS NOT NULL
     AND (public.has_role((SELECT auth.uid()), 'admin'::public.app_role)
          OR CASE p_tipo
               WHEN 'company' THEN EXISTS (
                 SELECT 1 FROM public.companies c
                  WHERE c.id = p_id AND c.deleted_at IS NULL
                    AND (c.user_id = (SELECT auth.uid())
                         OR c.id IN (SELECT public.fn_carteira_minhas_empresas())
                         OR public.has_role((SELECT auth.uid()), 'manager'::public.app_role)))
               ELSE EXISTS (
                 SELECT 1 FROM public.contacts c
                  WHERE c.id = p_id AND c.deleted_at IS NULL
                    AND (c.user_id = (SELECT auth.uid())
                         OR c.company_id IN (SELECT public.fn_carteira_minhas_empresas())
                         OR public.has_role((SELECT auth.uid()), 'manager'::public.app_role)))
             END)
$fn$;
COMMENT ON FUNCTION public.fn_vinculo_ponta_minha(public.entity_type, uuid) IS
  'Responde "este cadastro é meu?" para policy de vínculo: dono (user_id), carteira, gestor ou admin. SECURITY DEFINER para não herdar a RLS de companies (E245).';
REVOKE ALL ON FUNCTION public.fn_vinculo_ponta_minha(public.entity_type, uuid) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.fn_vinculo_ponta_minha(public.entity_type, uuid) TO authenticated, service_role;

CREATE FUNCTION public.fn_empresa_por_vinculo_do_contato(p_uid uuid)
RETURNS boolean
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $fn$
  SELECT EXISTS (
    SELECT 1
      FROM public.entity_relationships r
      JOIN public.contacts ct ON ct.id = r.from_id
      JOIN public.companies c ON c.id = r.to_id AND c.deleted_at IS NULL
     WHERE p_uid IS NOT NULL
       AND r.from_type = 'contact' AND r.to_type = 'company'
       AND ct.user_id = p_uid AND ct.deleted_at IS NULL
       AND (r.ended_at IS NULL OR r.ended_at > current_date))
$fn$;
COMMENT ON FUNCTION public.fn_empresa_por_vinculo_do_contato(uuid) IS
  'RLS: sim/não se o usuário tem contato próprio ligado a alguma empresa viva. Lê entity_relationships e contacts sem a RLS, para a policy de companies não criar ciclo.';
REVOKE ALL ON FUNCTION public.fn_empresa_por_vinculo_do_contato(uuid) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.fn_empresa_por_vinculo_do_contato(uuid) TO authenticated, service_role;

-- Só leitura: o vínculo abre a EMPRESA; não edita, não abre contacts de outra pessoa, não encerra vínculo.
CREATE POLICY companies_vinculo_select ON public.companies FOR SELECT TO authenticated
  USING (public.fn_empresa_por_vinculo_do_contato((SELECT auth.uid())));

-- ── B. desfazer a junção reabre os vínculos que a junção encerrou ──
-- Ao juntar, o vínculo contato↔empresa é movido da repetida para a que fica. O que já existia nas duas não pode ser
-- movido (uq_entity_relationships_aberto) e fica apontando para a arquivada; quando a junção é desfeita, a empresa
-- volta de pé com esse papel ainda na repetida, invisível para quem olha a que ficou. Reabrir pela tela exige INSERT e
-- a policy de vínculo encerrado não deixa (regra da #1108: quem encerra não reabre). Estas funções são do sistema e
-- mexem só no que a própria junção fez:
--   fn_juncao_guardar_encerrados — no fim da junção, anota os vínculos sem fim repetidos que sobraram na arquivada;
--   fn_juncao_reabrir_encerrados — na volta da junção, reabre só esses (se a junção os tiver fechado), enquanto a
--   arquivada estiver voltando.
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
  IF v_arquivada IS NULL THEN
    RETURN 0;
  END IF;
  -- A junção não encerra vínculo: ela MOVE a linha. O vínculo que já existia nos dois cadastros não pode ser movido
  -- (uq_entity_relationships_aberto) e fica apontando para a arquivada — é esse que a volta precisa reabrir/apontar de
  -- novo. Sem registrar os ids, a volta devolvia a empresa de pé com o papel apontando para ela e ninguém via o papel
  -- na empresa que ficou.
  -- Duplicado = vínculo sem fim na arquivada com um gêmeo sem fim ligado a OUTRA empresa: mesma entidade do outro
  -- lado e mesmo papel. A arquivada pode estar de qualquer lado da linha (empresa↔empresa entra pela ponta "to",
  -- contato↔empresa pela ponta "from"), então o gêmeo é procurado na ponta oposta, com join explícito em ids.
  -- A exclusão da própria linha usa "<> r.id" numa subconsulta aninhada: dentro de um único nível o Postgres trata as
  -- duas linhas como a mesma e o gêmeo nunca casa — medido, a anotação voltava vazia.
  SELECT coalesce(jsonb_agg(r.id ORDER BY r.id), '[]'::jsonb) INTO v_ids
    FROM public.entity_relationships r
   WHERE r.ended_at IS NULL
     AND (
           (r.to_type = 'company'   AND r.to_id   = v_arquivada)
        OR (r.from_type = 'company' AND r.from_id = v_arquivada)
         )
     AND CASE WHEN r.to_type = 'company' AND r.to_id = v_arquivada THEN
           EXISTS (SELECT 1 FROM public.entity_relationships g
                    WHERE g.role = r.role AND g.ended_at IS NULL
                      AND g.from_type = 'company' AND g.from_id = r.from_id
                      AND g.from_id <> v_arquivada
                      AND g.id <> r.id
                      AND g.id IN (SELECT e.id FROM public.entity_relationships e WHERE e.id > r.id))
         ELSE
           EXISTS (SELECT 1 FROM public.entity_relationships g
                    WHERE g.role = r.role AND g.ended_at IS NULL
                      AND g.to_type = 'company' AND g.to_id = r.to_id
                      AND g.to_id <> v_arquivada
                      AND g.id <> r.id
                      AND g.id IN (SELECT e.id FROM public.entity_relationships e WHERE e.id > r.id))
         END;
  IF jsonb_array_length(v_ids) = 0 THEN
    RETURN 0;
  END IF;
  UPDATE public.empresa_fusoes SET retrato_arquivada = retrato_arquivada || jsonb_build_object('vinculos_encerrados', v_ids)
   WHERE id = p_fusao_id;
  RETURN jsonb_array_length(v_ids);
END;
$fn$;
COMMENT ON FUNCTION public.fn_juncao_guardar_encerrados(uuid) IS
  'Anota na junção os vínculos contato↔empresa repetidos que a junção não pôde mover, para a volta saber quais tocar (E245).';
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
  -- A linha fica onde ficou: o que estava aberto era o papel, não o vínculo. Só o que a junção fechou, se fechou.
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
