import { BarChart3, Trophy } from 'lucide-react';
import { Card, CardContent, CardHeader, CardTitle } from '@/components/ui/card';
import { Skeleton } from '@/components/ui/skeleton';
import { Progress } from '@/components/ui/progress';
import { Button } from '@/components/ui/button';
import { useDISCConversionMetrics } from '@/hooks/useDISCConversionMetrics';
import { useEdgeFunctionActions } from '@/hooks/useEdgeFunctionActions';
import { Loader2 } from 'lucide-react';
import { cn } from '@/lib/utils';
import { DISCSemDados } from '@/components/analytics/DISCPanelEmptyStates';

const DISC_COLORS: Record<string, string> = {
  D: 'text-destructive',
  I: 'text-warning',
  S: 'text-success',
  C: 'text-info',
};

export function DISCConversionMetricsPanel() {
  const { metrics, loading, isError, bestProfile, overallConversionRate, refetch } = useDISCConversionMetrics();
  const { runRFMAnalyzer, loading: actionLoading } = useEdgeFunctionActions();

  if (loading) return <Skeleton className="h-40 rounded-lg" />;

  if (isError) {
    return (
      <Card>
        <CardContent className="space-y-2 py-4 text-center">
          <p className="text-sm text-muted-foreground">Não foi possível calcular a conversão por perfil DISC.</p>
          <Button variant="outline" size="sm" onClick={() => refetch()}>Tentar novamente</Button>
        </CardContent>
      </Card>
    );
  }

  if (metrics.length === 0) {
    return (
      <DISCSemDados
        titulo="Conversão por Perfil DISC"
        descricao="Nenhum contato tem perfil comportamental analisado. A conversão por perfil aparece depois que a análise DISC de um contato é gerada (aba DISC do contato ou análise automática das conversas)."
      />
    );
  }

  return (
    <Card>
      <CardHeader className="pb-3">
        <div className="flex items-center justify-between">
          <CardTitle className="flex items-center gap-2 text-sm">
            <BarChart3 className="h-4 w-4 text-primary" />
            Conversão por Perfil DISC
          </CardTitle>
          <Button variant="ghost" size="sm" onClick={() => runRFMAnalyzer()} disabled={actionLoading['rfm-analyzer']}>
            {actionLoading['rfm-analyzer'] ? <Loader2 className="h-3.5 w-3.5 animate-spin" /> : '📊'}
          </Button>
        </div>
      </CardHeader>
      <CardContent>
        <div className="space-y-3">
          {/* Overall */}
          <div className="flex items-center justify-between text-sm">
            <span className="text-muted-foreground">Taxa geral de conversão</span>
            <span className="font-bold text-foreground">{overallConversionRate}%</span>
          </div>

          {/* Best profile */}
          {bestProfile && (
            <div className="flex items-center gap-2 rounded-lg border bg-success/5 p-2">
              <Trophy className="h-4 w-4 text-success" />
              <span className="text-xs text-foreground">
                Melhor perfil: <strong className={DISC_COLORS[bestProfile.disc_profile]}>{bestProfile.disc_profile}</strong>
                {' '}— {bestProfile.conversion_rate.toFixed(0)}% conversão
              </span>
            </div>
          )}

          {/* Per-profile breakdown */}
          <div className="space-y-2">
            {metrics.map(m => (
              <div key={m.disc_profile} className="space-y-1">
                <div className="flex items-center justify-between text-xs">
                  <div className="flex items-center gap-1.5">
                    <span className={cn('font-bold', DISC_COLORS[m.disc_profile])}>{m.disc_profile}</span>
                    <span className="text-muted-foreground">{m.total_contacts} contatos</span>
                  </div>
                  <span className="font-medium text-foreground">{m.conversion_rate.toFixed(0)}%</span>
                </div>
                <Progress value={m.conversion_rate} className="h-1.5" />
                <div className="flex gap-3 text-[10px] text-muted-foreground">
                  <span>✅ {m.converted_count} convertidos</span>
                  <span>❌ {m.lost_count} perdidos</span>
                  {m.average_sales_cycle_days !== null && <span>⏱ {m.average_sales_cycle_days}d ciclo</span>}
                </div>
              </div>
            ))}
          </div>
        </div>
      </CardContent>
    </Card>
  );
}
