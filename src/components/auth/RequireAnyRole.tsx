import type { ReactNode } from 'react';
import { Navigate } from 'react-router-dom';
import { PageLoadingFallback } from '@/components/feedback/PageLoadingFallback';
import { useRBAC } from '@/hooks/useRBAC';

/**
 * Guarda de rota por papel (`user_roles`): entra quem tem pelo menos um dos papéis. A permissão de
 * verdade fica no banco (as RPCs checam o papel); a guarda só evita abrir uma tela vazia.
 */
export function RequireAnyRole({ roles, children }: { roles: readonly string[]; children: ReactNode }) {
  const { userRoles, isLoading, isError } = useRBAC();
  if (isLoading) return <PageLoadingFallback />;
  if (isError) {
    return <p role="alert" className="p-6 text-sm text-destructive">Não foi possível conferir seu acesso. Recarregue a página.</p>;
  }
  const papeis = userRoles.map(String);
  if (!roles.some((r) => papeis.includes(r))) return <Navigate to="/" replace />;
  return <>{children}</>;
}
