-- Vários papéis por empresa e um contato em várias empresas (decisões do dono de 06/12/2026).
--
-- Antes: is_customer / is_supplier / is_carrier já permitiam marcar mais de um papel, mas prestador e
-- parceiro não existiam no cadastro, nada guardava desde quando nem quem marcou, e o contato só cabia em
-- uma empresa (contacts.company_id). entity_relationships existia vazia, sem
-- regra própria de quem cria, encerra e lê.
--
-- O que faz:
--   1. company_roles: um registro por papel e por período. Encerrar grava a data; nada é apagado.
--   2. Os três marcadores continuam valendo para o resto do sistema e para os eventos; um gatilho mantém
--      company_roles igual a eles, venha a mudança da tela, da importação ou de outra função.
--   3. empresa_papel_definir: liga ou encerra um papel com a permissão de quem chama.
--   4. entity_relationships: cria quem tem acesso próprio ao contato (dono, carteira, gestor ou admin);
--      encerram quem criou, o dono do contato e o admin; vínculo encerrado não volta, abre-se outro.
--   5. O vendedor da segunda empresa vê do contato só nome, cargo, empresa, telefone e e-mail comerciais, por
--      empresa_contatos_vinculados. O vínculo não dá acesso à linha do contato nem ao que depende dela.
--   6. Cadastro juntado leva os vínculos para o que fica.
-- "Prospect" não entra como papel: é situação do cliente (nunca comprou), decidida pelo motor de carteira.

-- Espera no máximo 5 s por trava: melhor falhar e repetir do que parar a fila do banco. Volta ao padrão no fim.
SET lock_timeout TO '5s';

-- ── 1. papéis ──
CREATE TABLE IF NOT EXISTS public.company_roles (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  company_id uuid NOT NULL REFERENCES public.companies(id) ON DELETE RESTRICT,
  papel text NOT NULL CONSTRAINT company_roles_papel_valido
    CHECK (papel IN ('cliente', 'fornecedor', 'prestador', 'transportadora', 'parceiro')),
  subtipo text CONSTRAINT company_roles_subtipo_valido
    CHECK (subtipo IS NULL OR (papel = 'fornecedor' AND subtipo IN ('revenda', 'suprimentos'))),
  origem text NOT NULL DEFAULT 'cadastro' CONSTRAINT company_roles_origem_valida
    CHECK (origem IN ('cadastro', 'tela', 'carga_inicial', 'juncao')),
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

  -- Só o marcador do papel pedido, e só quando muda (evento e auditoria). Os outros não são recalculados:
  -- ligar "parceiro" não pode mexer em "cliente".
  UPDATE public.companies c SET
      is_customer = CASE WHEN p_papel = 'cliente' THEN m.ligado ELSE c.is_customer END,
      is_carrier = CASE WHEN p_papel = 'transportadora' THEN m.ligado ELSE c.is_carrier END,
      is_supplier = CASE WHEN p_papel IN ('fornecedor', 'prestador') THEN m.ligado ELSE c.is_supplier END
    FROM (SELECT EXISTS (SELECT 1 FROM public.company_roles r
                          WHERE r.company_id = p_company_id AND r.encerrado_em IS NULL
                            AND (r.papel = p_papel OR (p_papel IN ('fornecedor', 'prestador') AND r.papel IN ('fornecedor', 'prestador')))) AS ligado) m
   WHERE c.id = p_company_id AND p_papel <> 'parceiro'
     AND m.ligado IS DISTINCT FROM coalesce(CASE p_papel WHEN 'cliente' THEN c.is_customer WHEN 'transportadora' THEN c.is_carrier
                                                         ELSE c.is_supplier END, false);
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

-- Marcar fornecedor ou transportadora cria a ficha em suppliers/carriers, tabelas que o vendedor não grava. Quem
-- decide se a empresa pode mudar é a RLS de companies, antes daqui; a ficha é consequência e sai com permissão
-- própria. Corpo igual ao de produção (20260329203616 e 20260330120931).
CREATE OR REPLACE FUNCTION public.trg_fn_sync_company_supplier()
RETURNS trigger
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $fn$
BEGIN
  -- Quando is_supplier muda para TRUE: criar registro em suppliers se não existe
  IF NEW.is_supplier = true AND (OLD.is_supplier IS DISTINCT FROM true) THEN
    INSERT INTO suppliers (id, company_id, created_at, updated_at)
    VALUES (gen_random_uuid(), NEW.id, NOW(), NOW())
    ON CONFLICT (company_id) DO NOTHING;
  END IF;

  -- Quando is_supplier muda para FALSE: NÃO deleta (preserva histórico)
  -- Apenas registra que não é mais fornecedor ativo

  RETURN NEW;
END;
$fn$;
REVOKE ALL ON FUNCTION public.trg_fn_sync_company_supplier() FROM PUBLIC, anon, authenticated;
CREATE OR REPLACE FUNCTION public.trg_fn_sync_company_carrier()
RETURNS trigger
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $fn$
BEGIN
  -- Quando is_carrier muda para TRUE: criar registro em carriers se não existe
  IF NEW.is_carrier = true AND (OLD.is_carrier IS DISTINCT FROM true) THEN
    INSERT INTO carriers (id, company_id, created_at, updated_at)
    VALUES (gen_random_uuid(), NEW.id, NOW(), NOW())
    ON CONFLICT (company_id) DO NOTHING;
  END IF;

  -- Quando is_carrier muda para FALSE: NÃO deleta (preserva histórico)
  RETURN NEW;
END;
$fn$;
REVOKE ALL ON FUNCTION public.trg_fn_sync_company_carrier() FROM PUBLIC, anon, authenticated;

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

-- Acesso próprio ao cadastro, sem contar vínculo nem compartilhamento: é o que permite criar vínculo.
-- INVOKER: roda sob a RLS de quem chama; o admin não lê contacts pela RLS e por isso é tratado à parte.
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

-- Dono do contato de uma das pontas: enxerga e encerra qualquer vínculo dele, seja de quem for.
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

DROP POLICY IF EXISTS "auth users read entity_relationships" ON public.entity_relationships;
DROP POLICY IF EXISTS entity_relationships_leitura ON public.entity_relationships;
CREATE POLICY entity_relationships_leitura ON public.entity_relationships FOR SELECT TO authenticated
  USING (created_by = (SELECT auth.uid())
    OR (SELECT public.has_role((SELECT auth.uid()), 'admin'::public.app_role))
    OR (SELECT public.has_role((SELECT auth.uid()), 'manager'::public.app_role))
    OR public.fn_vinculo_contato_e_meu(from_type, from_id, to_type, to_id)
    OR (public.fn_vinculo_ponta_minha(from_type, from_id) AND public.fn_vinculo_ponta_minha(to_type, to_id)));

-- Cria, em nome próprio, só quem tem acesso próprio às duas pontas.
DROP POLICY IF EXISTS "auth users insert entity_relationships" ON public.entity_relationships;
DROP POLICY IF EXISTS entity_relationships_criar ON public.entity_relationships;
CREATE POLICY entity_relationships_criar ON public.entity_relationships FOR INSERT TO authenticated
  WITH CHECK (created_by = (SELECT auth.uid())
    AND public.fn_vinculo_ponta_minha(from_type, from_id) AND public.fn_vinculo_ponta_minha(to_type, to_id));

DROP POLICY IF EXISTS "creator or admin updates entity_relationships" ON public.entity_relationships;
DROP POLICY IF EXISTS entity_relationships_encerrar ON public.entity_relationships;
CREATE POLICY entity_relationships_encerrar ON public.entity_relationships FOR UPDATE TO authenticated
  USING (created_by = (SELECT auth.uid())
    OR (SELECT public.has_role((SELECT auth.uid()), 'admin'::public.app_role))
    OR public.fn_vinculo_contato_e_meu(from_type, from_id, to_type, to_id))
  WITH CHECK (created_by = (SELECT auth.uid())
    OR (SELECT public.has_role((SELECT auth.uid()), 'admin'::public.app_role))
    OR public.fn_vinculo_contato_e_meu(from_type, from_id, to_type, to_id));

-- Vínculo se encerra, não se apaga.
DROP POLICY IF EXISTS "creator or admin deletes entity_relationships" ON public.entity_relationships;
REVOKE DELETE ON TABLE public.entity_relationships FROM authenticated;

-- Pela tela, as pontas não mudam (daria acesso a cadastro alheio) e o fim não volta atrás: vínculo encerrado
-- fica encerrado, ainda que quem reabra seja quem o criou. Para religar, cria-se outro, com acesso próprio.
CREATE OR REPLACE FUNCTION public.fn_entity_relationships_pontas_fixas()
RETURNS trigger
LANGUAGE plpgsql
SET search_path TO 'public', 'pg_temp'
AS $fn$
BEGIN
  IF current_user <> 'authenticated' THEN
    RETURN NEW;
  END IF;
  IF (NEW.from_type, NEW.from_id, NEW.to_type, NEW.to_id, NEW.created_by)
       IS DISTINCT FROM (OLD.from_type, OLD.from_id, OLD.to_type, OLD.to_id, OLD.created_by) THEN
    RAISE EXCEPTION 'As pontas do vínculo não mudam: encerre e crie outro' USING ERRCODE = '42501';
  END IF;
  IF OLD.ended_at IS NOT NULL AND (NEW.ended_at IS NULL OR NEW.ended_at > OLD.ended_at) THEN
    RAISE EXCEPTION 'Vínculo encerrado não volta: crie outro' USING ERRCODE = '42501';
  END IF;
  RETURN NEW;
END;
$fn$;
REVOKE ALL ON FUNCTION public.fn_entity_relationships_pontas_fixas() FROM PUBLIC, anon, authenticated;
DROP TRIGGER IF EXISTS trg_entity_relationships_pontas_fixas ON public.entity_relationships;
CREATE TRIGGER trg_entity_relationships_pontas_fixas BEFORE UPDATE ON public.entity_relationships
  FOR EACH ROW EXECUTE FUNCTION public.fn_entity_relationships_pontas_fixas();

-- Confere as pontas só quando são novas, para dono e admin poderem encerrar vínculo com cadastro que não leem.
-- DEFINER: verifica existência, não acesso; o acesso é a policy de INSERT que decide.
CREATE OR REPLACE FUNCTION public.validate_entity_relationship()
RETURNS trigger
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $fn$
DECLARE
  v_existe boolean;
BEGIN
  IF TG_OP = 'INSERT' OR (NEW.from_type, NEW.from_id) IS DISTINCT FROM (OLD.from_type, OLD.from_id) THEN
    v_existe := CASE NEW.from_type WHEN 'company' THEN EXISTS (SELECT 1 FROM public.companies WHERE id = NEW.from_id)
                                   ELSE EXISTS (SELECT 1 FROM public.contacts WHERE id = NEW.from_id) END;
    IF NOT v_existe THEN RAISE EXCEPTION 'from entity % % não existe', NEW.from_type, NEW.from_id; END IF;
  END IF;
  IF TG_OP = 'INSERT' OR (NEW.to_type, NEW.to_id) IS DISTINCT FROM (OLD.to_type, OLD.to_id) THEN
    v_existe := CASE NEW.to_type WHEN 'company' THEN EXISTS (SELECT 1 FROM public.companies WHERE id = NEW.to_id)
                                 ELSE EXISTS (SELECT 1 FROM public.contacts WHERE id = NEW.to_id) END;
    IF NOT v_existe THEN RAISE EXCEPTION 'to entity % % não existe', NEW.to_type, NEW.to_id; END IF;
  END IF;
  RETURN NEW;
END;
$fn$;
REVOKE ALL ON FUNCTION public.validate_entity_relationship() FROM PUBLIC, anon, authenticated;

-- Um só vínculo principal por origem e papel. Depois da gravação, para a RLS já ter aceitado a linha nova:
-- quem não pode criar o vínculo não desmarca o dos outros.
CREATE OR REPLACE FUNCTION public.fn_entity_relationships_um_principal()
RETURNS trigger
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $fn$
BEGIN
  UPDATE public.entity_relationships SET is_primary = false
   WHERE from_type = NEW.from_type AND from_id = NEW.from_id AND role = NEW.role AND id <> NEW.id AND is_primary;
  RETURN NULL;
END;
$fn$;
REVOKE ALL ON FUNCTION public.fn_entity_relationships_um_principal() FROM PUBLIC, anon, authenticated;
DROP TRIGGER IF EXISTS trg_entity_relationships_um_principal ON public.entity_relationships;
CREATE TRIGGER trg_entity_relationships_um_principal AFTER INSERT OR UPDATE OF is_primary, from_type, from_id, role ON public.entity_relationships
  FOR EACH ROW WHEN (NEW.is_primary) EXECUTE FUNCTION public.fn_entity_relationships_um_principal();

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
  -- Junção com volta (fusao_id, 20261231210500) move e registra os vínculos ela mesma.
  FOR EACH ROW WHEN (NEW.merge_notes IS NOT NULL AND NEW.deleted_at IS NOT NULL AND NOT NEW.merge_notes ? 'fusao_id')
  EXECUTE FUNCTION public.fn_vinculos_seguir_fusao();

-- ── 7. telefone que é da empresa ──
-- O tipo do telefone é calculado pelo formato: todo celular entra como corporativo, sem ninguém ter conferido.
-- Confirmar que o número é da empresa é ato de pessoa, em campo próprio: fica quem e quando, carga automática não
-- confirma, e trocar o número ou marcá-lo como pessoal desfaz a confirmação.
ALTER TABLE public.contact_phones ADD COLUMN IF NOT EXISTS numero_da_empresa boolean NOT NULL DEFAULT false;
ALTER TABLE public.contact_phones ADD COLUMN IF NOT EXISTS numero_da_empresa_em timestamptz;
ALTER TABLE public.contact_phones ADD COLUMN IF NOT EXISTS numero_da_empresa_por uuid;
COMMENT ON COLUMN public.contact_phones.numero_da_empresa IS
  'Uma pessoa confirmou que o número é da empresa. É o que libera celular para quem atende o contato por outra empresa.';
CREATE OR REPLACE FUNCTION public.fn_contact_phones_numero_da_empresa()
RETURNS trigger
LANGUAGE plpgsql
SET search_path TO 'public', 'pg_temp'
AS $fn$
DECLARE
  v_antes boolean := TG_OP = 'UPDATE' AND OLD.numero_da_empresa;
BEGIN
  IF NEW.phone_type::text IN ('celular_pessoal', 'invalido')
     OR (v_antes AND NEW.numero_normalizado IS DISTINCT FROM OLD.numero_normalizado)
     OR (NOT v_antes AND auth.uid() IS NULL) THEN
    NEW.numero_da_empresa := false;
  END IF;
  IF NOT coalesce(NEW.numero_da_empresa, false) THEN
    NEW.numero_da_empresa := false; NEW.numero_da_empresa_em := NULL; NEW.numero_da_empresa_por := NULL;
  ELSIF v_antes THEN
    NEW.numero_da_empresa_em := OLD.numero_da_empresa_em; NEW.numero_da_empresa_por := OLD.numero_da_empresa_por;
  ELSE
    NEW.numero_da_empresa_em := now(); NEW.numero_da_empresa_por := auth.uid();
  END IF;
  RETURN NEW;
END;
$fn$;
REVOKE ALL ON FUNCTION public.fn_contact_phones_numero_da_empresa() FROM PUBLIC, anon, authenticated;
-- Depois de trg_contact_phones_normalizar (ordem alfabética): compara o número já normalizado.
DROP TRIGGER IF EXISTS trg_contact_phones_numero_da_empresa ON public.contact_phones;
CREATE TRIGGER trg_contact_phones_numero_da_empresa BEFORE INSERT OR UPDATE ON public.contact_phones
  FOR EACH ROW EXECUTE FUNCTION public.fn_contact_phones_numero_da_empresa();

-- Empresas de um contato: a principal (contacts.company_id) e as ligadas. INVOKER: a RLS decide. O dono vê (para
-- poder encerrar) o vínculo com empresa de outra carteira, sem o nome dela.
DROP FUNCTION IF EXISTS public.contato_empresas(uuid);
CREATE FUNCTION public.contato_empresas(p_contact_id uuid)
RETURNS TABLE (vinculo_id uuid, company_id uuid, empresa text, papel text, cargo text, principal boolean, desde date, abre_ficha boolean)
LANGUAGE sql
STABLE
SECURITY INVOKER
SET search_path TO 'public', 'pg_temp'
AS $fn$
  SELECT NULL::uuid, c.id, c.nome_crm, 'employee_of', ct.role_title, true, NULL::date, true
    FROM public.contacts ct JOIN public.companies c ON c.id = ct.company_id
   WHERE ct.id = p_contact_id
  UNION ALL
  SELECT r.id, r.to_id, coalesce(c.nome_crm, 'Empresa de outra carteira'), r.role::text, r.metadata->>'cargo', false, r.started_at, c.id IS NOT NULL
    FROM public.entity_relationships r LEFT JOIN public.companies c ON c.id = r.to_id
   WHERE r.from_type = 'contact' AND r.from_id = p_contact_id AND r.to_type = 'company'
     AND (r.ended_at IS NULL OR r.ended_at > current_date) AND c.deleted_at IS NULL
   ORDER BY 6 DESC, 3
$fn$;
REVOKE ALL ON FUNCTION public.contato_empresas(uuid) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.contato_empresas(uuid) TO authenticated, service_role;

-- Contatos de outras empresas que também atendem esta. DEFINER de propósito: é a ÚNICA porta que o vínculo abre, e
-- entrega só nome, cargo, empresa, telefone e e-mail comerciais. CPF, nascimento, família e anotações não saem daqui
-- nem de lugar nenhum por causa do vínculo. Quem chama precisa enxergar a empresa (dono, carteira, gestor ou admin).
DROP FUNCTION IF EXISTS public.empresa_contatos_vinculados(uuid);
CREATE FUNCTION public.empresa_contatos_vinculados(p_company_id uuid)
RETURNS TABLE (vinculo_id uuid, contact_id uuid, nome text, papel text, cargo text, empresa text, telefone text, email text, desde date, abre_ficha boolean)
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path TO 'public', 'pg_catalog', 'pg_temp'
AS $fn$
  WITH eu AS MATERIALIZED (
    SELECT auth.uid() AS id, public.has_role(auth.uid(), 'admin'::public.app_role) AS admin,
           public.has_role(auth.uid(), 'manager'::public.app_role) AS gestor, public.fn_pode_ver_reprovadas_ic() AS ve_reprovada
     WHERE auth.uid() IS NOT NULL
  ), minhas AS MATERIALIZED (SELECT m AS id FROM public.fn_carteira_minhas_empresas() m)
  SELECT r.id, ct.id, btrim(concat_ws(' ', ct.first_name, ct.last_name)), r.role::text,
         coalesce(r.metadata->>'cargo', ct.role_title), pr.nome_crm,
         (SELECT p.numero FROM public.contact_phones p
           WHERE p.contact_id = ct.id AND coalesce(p.phone_type::text, '') NOT IN ('celular_pessoal', 'invalido')
             -- Confirmado por alguém, ou fixo de verdade: DDD + número que começa de 2 a 5, ou 0800/0300. Fixo de 10
             -- dígitos começando de 6 a 9 é celular antigo sem o nono dígito: espera confirmação, como os celulares.
             AND (p.numero_da_empresa OR (p.phone_type::text = 'fixo_comercial'
                  AND p.numero_normalizado ~ '^([0-9]{2}[2-5][0-9]{7}|0?[38]00[0-9]{6,7})$'))
           ORDER BY p.is_primary DESC NULLS LAST, p.created_at, p.id LIMIT 1)::text,
         (SELECT e.email FROM public.contact_emails e
           WHERE e.contact_id = ct.id AND e.email_type::text IN ('corporativo', 'comercial', 'compras', 'financeiro', 'marketing', 'nfe')
           ORDER BY e.is_primary DESC NULLS LAST, e.created_at, e.id LIMIT 1)::text,
         r.started_at,
         (ct.user_id = eu.id OR eu.gestor OR coalesce(ct.company_id IN (SELECT id FROM minhas), false))
    FROM eu
    JOIN public.companies alvo ON alvo.id = p_company_id AND alvo.deleted_at IS NULL
     AND (alvo.user_id = eu.id OR eu.admin OR eu.gestor OR alvo.id IN (SELECT id FROM minhas))
     AND (alvo.ic_reprovada_em IS NULL OR eu.ve_reprovada)
    JOIN public.entity_relationships r ON r.to_type = 'company' AND r.to_id = alvo.id AND r.from_type = 'contact'
     AND (r.ended_at IS NULL OR r.ended_at > current_date)
    JOIN public.contacts ct ON ct.id = r.from_id AND ct.deleted_at IS NULL
     AND (eu.ve_reprovada OR NOT public.fn_empresa_reprovada_ic(ct.company_id))
    LEFT JOIN public.companies pr ON pr.id = ct.company_id AND pr.deleted_at IS NULL
   ORDER BY 3
$fn$;
REVOKE ALL ON FUNCTION public.empresa_contatos_vinculados(uuid) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.empresa_contatos_vinculados(uuid) TO authenticated, service_role;
COMMENT ON FUNCTION public.empresa_contatos_vinculados(uuid) IS
  'Contatos ligados a uma empresa que o chamador enxerga: só nome, cargo, empresa e contato comercial. Única porta aberta pelo vínculo.';

-- ── 8. telefone pessoal continua pessoal ──
-- A função acima só entrega telefone comercial, mas todo celular novo era gravado como corporativo, mesmo quando a
-- pessoa escolhia "Celular Pessoal". Corpo de produção (26/12/2026) com essa única diferença. E-mail pessoal já é
-- reconhecido pelo domínio (trg_normalizar_email).
CREATE OR REPLACE FUNCTION public.trg_normalizar_telefone_contact()
 RETURNS trigger
 LANGUAGE plpgsql
 SET search_path TO 'public', 'pg_temp'
AS $function$
DECLARE
  nn         TEXT;
  eh_celular BOOLEAN;
BEGIN
  IF NEW.numero IS NOT NULL AND NEW.numero <> '' THEN
    nn := regexp_replace(NEW.numero, '[^0-9]', '', 'g');
  ELSE
    nn := regexp_replace(COALESCE(NEW.numero_normalizado, ''), '[^0-9]', '', 'g');
  END IF;

  IF nn = '' THEN RETURN NEW; END IF;

  -- Remover DDI 55 duplicado
  IF length(nn) >= 12 AND left(nn, 2) = '55' THEN
    nn := substring(nn FROM 3);
  END IF;

  -- Validação de comprimento
  IF length(nn) < 8 OR length(nn) > 13 THEN
    RAISE EXCEPTION 'Número de telefone inválido: "%" — deve ter entre 8 e 13 dígitos (recebido: % dígitos)',
      COALESCE(NEW.numero, NEW.numero_normalizado), length(nn);
  END IF;

  NEW.numero_normalizado := nn;
  NEW.numero_e164        := '+55' || nn;

  eh_celular := (length(nn) = 11 AND substring(nn FROM 3 FOR 1) = '9');

  IF TG_OP = 'INSERT' OR
     (TG_OP = 'UPDATE' AND OLD.numero IS DISTINCT FROM NEW.numero)
  THEN
    IF NEW.phone_type = 'celular_pessoal'::phone_type THEN
      -- Escolha explícita de quem cadastra (o padrão da coluna é outro): não vira corporativo.
      NEW.is_whatsapp := COALESCE(NEW.is_whatsapp, eh_celular);
    ELSIF eh_celular THEN
      NEW.phone_type  := 'celular_corporativo'::phone_type;
      NEW.is_whatsapp := true;
    ELSE
      NEW.phone_type  := 'fixo_comercial'::phone_type;
      NEW.is_whatsapp := COALESCE(NEW.is_whatsapp, false);
    END IF;
  END IF;

  RETURN NEW;
END;
$function$;

-- ── 9. sugestão de rapport só para contato que se enxerga ──
-- Incluir sugestão pede enxergar o contato. Ler e alterar as próprias continua igual.
DROP POLICY IF EXISTS "Users can manage their suggested rapport" ON public.suggested_rapport_intel;
CREATE POLICY "Users can manage their suggested rapport" ON public.suggested_rapport_intel FOR ALL TO authenticated
  USING ((SELECT auth.uid()) = user_id)
  WITH CHECK ((SELECT auth.uid()) = user_id AND EXISTS (SELECT 1 FROM public.contacts c WHERE c.id = suggested_rapport_intel.contact_id));

RESET lock_timeout;

-- DOWN MIGRATION (rollback manual; os papéis e vínculos gravados ficam nas tabelas)
-- DROP TRIGGER IF EXISTS trg_companies_papeis_novo ON public.companies;
-- DROP TRIGGER IF EXISTS trg_companies_papeis_mudou ON public.companies;
-- DROP TRIGGER IF EXISTS trg_companies_vinculos_fusao ON public.companies;
-- DROP TRIGGER IF EXISTS trg_contacts_vinculos_fusao ON public.contacts;
-- DROP TRIGGER IF EXISTS trg_entity_relationships_pontas_fixas ON public.entity_relationships;
-- DROP TRIGGER IF EXISTS trg_entity_relationships_um_principal ON public.entity_relationships;
-- DROP FUNCTION IF EXISTS public.empresa_papel_definir(uuid, text, boolean, text), public.contato_empresas(uuid), public.empresa_contatos_vinculados(uuid);
-- cadastro_papel_empresa: recriar a partir da 20261221214000.
-- validate_entity_relationship: recriar a partir da 20260712215719 (INVOKER, confere as duas pontas em toda alteração e
--   desmarca o principal anterior).
-- trg_normalizar_telefone_contact: recriar a partir da 20260306192439.
-- trg_fn_sync_company_supplier e trg_fn_sync_company_carrier: ALTER FUNCTION ... SECURITY INVOKER.
-- DROP TRIGGER IF EXISTS trg_contact_phones_numero_da_empresa ON public.contact_phones;  -- as três colunas ficam: são o registro de quem confirmou
-- "Users can manage their suggested rapport" (suggested_rapport_intel): recriar com WITH CHECK ((SELECT auth.uid()) = user_id).
-- Regras de entity_relationships que esta migration retirou (texto de produção em 26/12/2026):
--   DROP POLICY IF EXISTS entity_relationships_leitura ON public.entity_relationships;
--   DROP POLICY IF EXISTS entity_relationships_criar ON public.entity_relationships;
--   DROP POLICY IF EXISTS entity_relationships_encerrar ON public.entity_relationships;
--   CREATE POLICY "auth users read entity_relationships" ON public.entity_relationships FOR SELECT TO authenticated USING (true);
--   CREATE POLICY "auth users insert entity_relationships" ON public.entity_relationships FOR INSERT TO authenticated
--     WITH CHECK ((SELECT auth.uid()) IS NOT NULL);
--   CREATE POLICY "creator or admin updates entity_relationships" ON public.entity_relationships FOR UPDATE TO authenticated
--     USING (created_by = (SELECT auth.uid()) OR public.has_role((SELECT auth.uid()), 'admin'::public.app_role))
--     WITH CHECK (created_by = (SELECT auth.uid()) OR public.has_role((SELECT auth.uid()), 'admin'::public.app_role));
--   CREATE POLICY "creator or admin deletes entity_relationships" ON public.entity_relationships FOR DELETE TO authenticated
--     USING (created_by = (SELECT auth.uid()) OR public.has_role((SELECT auth.uid()), 'admin'::public.app_role));
--   GRANT DELETE ON TABLE public.entity_relationships TO authenticated;
-- Restrição única antiga (só volta se não houver o mesmo vínculo encerrado e aberto; antes, conferir as repetidas):
--   DROP INDEX IF EXISTS public.uq_entity_relationships_aberto;
--   ALTER TABLE public.entity_relationships ADD CONSTRAINT entity_relationships_unique UNIQUE (from_type, from_id, to_type, to_id, role);
-- DROP FUNCTION IF EXISTS public.fn_vinculo_ponta_minha(public.entity_type, uuid),
--   public.fn_vinculo_contato_e_meu(public.entity_type, uuid, public.entity_type, uuid);  -- só depois de trocar as policies
