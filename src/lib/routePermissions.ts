/**
 * Mapa rota -> permissao da matriz RBAC (`permissions` x `role_permissions`).
 *
 * Fonte unica para a guarda de rota (`RequirePermission`) e para os menus: o menu
 * nao anuncia uma pagina que o guarda vai bloquear. Rota fora do mapa e liberada.
 */
export const ROUTE_PERMISSIONS: Record<string, string> = {
  '/analytics': 'view_analytics',
  '/funil-vendas': 'view_analytics',
  '/nlp-analytics': 'view_analytics',
  '/configuracoes': 'view_settings',
  '/intelligence/auditoria': 'view_audit',
  '/intelligence/relacionamento/auditoria': 'view_audit',
  '/metas': 'view_goals',
  '/comissoes': 'view_sales',
  '/sequencias': 'view_cadences',
  '/playbooks': 'view_playbooks',
  '/playbooks/new': 'view_playbooks',
  '/playbooks/:id': 'view_playbooks',
  '/playbooks/battle-cards/:id': 'view_playbooks',
  '/playbooks/battle-cards/new': 'view_playbooks',
  '/playbooks/:id/edit': 'view_playbooks',
  '/playbooks/battle-cards/:id/edit': 'view_playbooks',
};

/** Rotas montadas sob `<Admin>` (RequireAdmin) fora da matriz de permissoes. */
export const ADMIN_ONLY_ROUTES = new Set<string>(['/rodizio']);

/**
 * Mesma decisao do `RequirePermission`, para o menu nao anunciar pagina que o guarda
 * vai bloquear: quem nao tem papel nao ve rota gateada. Fica visivel so enquanto o
 * RBAC carrega ou quando a consulta falhou (`isError`) — nenhum dos dois e decisao
 * de permissao. O parametro `userRoles` segue na assinatura porque o chamador ja o
 * tem e ele distingue "sem papel" de "ainda carregando".
 */
export function canAccessRoute(
  url: string,
  hasPermission: (permission: string) => boolean,
  userRoles: readonly string[],
  isLoading: boolean,
  isError = false,
): boolean {
  const required = ROUTE_PERMISSIONS[url];
  // Rotas cujo <Route> usa o guarda `Admin` (RequireAdmin) nao estao na matriz de
  // permissoes: sem esta lista o menu anunciaria a pagina e o guarda redirecionaria
  // o usuario em silencio. ROT-14.
  if (ADMIN_ONLY_ROUTES.has(url)) {
    if (isLoading || isError) return true;
    return userRoles.includes('admin');
  }
  if (!required) return true;
  if (isLoading || isError) return true;
  if (userRoles.length === 0) return false;
  return hasPermission(required);
}
