import { AlertCircle, CalendarDays } from 'lucide-react';
import { Badge } from '@/components/ui/badge';
import { Button } from '@/components/ui/button';
import { Card, CardContent, CardDescription, CardHeader, CardTitle } from '@/components/ui/card';
import { Skeleton } from '@/components/ui/skeleton';
import { useEventosAgenda } from '@/hooks/useEventoStatus';
import { EventoStatusSelect } from '@/components/notificacoes-eventos/EventoStatusSelect';

function formatarInicio(iso: string): string {
  return new Date(iso).toLocaleString('pt-BR', { dateStyle: 'short', timeStyle: 'short' });
}

/** Eventos da agenda (7 dias atrás até 30 dias à frente) com troca de status. */
export function EventosAgendaCard() {
  const eventos = useEventosAgenda();
  const lista = eventos.data ?? [];

  return (
    <Card>
      <CardHeader>
        <CardTitle className="flex items-center gap-2">
          <CalendarDays className="h-5 w-5 text-primary" />
          Eventos da agenda
        </CardTitle>
        <CardDescription>Confirme, conclua ou cancele seus compromissos sem sair daqui.</CardDescription>
      </CardHeader>
      <CardContent className="space-y-2">
        {eventos.isLoading && (
          <div className="space-y-2">
            <Skeleton className="h-14 w-full" />
            <Skeleton className="h-14 w-full" />
          </div>
        )}
        {!eventos.isLoading && eventos.error && (
          <div className="flex items-center justify-between gap-3 rounded-md border border-destructive/40 bg-destructive/10 p-3 text-sm text-destructive">
            <span className="flex items-center gap-2">
              <AlertCircle className="h-4 w-4" />
              Não foi possível carregar os eventos.
            </span>
            <Button size="sm" variant="outline" onClick={() => void eventos.refetch()}>Tentar de novo</Button>
          </div>
        )}
        {!eventos.isLoading && !eventos.error && lista.length === 0 && (
          <p className="py-6 text-center text-sm text-muted-foreground">Nenhum evento neste período.</p>
        )}
        {lista.map((e) => (
          <div key={e.id} className="flex flex-col gap-2 rounded-md border p-3 sm:flex-row sm:items-center sm:justify-between">
            <div className="min-w-0 space-y-1">
              <p className="truncate text-sm font-medium text-foreground">{e.title}</p>
              <div className="flex flex-wrap items-center gap-2 text-xs text-muted-foreground">
                <span>{formatarInicio(e.start_time)}</span>
                {e.event_type && <Badge variant="outline">{e.event_type}</Badge>}
                {e.location && <span className="truncate">{e.location}</span>}
              </div>
            </div>
            <EventoStatusSelect
              eventoId={e.id}
              titulo={e.title}
              statusAtual={e.status}
              inicio={e.start_time}
            />
          </div>
        ))}
      </CardContent>
    </Card>
  );
}
