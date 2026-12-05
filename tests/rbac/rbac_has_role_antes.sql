-- Definições ANTIGAS que a migration 20261204120000 substitui, reproduzidas do repositório:
--   * has_role (20260323155106_4e591bd9): SECURITY DEFINER lendo user_roles sem RLS;
--   * policy user_roles_auth_select (20260417104948): (user_id = auth.uid()
--     OR has_role((SELECT auth.uid()), 'admin')), avaliada com o privilégio de quem consulta.
-- Cenário sem a correção: a policy aponta para has_role, que aqui é a versão DEFINER (qualquer conta
-- perguntava papel de outra conta). Cenário "aplicação incompleta": só a troca de has_role por
-- INVOKER entrou, sem atualizar a policy — o admin deixa de ver as PRÓPRIAS linhas, porque a
-- verificação interna já não enxerga user_roles sem RLS (é o "perdeu a própria linha" do teste).
CREATE OR REPLACE FUNCTION public.has_role(_user_id uuid, _role app_role)
RETURNS boolean
LANGUAGE sql
STABLE SECURITY DEFINER
SET search_path = public
AS $$
  SELECT EXISTS (
    SELECT 1 FROM public.user_roles
    WHERE user_id = _user_id AND role = _role
  )
$$;
-- A policy antiga NÃO é recriada aqui: o controle já deixa a de admin (rbac_controle_admins) e, com
-- as DUAS ativas e apontando para a has_role DEFINER, o vazamento continua mesmo depois da migration
-- só reescrever a de admin. A policy que a migration substitui é recriada logo ANTES dela, no run.sh.
GRANT EXECUTE ON FUNCTION public.has_role(uuid, public.app_role) TO authenticated, persona;

