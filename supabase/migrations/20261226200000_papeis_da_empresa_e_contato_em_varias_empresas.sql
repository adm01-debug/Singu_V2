-- Vários papéis por empresa e um contato em várias empresas (decisões do dono de 06/12/2026).
--
-- Antes: is_customer / is_supplier / is_carrier já permitiam marcar mais de um papel, mas prestador e
-- parceiro não existiam no cadastro, nada guardava desde quando nem quem marcou, e o contato só cabia em
-- uma empresa (contacts.company_id). entity_relationships existia vazia e qualquer usuário logado leria
-- todos os vínculos.
--
-- O que faz:
--   1. company_roles: um registro por papel e por período. Encerrar grava a data; nada é apagado.
--   2. Os três marcadores continuam valendo para o resto do sistema e para os eventos; um gatilho mantém
--      company_roles igual a eles, venha a mudança da tela, da importação ou de outra função.
--   3. empresa_papel_definir: liga ou encerra um papel com a permissão de quem chama.
--   4. entity_relationships: leitura só de quem enxerga as duas pontas; encerrar em vez de apagar;
--      o mesmo vínculo pode ser reaberto depois de encerrado.
--   5. O vendedor passa a ver o contato ligado a uma empresa da carteira dele, mesmo quando a empresa
--      principal do contato é de outro vendedor. Só leitura do contato.
--   6. Cadastro juntado leva os vínculos para o que fica.
-- "Prospect" não entra como papel: é situação do cliente (nunca comprou), decidida pelo motor de carteira.

-- ── 1. papéis ──
CREATE TABLE IF NOT EXISTS public.company_roles (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  company_id uuid NOT NULL REFERENCES public.companies(id) ON DELETE RESTRICT,
  papel text NOT NULL CONSTRAINT company_roles_papel_valido
    CHECK (papel IN ('cliente', 'fornecedor', 'prestador', 'transportadora', 'parceiro')),
  subtipo text CONSTRAINT company_roles_subtipo_valido
    CHECK (subtipo IS NULL OR (papel = 'fornecedor' AND subtipo IN ('revenda', 'suprimentos'))),
  origem text NOT NULL DEFAULT 'cadastro' CONSTRAINT company_roles_origem_valida
    CHECK (origem IN ('cadastro', 'tela', 'carga_inicial')),
  iniciado_em timestamptz NOT NULL DEFAULT now(),
  criado_por uuid,
  encerrado_em timestamptz,
  encerrado_por uuid,
  CONSTRAINT company_roles_periodo_valido CHECK (encerrado_em IS NULL OR encerrado_em >= iniciado_em)
);
COMMENT ON TABLE public.company_roles IS
  'Papéis da empresa por período. Uma empresa pode ter vários abertos ao mesmo tempo. Encerrar grava encerrado_em; não se apaga.';
CREATE UNIQUE INDEX IF NOT EXISTS uq_company_roles_aberto ON public.company_roles (company_id, papel) WHERE encerrado_em IS NULL;
CREATE INDEX IF NOT EXISTS idx_company_roles_papel_aberto ON public.company_roles (papel) WHERE encerrado_em IS NULL;

ALTER TABLE public.company_roles ENABLE ROW LEVEL SECURITY;
REVOKE ALL ON TABLE public.company_roles FROM PUBLIC, anon, authenticated;
GRANT SELECT, INSERT, UPDATE ON TABLE public.company_roles TO authenticated;
GRANT SELECT, INSERT, UPDATE ON TABLE public.company_roles TO service_role;

-- Lê quem enxerga a empresa; escreve quem já pode alterar a empresa.
DROP POLICY IF EXISTS company_roles_leitura ON public.company_roles;
CREATE POLICY company_roles_leitura ON public.company_roles FOR SELECT TO authenticated
  USING (EXISTS (SELECT 1 FROM public.companies c WHERE c.id = company_roles.company_id));
DROP POLICY IF EXISTS company_roles_abrir ON public.company_roles;
CREATE POLICY company_roles_abrir ON public.company_roles FOR INSERT TO authenticated
  WITH CHECK (EXISTS (SELECT 1 FROM public.companies c WHERE c.id = company_roles.company_id
    AND (c.user_id = (SELECT auth.uid()) OR (SELECT public.has_role((SELECT auth.uid()), 'admin'::public.app_role))
         OR c.id IN (SELECT public.fn_carteira_minhas_empresas()))));
DROP POLICY IF EXISTS company_roles_encerrar ON public.company_roles;
CREATE POLICY company_roles_encerrar ON public.company_roles FOR UPDATE TO authenticated
  USING (EXISTS (SELECT 1 FROM public.companies c WHERE c.id = company_roles.company_id
    AND (c.user_id = (SELECT auth.uid()) OR (SELECT public.has_role((SELECT auth.uid()), 'admin'::public.app_role))
         OR c.id IN (SELECT public.fn_carteira_minhas_empresas()))))
  WITH CHECK (EXISTS (SELECT 1 FROM public.companies c WHERE c.id = company_roles.company_id
    AND (c.user_id = (SELECT auth.uid()) OR (SELECT public.has_role((SELECT auth.uid()), 'admin'::public.app_role))
         OR c.id IN (SELECT public.fn_carteira_minhas_empresas()))));

-- Guarda do histórico: carimba autor, não deixa reescrever período encerrado e, quando um cadastro
-- juntado traz o mesmo papel que a empresa que fica já tem aberto, encerra o que chegou.
CREATE OR REPLACE FUNCTION public.fn_company_roles_guarda()
RETURNS trigger
LANGUAGE plpgsql
SET search_path TO 'public', 'pg_temp'
AS $fn$
BEGIN
  IF TG_OP = 'INSERT' THEN
    IF auth.uid() IS NOT NULL THEN
      NEW.criado_por := auth.uid();
      NEW.encerrado_por := CASE WHEN NEW.encerrado_em IS NULL THEN NULL ELSE auth.uid() END;
    END IF;
    RETURN NEW;
  END IF;
  IF NEW.company_id IS DISTINCT FROM OLD.company_id THEN
    IF current_user = 'authenticated' THEN
      RAISE EXCEPTION 'O papel não muda de empresa' USING ERRCODE = '42501';
    END IF;
    IF NEW.encerrado_em IS NULL AND EXISTS (SELECT 1 FROM public.company_roles r
        WHERE r.company_id = NEW.company_id AND r.papel = NEW.papel AND r.encerrado_em IS NULL AND r.id <> NEW.id) THEN
      NEW.encerrado_em := greatest(now(), NEW.iniciado_em);
    END IF;
    RETURN NEW;
  END IF;
  IF OLD.encerrado_em IS NOT NULL OR NEW.papel IS DISTINCT FROM OLD.papel
     OR NEW.iniciado_em IS DISTINCT FROM OLD.iniciado_em OR NEW.criado_por IS DISTINCT FROM OLD.criado_por
     OR NEW.origem IS DISTINCT FROM OLD.origem THEN
    RAISE EXCEPTION 'Histórico de papel não é reescrito: encerre e abra outro' USING ERRCODE = '42501';
  END IF;
  IF NEW.encerrado_em IS NOT NULL THEN
    NEW.encerrado_por := coalesce(auth.uid(), NEW.encerrado_por);
  END IF;
  RETURN NEW;
END;
$fn$;
REVOKE ALL ON FUNCTION public.fn_company_roles_guarda() FROM PUBLIC, anon, authenticated;
DROP TRIGGER IF EXISTS trg_company_roles_guarda ON public.company_roles;
CREATE TRIGGER trg_company_roles_guarda BEFORE INSERT OR UPDATE ON public.company_roles
  FOR EACH ROW EXECUTE FUNCTION public.fn_company_roles_guarda();

-- ── 2. marcadores -> papéis ──
CREATE OR REPLACE FUNCTION public.fn_companies_papeis_acompanhar()
RETURNS trigger
LANGUAGE plpgsql
SET search_path TO 'public', 'pg_temp'
AS $fn$
DECLARE
  v_agora timestamptz := now();
BEGIN
  IF NEW.is_customer IS TRUE THEN
    INSERT INTO public.company_roles (company_id, papel) VALUES (NEW.id, 'cliente')
    ON CONFLICT (company_id, papel) WHERE encerrado_em IS NULL DO NOTHING;
  ELSE
    UPDATE public.company_roles r SET encerrado_em = greatest(v_agora, r.iniciado_em)
     WHERE r.company_id = NEW.id AND r.papel = 'cliente' AND r.encerrado_em IS NULL;
  END IF;
  IF NEW.is_carrier IS TRUE THEN
    INSERT INTO public.company_roles (company_id, papel) VALUES (NEW.id, 'transportadora')
    ON CONFLICT (company_id, papel) WHERE encerrado_em IS NULL DO NOTHING;
  ELSE
    UPDATE public.company_roles r SET encerrado_em = greatest(v_agora, r.iniciado_em)
     WHERE r.company_id = NEW.id AND r.papel = 'transportadora' AND r.encerrado_em IS NULL;
  END IF;
  -- is_supplier cobre fornecedor e prestador: já havendo um dos dois aberto, não abre outro.
  IF NEW.is_supplier IS TRUE THEN
    IF NOT EXISTS (SELECT 1 FROM public.company_roles r
                    WHERE r.company_id = NEW.id AND r.papel IN ('fornecedor', 'prestador') AND r.encerrado_em IS NULL) THEN
      INSERT INTO public.company_roles (company_id, papel) VALUES (NEW.id, 'fornecedor')
      ON CONFLICT (company_id, papel) WHERE encerrado_em IS NULL DO NOTHING;
    END IF;
  ELSE
    UPDATE public.company_roles r SET encerrado_em = greatest(v_agora, r.iniciado_em)
     WHERE r.company_id = NEW.id AND r.papel IN ('fornecedor', 'prestador') AND r.encerrado_em IS NULL;
  END IF;
  RETURN NULL;
END;
$fn$;
REVOKE ALL ON FUNCTION public.fn_companies_papeis_acompanhar() FROM PUBLIC, anon, authenticated;
DROP TRIGGER IF EXISTS trg_companies_papeis_novo ON public.companies;
CREATE TRIGGER trg_companies_papeis_novo AFTER INSERT ON public.companies
  FOR EACH ROW WHEN (NEW.is_customer IS TRUE OR NEW.is_supplier IS TRUE OR NEW.is_carrier IS TRUE)
  EXECUTE FUNCTION public.fn_companies_papeis_acompanhar();
DROP TRIGGER IF EXISTS trg_companies_papeis_mudou ON public.companies;
CREATE TRIGGER trg_companies_papeis_mudou AFTER UPDATE OF is_customer, is_supplier, is_carrier ON public.companies
  FOR EACH ROW WHEN (NEW.is_customer IS DISTINCT FROM OLD.is_customer OR NEW.is_supplier IS DISTINCT FROM OLD.is_supplier
                     OR NEW.is_carrier IS DISTINCT FROM OLD.is_carrier)
  EXECUTE FUNCTION public.fn_companies_papeis_acompanhar();

-- Carga inicial a partir do que já está marcado (não toca em companies nem publica evento).
INSERT INTO public.company_roles (company_id, papel, origem, iniciado_em)
SELECT c.id, p.papel, 'carga_inicial', coalesce(c.created_at, now())
  FROM public.companies c
  LEFT JOIN public.suppliers s ON s.company_id = c.id
 CROSS JOIN LATERAL (VALUES
   ('cliente', c.is_customer IS TRUE),
   ('transportadora', c.is_carrier IS TRUE),
   ('prestador', c.is_supplier IS TRUE AND s.tipo_fornecedor = 'prestador de serviço'),
   ('fornecedor', c.is_supplier IS TRUE AND s.tipo_fornecedor IS DISTINCT FROM 'prestador de serviço')
 ) AS p(papel, vale)
 WHERE p.vale
   AND NOT EXISTS (SELECT 1 FROM public.company_roles r WHERE r.company_id = c.id AND r.papel = p.papel);

-- ── 3. ligar ou encerrar um papel ──
-- INVOKER: a RLS de companies e company_roles decide quem pode.
CREATE OR REPLACE FUNCTION public.empresa_papel_definir(
  p_company_id uuid,
  p_papel text,
  p_ativo boolean,
  p_subtipo text DEFAULT NULL
)
RETURNS jsonb
LANGUAGE plpgsql
SECURITY INVOKER
SET search_path TO 'public', 'pg_temp'
AS $fn$
DECLARE
  v_empresa record;
  v_subtipo text := nullif(btrim(coalesce(p_subtipo, '')), '');
  v_n integer;
BEGIN
  IF p_papel IS NULL OR p_papel NOT IN ('cliente', 'fornecedor', 'prestador', 'transportadora', 'parceiro') OR p_ativo IS NULL THEN
    RETURN jsonb_build_object('status', 'error', 'code', 'PAPEL_INVALIDO', 'message', 'Papel inválido.');
  END IF;
  IF v_subtipo IS NOT NULL AND (p_papel <> 'fornecedor' OR v_subtipo NOT IN ('revenda', 'suprimentos')) THEN
    RETURN jsonb_build_object('status', 'error', 'code', 'SUBTIPO_INVALIDO', 'message', 'Tipo de fornecedor inválido.');
  END IF;
  SELECT c.id, c.deleted_at INTO v_empresa FROM public.companies c WHERE c.id = p_company_id;
  IF v_empresa.id IS NULL THEN
    RETURN jsonb_build_object('status', 'error', 'code', 'NAO_ENCONTRADA', 'message', 'Empresa não encontrada.');
  END IF;
  IF v_empresa.deleted_at IS NOT NULL THEN
    RETURN jsonb_build_object('status', 'error', 'code', 'ARQUIVADA', 'message', 'Restaure a empresa antes de mudar os papéis.');
  END IF;

  IF p_ativo THEN
    INSERT INTO public.company_roles (company_id, papel, subtipo, origem) VALUES (p_company_id, p_papel, v_subtipo, 'tela')
    ON CONFLICT (company_id, papel) WHERE encerrado_em IS NULL
    DO UPDATE SET subtipo = coalesce(EXCLUDED.subtipo, public.company_roles.subtipo);
  ELSE
    UPDATE public.company_roles r SET encerrado_em = greatest(now(), r.iniciado_em)
     WHERE r.company_id = p_company_id AND r.papel = p_papel AND r.encerrado_em IS NULL;
    -- Sem permissão a RLS não acusa erro no UPDATE: simplesmente não altera nada.
    IF EXISTS (SELECT 1 FROM public.company_roles r
                WHERE r.company_id = p_company_id AND r.papel = p_papel AND r.encerrado_em IS NULL) THEN
      RAISE EXCEPTION 'sem permissão' USING ERRCODE = 'insufficient_privilege';
    END IF;
  END IF;

  -- Marcadores que o resto do sistema lê. Só escreve quando muda (evento e auditoria).
  UPDATE public.companies c SET
      is_customer = CASE WHEN coalesce(c.is_customer, false) <> m.cliente THEN m.cliente ELSE c.is_customer END,
      is_carrier = CASE WHEN coalesce(c.is_carrier, false) <> m.transportadora THEN m.transportadora ELSE c.is_carrier END,
      is_supplier = CASE WHEN coalesce(c.is_supplier, false) <> m.fornecedor THEN m.fornecedor ELSE c.is_supplier END
    FROM (SELECT coalesce(bool_or(r.papel = 'cliente'), false) AS cliente,
                 coalesce(bool_or(r.papel = 'transportadora'), false) AS transportadora,
                 coalesce(bool_or(r.papel IN ('fornecedor', 'prestador')), false) AS fornecedor
            FROM public.company_roles r WHERE r.company_id = p_company_id AND r.encerrado_em IS NULL) m
   WHERE c.id = p_company_id
     AND (coalesce(c.is_customer, false) <> m.cliente OR coalesce(c.is_carrier, false) <> m.transportadora
          OR coalesce(c.is_supplier, false) <> m.fornecedor);
  GET DIAGNOSTICS v_n = ROW_COUNT;

  RETURN jsonb_build_object('status', 'success', 'cadastro_mudou', v_n = 1,
    'papeis', (SELECT coalesce(jsonb_agg(r.papel ORDER BY r.papel), '[]'::jsonb) FROM public.company_roles r
                WHERE r.company_id = p_company_id AND r.encerrado_em IS NULL));
EXCEPTION
  WHEN insufficient_privilege THEN
    RETURN jsonb_build_object('status', 'error', 'code', 'SEM_PERMISSAO',
      'message', 'Você não pode alterar esta empresa.');
END;
$fn$;
REVOKE ALL ON FUNCTION public.empresa_papel_definir(uuid, text, boolean, text) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.empresa_papel_definir(uuid, text, boolean, text) TO authenticated, service_role;

-- Destino da triagem: considera o papel de prestador marcado na tela.
CREATE OR REPLACE FUNCTION public.cadastro_papel_empresa(p_company_id uuid)
 RETURNS text
 LANGUAGE sql
 STABLE
 SET search_path TO 'public', 'pg_temp'
AS $function$
  SELECT CASE
    WHEN (c.is_customer IS TRUE)::int + (c.is_supplier IS TRUE)::int + (c.is_carrier IS TRUE)::int <> 1 THEN NULL
    WHEN c.is_customer THEN 'cliente'
    WHEN c.is_carrier THEN 'transportadora'
    WHEN EXISTS (SELECT 1 FROM public.suppliers s
                  WHERE s.company_id = c.id AND s.tipo_fornecedor = 'prestador de serviço')
      OR (EXISTS (SELECT 1 FROM public.company_roles r
                   WHERE r.company_id = c.id AND r.papel = 'prestador' AND r.encerrado_em IS NULL)
          AND NOT EXISTS (SELECT 1 FROM public.company_roles r
                   WHERE r.company_id = c.id AND r.papel = 'fornecedor' AND r.encerrado_em IS NULL)) THEN 'prestador'
    ELSE 'fornecedor'
  END
  FROM public.companies c
  WHERE c.id = p_company_id AND c.deleted_at IS NULL
$function$;

-- ── 4. vínculos ──
-- Reabrir depois de encerrar é outro período, não a mesma linha.
ALTER TABLE public.entity_relationships DROP CONSTRAINT IF EXISTS entity_relationships_unique;
CREATE UNIQUE INDEX IF NOT EXISTS uq_entity_relationships_aberto
  ON public.entity_relationships (from_type, from_id, to_type, to_id, role) WHERE ended_at IS NULL;

-- Contatos ligados às empresas da carteira de quem chama. DEFINER: a policy de contacts não pode
-- depender da policy de entity_relationships, que depende da de contacts.
CREATE OR REPLACE FUNCTION public.fn_contatos_vinculados_carteira()
RETURNS SETOF uuid
LANGUAGE sql
STABLE SECURITY DEFINER
SET search_path TO 'public', 'pg_catalog', 'pg_temp'
AS $fn$
  SELECT r.from_id FROM public.entity_relationships r
   WHERE r.from_type = 'contact' AND r.to_type = 'company'
     AND (r.ended_at IS NULL OR r.ended_at > current_date)
     AND r.to_id IN (SELECT public.fn_carteira_minhas_empresas())
$fn$;
REVOKE ALL ON FUNCTION public.fn_contatos_vinculados_carteira() FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.fn_contatos_vinculados_carteira() TO authenticated, service_role;
COMMENT ON FUNCTION public.fn_contatos_vinculados_carteira() IS
  'RLS: ids dos contatos com vínculo aberto em empresas da carteira do próprio chamador.';

DROP POLICY IF EXISTS contacts_vinculo_carteira_select ON public.contacts;
CREATE POLICY contacts_vinculo_carteira_select ON public.contacts FOR SELECT TO authenticated
  USING (deleted_at IS NULL AND id IN (SELECT public.fn_contatos_vinculados_carteira()));

DROP POLICY IF EXISTS "auth users read entity_relationships" ON public.entity_relationships;
DROP POLICY IF EXISTS entity_relationships_leitura ON public.entity_relationships;
CREATE POLICY entity_relationships_leitura ON public.entity_relationships FOR SELECT TO authenticated
  USING (created_by = (SELECT auth.uid())
    OR (SELECT public.has_role((SELECT auth.uid()), 'admin'::public.app_role))
    OR (SELECT public.has_role((SELECT auth.uid()), 'manager'::public.app_role))
    OR (CASE from_type WHEN 'company' THEN EXISTS (SELECT 1 FROM public.companies c WHERE c.id = from_id)
                       ELSE EXISTS (SELECT 1 FROM public.contacts c WHERE c.id = from_id) END
        AND CASE to_type WHEN 'company' THEN EXISTS (SELECT 1 FROM public.companies c WHERE c.id = to_id)
                         ELSE EXISTS (SELECT 1 FROM public.contacts c WHERE c.id = to_id) END));

-- Cria quem enxerga as duas pontas, e em nome próprio.
DROP POLICY IF EXISTS "auth users insert entity_relationships" ON public.entity_relationships;
DROP POLICY IF EXISTS entity_relationships_criar ON public.entity_relationships;
CREATE POLICY entity_relationships_criar ON public.entity_relationships FOR INSERT TO authenticated
  WITH CHECK (created_by = (SELECT auth.uid())
    AND CASE from_type WHEN 'company' THEN EXISTS (SELECT 1 FROM public.companies c WHERE c.id = from_id)
                       ELSE EXISTS (SELECT 1 FROM public.contacts c WHERE c.id = from_id) END
    AND CASE to_type WHEN 'company' THEN EXISTS (SELECT 1 FROM public.companies c WHERE c.id = to_id)
                     ELSE EXISTS (SELECT 1 FROM public.contacts c WHERE c.id = to_id) END);

-- Vínculo se encerra, não se apaga.
DROP POLICY IF EXISTS "creator or admin deletes entity_relationships" ON public.entity_relationships;
REVOKE DELETE ON TABLE public.entity_relationships FROM authenticated;

-- Quem cria só pode encerrar ou completar: mudar as pontas daria acesso a cadastro alheio.
CREATE OR REPLACE FUNCTION public.fn_entity_relationships_pontas_fixas()
RETURNS trigger
LANGUAGE plpgsql
SET search_path TO 'public', 'pg_temp'
AS $fn$
BEGIN
  IF current_user = 'authenticated' AND (NEW.from_type, NEW.from_id, NEW.to_type, NEW.to_id, NEW.created_by)
       IS DISTINCT FROM (OLD.from_type, OLD.from_id, OLD.to_type, OLD.to_id, OLD.created_by) THEN
    RAISE EXCEPTION 'As pontas do vínculo não mudam: encerre e crie outro' USING ERRCODE = '42501';
  END IF;
  RETURN NEW;
END;
$fn$;
REVOKE ALL ON FUNCTION public.fn_entity_relationships_pontas_fixas() FROM PUBLIC, anon, authenticated;
DROP TRIGGER IF EXISTS trg_entity_relationships_pontas_fixas ON public.entity_relationships;
CREATE TRIGGER trg_entity_relationships_pontas_fixas BEFORE UPDATE ON public.entity_relationships
  FOR EACH ROW EXECUTE FUNCTION public.fn_entity_relationships_pontas_fixas();

-- ── 6. cadastro juntado leva os vínculos ──
CREATE OR REPLACE FUNCTION public.fn_vinculos_seguir_fusao()
RETURNS trigger
LANGUAGE plpgsql
SET search_path TO 'public', 'pg_temp'
AS $fn$
DECLARE
  v_tipo public.entity_type;
  v_fica uuid;
BEGIN
  IF TG_TABLE_NAME = 'contacts' THEN
    v_tipo := 'contact';
    v_fica := NEW.duplicate_of;
  ELSE
    v_tipo := 'company';
    v_fica := CASE WHEN coalesce(NEW.merge_notes->>'merged_into', '') ~ '^[0-9a-fA-F-]{36}$'
                   THEN (NEW.merge_notes->>'merged_into')::uuid END;
  END IF;
  IF v_fica IS NULL OR v_fica = NEW.id OR NEW.deleted_at IS NULL THEN
    RETURN NULL;
  END IF;
  -- O que viraria repetido, ou ligaria a empresa a ela mesma, é encerrado e fica no histórico.
  UPDATE public.entity_relationships r SET ended_at = greatest(current_date, r.started_at), updated_at = now()
   WHERE r.ended_at IS NULL
     AND ((r.from_type = v_tipo AND r.from_id = NEW.id) OR (r.to_type = v_tipo AND r.to_id = NEW.id))
     AND (  (r.from_type = v_tipo AND r.from_id = v_fica) OR (r.to_type = v_tipo AND r.to_id = v_fica)
         OR EXISTS (SELECT 1 FROM public.entity_relationships x
              WHERE x.ended_at IS NULL AND x.id <> r.id AND x.role = r.role
                AND x.from_type = r.from_type AND x.to_type = r.to_type
                AND x.from_id = CASE WHEN r.from_type = v_tipo AND r.from_id = NEW.id THEN v_fica ELSE r.from_id END
                AND x.to_id = CASE WHEN r.to_type = v_tipo AND r.to_id = NEW.id THEN v_fica ELSE r.to_id END));
  UPDATE public.entity_relationships r SET from_id = v_fica, updated_at = now()
   WHERE r.ended_at IS NULL AND r.from_type = v_tipo AND r.from_id = NEW.id;
  UPDATE public.entity_relationships r SET to_id = v_fica, updated_at = now()
   WHERE r.ended_at IS NULL AND r.to_type = v_tipo AND r.to_id = NEW.id;
  RETURN NULL;
END;
$fn$;
REVOKE ALL ON FUNCTION public.fn_vinculos_seguir_fusao() FROM PUBLIC, anon, authenticated;
DROP TRIGGER IF EXISTS trg_contacts_vinculos_fusao ON public.contacts;
CREATE TRIGGER trg_contacts_vinculos_fusao AFTER UPDATE OF duplicate_of, deleted_at ON public.contacts
  FOR EACH ROW WHEN (NEW.duplicate_of IS NOT NULL AND NEW.deleted_at IS NOT NULL)
  EXECUTE FUNCTION public.fn_vinculos_seguir_fusao();
DROP TRIGGER IF EXISTS trg_companies_vinculos_fusao ON public.companies;
CREATE TRIGGER trg_companies_vinculos_fusao AFTER UPDATE OF merge_notes, deleted_at ON public.companies
  FOR EACH ROW WHEN (NEW.merge_notes IS NOT NULL AND NEW.deleted_at IS NOT NULL)
  EXECUTE FUNCTION public.fn_vinculos_seguir_fusao();

-- Empresas de um contato: a principal (contacts.company_id) e as ligadas. INVOKER: a RLS decide.
CREATE OR REPLACE FUNCTION public.contato_empresas(p_contact_id uuid)
RETURNS TABLE (vinculo_id uuid, company_id uuid, empresa text, papel text, cargo text, principal boolean, desde date)
LANGUAGE sql
STABLE
SECURITY INVOKER
SET search_path TO 'public', 'pg_temp'
AS $fn$
  SELECT NULL::uuid, c.id, c.nome_crm, 'employee_of', ct.role_title, true, NULL::date
    FROM public.contacts ct JOIN public.companies c ON c.id = ct.company_id
   WHERE ct.id = p_contact_id
  UNION ALL
  SELECT r.id, c.id, c.nome_crm, r.role::text, r.metadata->>'cargo', false, r.started_at
    FROM public.entity_relationships r JOIN public.companies c ON c.id = r.to_id
   WHERE r.from_type = 'contact' AND r.from_id = p_contact_id AND r.to_type = 'company'
     AND (r.ended_at IS NULL OR r.ended_at > current_date) AND c.deleted_at IS NULL
   ORDER BY 6 DESC, 3
$fn$;
REVOKE ALL ON FUNCTION public.contato_empresas(uuid) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.contato_empresas(uuid) TO authenticated, service_role;

-- Contatos de outras empresas que também atendem esta.
CREATE OR REPLACE FUNCTION public.empresa_contatos_vinculados(p_company_id uuid)
RETURNS TABLE (vinculo_id uuid, contact_id uuid, nome text, papel text, cargo text, desde date)
LANGUAGE sql
STABLE
SECURITY INVOKER
SET search_path TO 'public', 'pg_temp'
AS $fn$
  SELECT r.id, ct.id, btrim(concat_ws(' ', ct.first_name, ct.last_name)), r.role::text,
         coalesce(r.metadata->>'cargo', ct.role_title), r.started_at
    FROM public.entity_relationships r JOIN public.contacts ct ON ct.id = r.from_id
   WHERE r.to_type = 'company' AND r.to_id = p_company_id AND r.from_type = 'contact'
     AND (r.ended_at IS NULL OR r.ended_at > current_date) AND ct.deleted_at IS NULL
   ORDER BY 3
$fn$;
REVOKE ALL ON FUNCTION public.empresa_contatos_vinculados(uuid) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.empresa_contatos_vinculados(uuid) TO authenticated, service_role;

-- DOWN MIGRATION (rollback manual; os papéis e vínculos gravados ficam nas tabelas)
-- DROP TRIGGER IF EXISTS trg_companies_papeis_novo ON public.companies;
-- DROP TRIGGER IF EXISTS trg_companies_papeis_mudou ON public.companies;
-- DROP TRIGGER IF EXISTS trg_companies_vinculos_fusao ON public.companies;
-- DROP TRIGGER IF EXISTS trg_contacts_vinculos_fusao ON public.contacts;
-- DROP TRIGGER IF EXISTS trg_entity_relationships_pontas_fixas ON public.entity_relationships;
-- DROP POLICY IF EXISTS contacts_vinculo_carteira_select ON public.contacts;
-- cadastro_papel_empresa: recriar a partir da 20261221214000.
