import { Helmet } from 'react-helmet-async';
import { Card, CardContent, CardHeader, CardTitle } from '@/components/ui/card';
import { Badge } from '@/components/ui/badge';
import { Skeleton } from '@/components/ui/skeleton';
import { useIsAdmin } from '@/hooks/useIsAdmin';
import { useAuth } from '@/hooks/useAuth';
import { useQuery } from '@tanstack/react-query';
import { supabase } from '@/integrations/supabase/client';
import { ErrorState } from '@/components/feedback/ErrorState';
import { EmptyState } from '@/components/ui/empty-state';
import { parseApiError } from '@/lib/errorMessages';
import { ShieldCheck } from 'lucide-react';

export default function PermissionsPage() {
  const { user } = useAuth();
  const { isAdmin, isLoading: adminLoading } = useIsAdmin();

  const { data: permissions = [], isLoading, isError, error, refetch, isFetching } = useQuery({
    queryKey: ['all-permissions', user?.id],
    queryFn: async () => {
      const { data, error: queryError } = await supabase.from('permissions').select('id, module, name, action, description, created_at').order('module')
      .limit(200);
      if (queryError) throw queryError;
      return Array.isArray(data) ? data : [];
    },
    enabled: isAdmin,
    staleTime: 60_000,
    refetchOnWindowFocus: false,
  });

  if (adminLoading || isLoading) return <Skeleton className="h-64 m-6" />;
  if (!isAdmin) return <p className="p-6 text-muted-foreground">Acesso restrito.</p>;
  if (isError) {
    return (
      <div className="container mx-auto p-4 md:p-6 max-w-3xl">
        <ErrorState
          title="Não foi possível carregar as permissões"
          description={parseApiError(error)}
          onRetry={() => { void refetch(); }}
          isRetrying={isFetching}
        />
      </div>
    );
  }

  const grouped = permissions.reduce((acc: Record<string, typeof permissions>, p) => {
    if (!acc[p.module ?? 'outros']) acc[p.module ?? 'outros'] = [] as typeof permissions;
    acc[p.module ?? 'outros'].push(p);
    return acc;
  }, {} as Record<string, typeof permissions>);

  return (
    <>
      <Helmet><title>Permissões · SINGU CRM</title></Helmet>
      <div className="container mx-auto p-4 md:p-6 max-w-3xl space-y-4">
        <h1 className="text-2xl font-bold">Permissões do Sistema</h1>
        {permissions.length === 0 && (
          <EmptyState
            icon={ShieldCheck}
            title="Nenhuma permissão cadastrada"
            description="A matriz RBAC ainda não tem permissões cadastradas. Atribua-as por papel em Papéis e Permissões."
          />
        )}
        {Object.entries(grouped).map(([module, perms]) => (
          <Card key={module}>
            <CardHeader><CardTitle className="text-sm capitalize">{module}</CardTitle></CardHeader>
            <CardContent className="space-y-2">
              {perms.map(p => (
                <div key={p.id} className="flex items-center justify-between p-2 rounded bg-muted/30">
                  <div>
                    <p className="text-sm font-mono">{p.name}</p>
                    <p className="text-xs text-muted-foreground">{p.description}</p>
                  </div>
                  <Badge variant="outline" className="text-[10px]">{p.action}</Badge>
                </div>
              ))}
            </CardContent>
          </Card>
        ))}
      </div>
    </>
  );
}
