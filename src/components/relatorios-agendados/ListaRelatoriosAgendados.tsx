import { Pause, Play } from 'lucide-react';
import { Badge } from '@/components/ui/badge';
import { Button } from '@/components/ui/button';
import { Card, CardContent, CardHeader, CardTitle } from '@/components/ui/card';
import { Skeleton } from '@/components/ui/skeleton';
import { useAlternarRelatorioAgendado, useRelatoriosAgendadosLista } from '@/hooks/useRelatoriosAgendados';

const formatarData = (iso: string | null) =>
  iso ? new Date(iso).toLocaleString('pt-BR', { dateStyle: 'short', timeStyle: 'short' }) : '—';

export function ListaRelatoriosAgendados() {
  const { data, isLoading, isError, refetch } = useRelatoriosAgendadosLista();
  const alternar = useAlternarRelatorioAgendado();

  return (
    <Card>
      <CardHeader>
        <CardTitle className="text-base">Meus relatórios agendados</CardTitle>
      </CardHeader>
      <CardContent className="space-y-2">
        {isLoading && <Skeleton className="h-16 w-full" />}
        {isError && (
          <div className="flex items-center justify-between text-sm text-destructive">
            Não foi possível carregar os agendamentos.
            <Button variant="outline" size="sm" onClick={() => void refetch()}>Tentar de novo</Button>
          </div>
        )}
        {data?.length === 0 && <p className="text-sm text-muted-foreground">Nenhum relatório agendado ainda.</p>}
        {data?.map((r) => (
          <div key={r.id} className="flex flex-wrap items-center justify-between gap-2 rounded-md border p-3">
            <div className="min-w-0 space-y-0.5">
              <p className="truncate text-sm font-medium">{r.name}</p>
              <p className="text-xs text-muted-foreground">
                {r.report_type} · {r.schedule_cron} · {(r.format ?? 'pdf').toUpperCase()} · {r.recipients.length} destinatário(s)
              </p>
              <p className="text-xs text-muted-foreground">
                Próxima execução: {formatarData(r.next_run_at)} · Última: {formatarData(r.last_run_at)}
              </p>
            </div>
            <div className="flex items-center gap-2">
              <Badge variant={r.is_active === false ? 'secondary' : 'default'}>
                {r.is_active === false ? 'Pausado' : 'Ativo'}
              </Badge>
              <Button
                variant="outline"
                size="sm"
                disabled={alternar.isPending}
                onClick={() => alternar.mutate({ id: r.id, ativo: r.is_active === false })}
              >
                {r.is_active === false ? <Play className="mr-1 h-3 w-3" aria-hidden /> : <Pause className="mr-1 h-3 w-3" aria-hidden />}
                {r.is_active === false ? 'Reativar' : 'Pausar'}
              </Button>
            </div>
          </div>
        ))}
      </CardContent>
    </Card>
  );
}
