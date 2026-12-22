import { Helmet } from 'react-helmet-async';
import { Card, CardContent, CardHeader, CardTitle } from '@/components/ui/card';
import { Skeleton } from '@/components/ui/skeleton';
import { Switch } from '@/components/ui/switch';
import { useIsAdmin } from '@/hooks/useIsAdmin';
import { useAuth } from '@/hooks/useAuth';
import { useToast } from '@/hooks/use-toast';
import { useMutation, useQuery, useQueryClient } from '@tanstack/react-query';
import { supabase } from '@/integrations/supabase/client';
import { ErrorState } from '@/components/feedback/ErrorState';
import { EmptyState } from '@/components/ui/empty-state';
import { parseApiError } from '@/lib/errorMessages';
import { ShieldCheck } from 'lucide-react';

type AppRole = 'admin' | 'manager' | 'salesperson' | 'moderator' | 'user' | 'compras' | 'financeiro';

const ROLES: AppRole[] = ['admin', 'manager', 'salesperson', 'moderator', 'user', 'compras', 'financeiro'];

interface MatrixRow {
  role: AppRole;
  permissionId: string;
  permissionName: string;
  module: string;
  action: string;
  granted: boolean;
}

export default function RolePermissionsPage() {
  const { user } = useAuth();
  const { isAdmin, isLoading: adminLoading } = useIsAdmin();
  const { toast } = useToast();
  const queryClient = useQueryClient();

  const { data: rows = [], isLoading, isError, error, refetch, isFetching } = useQuery({
    queryKey: ['role-permissions-matrix', user?.id],
    queryFn: async (): Promise<MatrixRow[]> => {
      const [permissionsRes, linksRes] = await Promise.all([
        supabase.from('permissions').select('id, module, name, action').order('module').limit(1000),
        supabase.from('role_permissions').select('role, permission_id').limit(10000),
      ]);
      if (permissionsRes.error) throw permissionsRes.error;
      if (linksRes.error) throw linksRes.error;

      const permissions = Array.isArray(permissionsRes.data) ? permissionsRes.data : [];
      const links = Array.isArray(linksRes.data) ? linksRes.data : [];
      const granted = new Set(links.map((l) => `${l.role}:${l.permission_id}`));

      const matrix: MatrixRow[] = [];
      for (const p of permissions) {
        for (const role of ROLES) {
          matrix.push({
            role,
            permissionId: p.id,
            permissionName: p.name,
            module: p.module ?? 'outros',
            action: p.action,
            granted: granted.has(`${role}:${p.id}`),
          });
        }
      }
      return matrix;
    },
    enabled: isAdmin,
    staleTime: 30_000,
    refetchOnWindowFocus: false,
  });

  const toggle = useMutation({
    mutationFn: async (row: MatrixRow) => {
      if (row.granted) {
        const { error: delError } = await supabase
          .from('role_permissions')
          .delete()
          .eq('role', row.role)
          .eq('permission_id', row.permissionId);
        if (delError) throw delError;
        return { granted: false };
      }
      const { error: insError } = await supabase
        .from('role_permissions')
        .insert({ role: row.role, permission_id: row.permissionId });
      if (insError) throw insError;
      return { granted: true };
    },
    onSuccess: (result, row) => {
      queryClient.setQueryData<MatrixRow[]>(['role-permissions-matrix', user?.id], (current) =>
        (current ?? []).map((r) =>
          r.role === row.role && r.permissionId === row.permissionId ? { ...r, granted: result.granted } : r,
        ),
      );
      toast({
        title: result.granted ? 'Permissão concedida' : 'Permissão removida',
        description: `${row.permissionName} · ${row.role}`,
      });
      void queryClient.invalidateQueries({ queryKey: ['user-permissions'] });
    },
    onError: (e, row) => {
      toast({
        title: 'Não foi possível salvar a alteração',
        description: parseApiError(e, `Falha ao alterar ${row.permissionName} · ${row.role}`),
        variant: 'destructive',
      });
      void refetch();
    },
  });

  if (adminLoading || isLoading) return <Skeleton className="h-64 m-6" />;
  if (!isAdmin) return <p className="p-6 text-muted-foreground">Acesso restrito.</p>;
  if (isError) {
    return (
      <div className="container mx-auto p-4 md:p-6 max-w-5xl">
        <ErrorState
          title="Não foi possível carregar a matriz de permissões"
          description={parseApiError(error)}
          onRetry={() => { void refetch(); }}
          isRetrying={isFetching}
        />
      </div>
    );
  }

  const byModule = rows.reduce((acc, r) => {
    if (!acc[r.module]) acc[r.module] = [];
    acc[r.module].push(r);
    return acc;
  }, {} as Record<string, MatrixRow[]>);

  const modules = Object.keys(byModule).sort();

  return (
    <>
      <Helmet><title>Papéis × Permissões · SINGU CRM</title></Helmet>
      <div className="container mx-auto p-4 md:p-6 max-w-5xl space-y-4">
        <div>
          <h1 className="text-2xl font-bold">Papéis × Permissões</h1>
          <p className="text-sm text-muted-foreground">
            Ligue ou desligue cada permissão por papel. A alteração vale imediatamente para os usuários do papel.
          </p>
        </div>

        {rows.length === 0 && (
          <EmptyState
            icon={ShieldCheck}
            title="Nenhuma permissão cadastrada"
            description="Cadastre permissões na tabela permissions para poder distribuí-las por papel."
          />
        )}

        {modules.map((module) => {
          const moduleRows = byModule[module];
          return (
            <Card key={module}>
              <CardHeader>
                <CardTitle className="text-sm capitalize">{module}</CardTitle>
              </CardHeader>
              <CardContent className="overflow-x-auto">
                <table className="w-full text-xs">
                  <thead>
                    <tr className="text-left text-muted-foreground">
                      <th className="py-1 pr-3 font-medium">Permissão</th>
                      <th className="py-1 px-2 font-medium">Ação</th>
                      {ROLES.map((role) => (
                        <th key={role} className="py-1 px-2 font-medium text-center">{role}</th>
                      ))}
                    </tr>
                  </thead>
                  <tbody>
                    {Object.values(
                      moduleRows.reduce((acc, r) => {
                        const key = r.permissionId;
                        if (!acc[key]) acc[key] = { name: r.permissionName, action: r.action, cells: {} };
                        acc[key].cells[r.role] = r;
                        return acc;
                      }, {} as Record<string, { name: string; action: string; cells: Partial<Record<AppRole, MatrixRow>> }>),
                    ).map((perm) => (
                      <tr key={perm.name} className="border-t border-border/40">
                        <td className="py-2 pr-3 font-mono">{perm.name}</td>
                        <td className="py-2 px-2 text-muted-foreground">{perm.action}</td>
                        {ROLES.map((role) => {
                          const cell = perm.cells[role];
                          if (!cell) return <td key={role} className="py-2 px-2" />;
                          const isSaving = toggle.isPending && toggle.variables?.role === role && toggle.variables?.permissionId === cell.permissionId;
                          return (
                            <td key={role} className="py-2 px-2 text-center">
                              <Switch
                                checked={cell.granted}
                                disabled={isSaving}
                                onCheckedChange={() => toggle.mutate(cell)}
                                aria-label={`${cell.granted ? 'Remover' : 'Conceder'} ${cell.permissionName} para ${role}`}
                              />
                            </td>
                          );
                        })}
                      </tr>
                    ))}
                  </tbody>
                </table>
              </CardContent>
            </Card>
          );
        })}

        {toggle.isError && (
          <p className="text-xs text-destructive">A última alteração não foi salva. Tente novamente.</p>
        )}
      </div>
    </>
  );
}
