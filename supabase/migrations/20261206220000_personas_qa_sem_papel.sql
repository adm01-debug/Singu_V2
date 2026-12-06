-- Personas de CI precisam ficar sem papel (scripts/rls-matrix/README.md e
-- 20261125091000_rbac_popula_papeis: "As identidades sinteticas de QA (qa-rls-baseline,
-- qa.agente.ia, sentinel-deny-*, e2e@, qa-nav-*) ficam SEM papel de proposito").
--
-- Em 2026-12-01 as contas qa.*/sentinel-*/e2e@ receberam salesperson (grant manual fora
-- deste repositorio). Com papel, o job rls-baseline mede outra persona e acusa
-- "user_roles [authenticated_sem_role]: 0 -> 1" em vez de exposicao real: o guard fica
-- vermelho de forma permanente. Esta migration devolve as contas ao estado sem papel.
--
-- E idempotente: em banco novo nao ha o que remover.

DELETE FROM public.user_roles ur
USING auth.users u
WHERE ur.user_id = u.id
  AND (
    u.email LIKE 'qa-rls-baseline@%'
    OR u.email LIKE 'qa.agente.ia@%'
    OR u.email LIKE 'qa-nav-%@%'
    OR u.email LIKE 'sentinel-deny-%@%'
    OR u.email LIKE 'sentinel-%@%'
    OR u.email LIKE 'e2e@%'
  );
