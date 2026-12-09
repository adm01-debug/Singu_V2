import { Loader2, RefreshCw } from 'lucide-react';
import { Card, CardContent, CardDescription, CardHeader, CardTitle } from '@/components/ui/card';
import { Badge } from '@/components/ui/badge';
import { Button } from '@/components/ui/button';
import { Skeleton } from '@/components/ui/skeleton';
import {
  useAtualizarRealizadoPrevisao,
  useMetasUsuario,
  usePrevisoesVendas,
  useRecalcularMetas,
} from '@/hooks/useQualidadeOperacao';

const moeda = (v: number | null) =>
  (v ?? 0).toLocaleString('pt-BR', { style: 'currency', currency: 'BRL' });

const rotuloMes = (iso: string) =>
  new Date(`${iso.slice(0, 7)}-01T12:00:00`).toLocaleDateString('pt-BR', { month: 'long', year: 'numeric' });

function PrevisoesBloco() {
  const previsoes = usePrevisoesVendas();
  const meses = (previsoes.data ?? []).map((p) => p.forecast_month);
  const atualizar = useAtualizarRealizadoPrevisao(meses);

  return (
    <Card>
      <CardHeader>
        <CardTitle>Previsão de vendas: realizado</CardTitle>
        <CardDescription>Recalcula o valor realizado do mês com os negócios ganhos.</CardDescription>
      </CardHeader>
      <CardContent className="space-y-2">
        {previsoes.isLoading && <Skeleton className="h-16 w-full" />}
        {previsoes.isError && <p className="text-sm text-destructive">Não foi possível carregar as previsões.</p>}
        {previsoes.data?.length === 0 && <p className="text-sm text-muted-foreground">Nenhuma previsão cadastrada.</p>}
        {previsoes.data?.map((p) => (
          <div key={p.id} className="flex flex-wrap items-center gap-2 text-sm">
            <span className="w-40 capitalize">{rotuloMes(p.forecast_month)}</span>
            <span className="flex-1 text-muted-foreground">
              Previsto {moeda(p.predicted_value)} · Realizado {moeda(p.actual_value)}
            </span>
            <Button
              size="sm"
              variant="outline"
              disabled={atualizar.isPending}
              onClick={() => atualizar.mutate(p.forecast_month.slice(0, 7))}
            >
              {atualizar.isPending && atualizar.variables === p.forecast_month.slice(0, 7) ? (
                <Loader2 className="mr-1 h-4 w-4 animate-spin" />
              ) : (
                <RefreshCw className="mr-1 h-4 w-4" />
              )}
              Atualizar realizado
            </Button>
          </div>
        ))}
      </CardContent>
    </Card>
  );
}

function MetasBloco() {
  const metas = useMetasUsuario();
  const recalcular = useRecalcularMetas();

  return (
    <Card>
      <CardHeader>
        <CardTitle>Metas em andamento</CardTitle>
        <CardDescription>Recalcula o progresso das suas metas a partir de negócios, interações e empresas.</CardDescription>
      </CardHeader>
      <CardContent className="space-y-2">
        <Button disabled={recalcular.isPending} onClick={() => recalcular.mutate()}>
          {recalcular.isPending ? <Loader2 className="mr-2 h-4 w-4 animate-spin" /> : <RefreshCw className="mr-2 h-4 w-4" />}
          Recalcular progresso
        </Button>
        {metas.isLoading && <Skeleton className="h-16 w-full" />}
        {metas.isError && <p className="text-sm text-destructive">Não foi possível carregar as metas.</p>}
        {metas.data?.length === 0 && <p className="text-sm text-muted-foreground">Nenhuma meta em andamento.</p>}
        {metas.data?.map((m) => (
          <div key={m.id} className="flex flex-wrap items-center gap-2 text-sm">
            <span className="w-40">{m.goal_type}</span>
            <span className="flex-1 text-muted-foreground">
              {m.current_value ?? 0} de {m.target_value} · até {new Date(`${m.period_end}T12:00:00`).toLocaleDateString('pt-BR')}
            </span>
            {m.is_achieved && <Badge>Atingida</Badge>}
          </div>
        ))}
      </CardContent>
    </Card>
  );
}

export function PrevisaoMetasCard() {
  return (
    <div className="space-y-4">
      <PrevisoesBloco />
      <MetasBloco />
    </div>
  );
}
