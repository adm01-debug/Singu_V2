import { useState } from 'react';
import { Inbox, RotateCcw } from 'lucide-react';
import { Badge } from '@/components/ui/badge';
import { Button } from '@/components/ui/button';
import { Card, CardContent, CardDescription, CardHeader, CardTitle } from '@/components/ui/card';
import { EmptyState } from '@/components/ui/empty-state';
import { Select, SelectContent, SelectItem, SelectTrigger, SelectValue } from '@/components/ui/select';
import { Skeleton } from '@/components/ui/skeleton';
import { Table, TableBody, TableCell, TableHead, TableHeader, TableRow } from '@/components/ui/table';
import { useActionToast } from '@/hooks/useActionToast';
import {
  STATUS_ENTREGA, useFilaBarramento, useReenfileirarEntrega,
  type StatusEntrega,
} from '@/hooks/useBarramento';
import { CLASSE_BADGE, fmtData, mensagemDoErro } from './barramentoUi';

export function FilaBarramento() {
  const [status, setStatus] = useState<StatusEntrega | 'todos'>('todos');
  const { data: fila, isLoading, error } = useFilaBarramento(status, 200);
  const reenfileirar = useReenfileirarEntrega();
  const aviso = useActionToast();

  return (
    <Card>
      <CardHeader className="flex flex-row items-start justify-between gap-4">
        <div>
          <CardTitle>Fila de saída</CardTitle>
          <CardDescription>
            Uma linha por (evento, rota). A carga do evento não aparece aqui de propósito:
            diagnóstico não precisa dos dados.
          </CardDescription>
        </div>
        <Select value={status} onValueChange={v => setStatus(v as StatusEntrega | 'todos')}>
          <SelectTrigger className="w-[150px]">
            <SelectValue />
          </SelectTrigger>
          <SelectContent>
            <SelectItem value="todos">todos</SelectItem>
            {STATUS_ENTREGA.map(s => (
              <SelectItem key={s} value={s}>{s}</SelectItem>
            ))}
          </SelectContent>
        </Select>
      </CardHeader>
      <CardContent>
        {isLoading && <Skeleton className="h-32 w-full" />}
        {error && <p className="text-sm text-destructive">{mensagemDoErro(error)}</p>}
        {!isLoading && !error && (fila?.length ?? 0) === 0 && (
          <EmptyState
            icon={Inbox}
            title="Nada na fila com este filtro"
            description={status === 'todos'
              ? 'Nenhum evento foi publicado ainda, ou todos já saíram.'
              : `Nenhuma entrega no estado "${status}".`}
            actions={status === 'todos' ? undefined : [{
              label: 'Ver todos os estados', onClick: () => setStatus('todos'), variant: 'outline',
            }]}
          />
        )}
        {(fila?.length ?? 0) > 0 && (
          <div className="overflow-x-auto">
            <Table>
              <TableHeader>
                <TableRow>
                  <TableHead>Evento</TableHead>
                  <TableHead>Rota</TableHead>
                  <TableHead>Estado</TableHead>
                  <TableHead className="text-right">Tent.</TableHead>
                  <TableHead>Próxima</TableHead>
                  <TableHead>Entregue</TableHead>
                  <TableHead>Último erro</TableHead>
                  <TableHead />
                </TableRow>
              </TableHeader>
              <TableBody>
                {fila?.map(e => (
                  <TableRow key={`${e.evento_id}:${e.destino}`}>
                    <TableCell className="whitespace-nowrap">
                      <code className="text-xs font-medium">{e.tipo}</code>
                      <p className="text-[11px] text-muted-foreground">
                        {e.origem} · {fmtData(e.ocorrido_em)}
                      </p>
                      <p className="font-mono text-[10px] text-muted-foreground">
                        {e.evento_id.slice(0, 8)}
                      </p>
                    </TableCell>
                    <TableCell className="font-mono text-xs">{e.destino}</TableCell>
                    <TableCell>
                      <Badge variant="outline" className={CLASSE_BADGE[e.status]}>{e.status}</Badge>
                    </TableCell>
                    <TableCell className="text-right text-xs">{e.tentativas}</TableCell>
                    <TableCell className="whitespace-nowrap text-xs">{fmtData(e.proxima_tentativa_em)}</TableCell>
                    <TableCell className="whitespace-nowrap text-xs">{fmtData(e.entregue_em)}</TableCell>
                    <TableCell className="max-w-[18rem]">
                      {e.ultimo_erro
                        ? <span className="font-mono text-[11px] text-destructive">{e.ultimo_erro}</span>
                        : <span className="text-xs text-muted-foreground">—</span>}
                    </TableCell>
                    <TableCell>
                      {e.status === 'morto' && (
                        <Button
                          size="sm" variant="outline" disabled={reenfileirar.isPending}
                          title="Devolve à fila e zera as tentativas"
                          onClick={() => reenfileirar.mutate(
                            { evento_id: e.evento_id, destino: e.destino },
                            {
                              onSuccess: () => aviso.success('Entrega devolvida à fila.'),
                              onError: err => aviso.error(mensagemDoErro(err)),
                            },
                          )}
                        >
                          <RotateCcw className="h-4 w-4" />
                          <span className="ml-1 hidden sm:inline">Reenfileirar</span>
                        </Button>
                      )}
                    </TableCell>
                  </TableRow>
                ))}
              </TableBody>
            </Table>
          </div>
        )}
      </CardContent>
    </Card>
  );
}
