import { Zap, MessageSquare } from 'lucide-react';
import { Card, CardContent, CardHeader, CardTitle } from '@/components/ui/card';
import { ExternalDataCard } from '@/components/ui/external-data-card';
import { useContactEffectiveness } from '@/hooks/useContactEffectiveness';

interface Props { contactId: string; }

export function EffectivenessWidget({ contactId }: Props) {
  const { data, isLoading, error, refetch } = useContactEffectiveness(contactId);

  return (
    <ExternalDataCard
      title="Efetividade"
      icon={<Zap className="h-4 w-4 text-primary" />}
      isLoading={isLoading}
      error={error}
      onRetry={refetch}
      hasData={!!data?.total_interactions}
      emptyMessage="Sem interações nos últimos 90 dias"
    >
      <Card>
        <CardHeader className="pb-2">
          <CardTitle className="flex items-center gap-2 text-sm font-medium">
            <Zap className="h-4 w-4 text-primary" />
            Efetividade Comercial
          </CardTitle>
        </CardHeader>
        <CardContent className="space-y-3">
          <div className="flex items-center gap-1.5 text-xs">
            <MessageSquare className="h-3 w-3 text-muted-foreground" />
            <span className="text-muted-foreground">Interações (90 dias)</span>
            <span className="ml-auto font-medium tabular-nums">{data?.total_interactions}</span>
          </div>
          <p className="text-[10px] text-muted-foreground">
            Conversão, ticket médio, ciclo, taxa de resposta e melhor canal ainda não são medidos aqui.
          </p>
        </CardContent>
      </Card>
    </ExternalDataCard>
  );
}
