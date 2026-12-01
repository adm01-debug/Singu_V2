import type { ReactNode } from 'react';
import { Navigate } from 'react-router-dom';
import { useRBAC } from '@/hooks/useRBAC';

interface RequirePermissionProps {
  permission: string;
  children: ReactNode;
  redirectTo?: string;
}

/**
 * Guard de permissão por rota, sobre a matriz `permissions` x `role_permissions`.
 *
 * Fecha o acesso de quem está autenticado e **não tem papel nenhum**: antes essa
 * situação liberava qualquer rota gateada ("acesso legado"), o que na prática
 * desligava o RBAC para esse usuário (SEG-010).
 *
 * Só continua liberando em dois casos, nenhum deles uma decisão de permissão:
 *  - enquanto o RBAC carrega (`isLoading`), para não piscar redirect;
 *  - quando a consulta de RBAC falhou (`isError`), porque falha de rede não é
 *    "usuário sem papel" e não deve derrubar quem tem acesso legítimo.
 */
export function RequirePermission({ permission, children, redirectTo = '/' }: RequirePermissionProps) {
  const { hasPermission, isLoading, isError } = useRBAC();

  if (isLoading || isError) return <>{children}</>;
  if (hasPermission(permission)) return <>{children}</>;

  return <Navigate to={redirectTo} replace />;
}

export default RequirePermission;
