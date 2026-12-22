import { Card, CardContent, CardHeader, CardTitle, CardDescription } from '@/components/ui/card';
import { Button } from '@/components/ui/button';
import { Badge } from '@/components/ui/badge';
import { Skeleton } from '@/components/ui/skeleton';
import { Ban, Check } from 'lucide-react';
import { useAccessBlockedLog } from '@/hooks/useAccessBlockedLog';

const MOTIVOS: Record<string, string> = {
  ip_blocked: 'IP fora da lista',
  geo_blocked: 'País não liberado',
  ip_indisponivel: 'IP não identificado',
  geo_indisponivel: 'País não identificado',
  ip_not_whitelisted: 'IP fora da lista',
  geo_not_whitelisted: 'País não liberado',
};

function formatarData(iso: string): string {
  return new Date(iso).toLocaleString('pt-BR', { dateStyle: 'short', timeStyle: 'short' });
}

/** SEGU-063: mostra as tentativas recusadas pela política de IP/país. */
export function AccessBlockedLogPanel() {
  const { bloqueios, isLoading, abertos, resolver } = useAccessBlockedLog();

  return (
    <Card>
      <CardHeader>
        <CardTitle className="text-sm flex items-center gap-2">
          <Ban className="h-4 w-4 text-primary" />Acessos recusados
          {abertos > 0 && <Badge variant="destructive" className="text-[10px] ml-auto">{abertos} sem análise</Badge>}
        </CardTitle>
        <CardDescription className="text-xs">
          Tentativas barradas pela política de IP/país — as últimas 50
        </CardDescription>
      </CardHeader>
      <CardContent className="space-y-2">
        {isLoading ? (
          <div className="space-y-2">{[1, 2].map(i => <Skeleton key={i} className="h-12" />)}</div>
        ) : bloqueios.length === 0 ? (
          <p className="text-xs text-muted-foreground text-center py-3">Nenhum acesso recusado até agora.</p>
        ) : (
          bloqueios.map((b) => (
            <div key={b.id} className="flex items-start justify-between gap-3 p-2 rounded-lg bg-muted/40">
              <div className="min-w-0">
                <div className="flex items-center gap-2 flex-wrap">
                  <span className="text-sm font-mono">{b.ip_address ?? 'IP desconhecido'}</span>
                  <Badge variant={b.is_resolved ? 'secondary' : 'destructive'} className="text-[10px]">
                    {MOTIVOS[b.block_reason] ?? b.block_reason}
                  </Badge>
                  {b.is_resolved && <Badge variant="outline" className="text-[10px]">analisado</Badge>}
                </div>
                <p className="text-[10px] text-muted-foreground truncate">
                  {formatarData(b.created_at)}
                  {b.city ? ` · ${b.city}` : ''}
                  {b.country_code ? ` · ${b.country_code}` : ''}
                  {b.attempted_endpoint ? ` · ${b.attempted_endpoint}` : ''}
                </p>
              </div>
              {!b.is_resolved && (
                <Button
                  variant="ghost"
                  size="sm"
                  title="Marcar como analisado"
                  onClick={() => resolver.mutate(b.id)}
                  disabled={resolver.isPending}
                >
                  <Check className="h-3.5 w-3.5" />
                </Button>
              )}
            </div>
          ))
        )}
      </CardContent>
    </Card>
  );
}
