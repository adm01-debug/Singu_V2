-- SEGU-067: o controle de acesso por permissao fina existia pela metade.
-- `public.permissions` (29 linhas em producao), `public.role_permissions` (66) e
-- `public.user_roles` (13) estavam povoados, mas nenhuma funcao sabia responder
-- "o usuario X pode fazer Y?" — a migration 20261207262000 so citava
-- `has_permission` num comentario. Resultado: toda autorizacao na app caia em
-- `has_role` (admin/manager/user), sem usar a matriz de permissoes que ja existia.

CREATE OR REPLACE FUNCTION public.has_permission(_user_id uuid, _permission text)
RETURNS boolean
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path TO 'public'
AS $$
  SELECT EXISTS (
    SELECT 1
    FROM public.user_roles ur
    JOIN public.role_permissions rp ON rp.role = ur.role
    JOIN public.permissions p ON p.id = rp.permission_id
    WHERE ur.user_id = _user_id
      AND (p.name = _permission
           OR p.resource || ':' || p.action = _permission)
  );
$$;

COMMENT ON FUNCTION public.has_permission(uuid, text) IS
  'Diz se o usuario tem a permissao (aceita o nome, ex. view_clients, ou resource:action, ex. clients:view). SECURITY DEFINER para poder ser chamada em policies sem exigir leitura direta das tabelas de permissao.';

-- Mesma variante sem argumento usada pelo resto do schema (auth.uid()).
CREATE OR REPLACE FUNCTION public.has_permission(_permission text)
RETURNS boolean
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path TO 'public'
AS $$
  SELECT public.has_permission(auth.uid(), _permission);
$$;

COMMENT ON FUNCTION public.has_permission(text) IS
  'Idem a has_permission(uuid, text), mas para o usuario da sessao (auth.uid()).';

REVOKE ALL ON FUNCTION public.has_permission(uuid, text) FROM PUBLIC;
REVOKE ALL ON FUNCTION public.has_permission(text) FROM PUBLIC;
GRANT EXECUTE ON FUNCTION public.has_permission(uuid, text) TO authenticated, service_role;
GRANT EXECUTE ON FUNCTION public.has_permission(text) TO authenticated, service_role;
