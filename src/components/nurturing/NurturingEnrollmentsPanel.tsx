import { Pause, Play, XCircle } from 'lucide-react';
import { format } from 'date-fns';
import { ptBR } from 'date-fns/locale';
import { Badge } from '@/components/ui/badge';
import { Button } from '@/components/ui/button';
import { Card, CardContent, CardHeader, CardTitle } from '@/components/ui/card';
import { Skeleton } from '@/components/ui/skeleton';
import { Table, TableBody, TableCell, TableHead, TableHeader, TableRow } from '@/components/ui/table';
import {
  ENROLLMENT_STATUS_LABEL, canTransition, useChangeEnrollmentStatus, useNurturingEnrollments,
} from '@/hooks/useNurturingEnrollments';

export function NurturingEnrollmentsPanel() {
  const { data: rows = [], isLoading, isError, refetch } = useNurturingEnrollments();
  const change = useChangeEnrollmentStatus();

  return (
    <Card>
      <CardHeader><CardTitle className="text-base">Inscrições</CardTitle></CardHeader>
      <CardContent>
        {isLoading && <Skeleton className="h-20 w-full" />}
        {isError && <p className="text-sm text-destructive">Não foi possível carregar as inscrições.{' '}
          <button className="underline" onClick={() => refetch()}>Tentar de novo</button></p>}
        {!isLoading && !isError && rows.length === 0 && (
          <p className="text-sm text-muted-foreground">Nenhum contato inscrito ainda. Use o botão de inscrever em um fluxo acima.</p>
        )}
        {rows.length > 0 && (
          <Table>
            <TableHeader>
              <TableRow>
                <TableHead>Contato</TableHead><TableHead>Fluxo</TableHead><TableHead>Etapa</TableHead>
                <TableHead>Status</TableHead><TableHead>Inscrito em</TableHead><TableHead className="text-right">Ações</TableHead>
              </TableRow>
            </TableHeader>
            <TableBody>
              {rows.map((r) => (
                <TableRow key={r.id}>
                  <TableCell className="font-medium">{r.contact_name}</TableCell>
                  <TableCell>{r.workflow_name}</TableCell>
                  <TableCell>{(r.current_step ?? r.current_step_index ?? 0) + 1}</TableCell>
                  <TableCell><Badge variant={r.status === 'active' ? 'default' : 'secondary'}>{ENROLLMENT_STATUS_LABEL[r.status] ?? r.status}</Badge></TableCell>
                  <TableCell className="text-xs text-muted-foreground">
                    {r.enrolled_at ? format(new Date(r.enrolled_at), 'dd/MM/yyyy', { locale: ptBR }) : '—'}
                  </TableCell>
                  <TableCell className="text-right">
                    {canTransition(r.status, 'paused') && (
                      <Button size="icon" variant="ghost" aria-label="Pausar inscrição" disabled={change.isPending}
                        onClick={() => change.mutate({ enrollment: r, to: 'paused' })}><Pause className="h-4 w-4" /></Button>
                    )}
                    {canTransition(r.status, 'active') && (
                      <Button size="icon" variant="ghost" aria-label="Retomar inscrição" disabled={change.isPending}
                        onClick={() => change.mutate({ enrollment: r, to: 'active' })}><Play className="h-4 w-4" /></Button>
                    )}
                    {canTransition(r.status, 'cancelled') && (
                      <Button size="icon" variant="ghost" aria-label="Cancelar inscrição" disabled={change.isPending}
                        onClick={() => change.mutate({ enrollment: r, to: 'cancelled' })}><XCircle className="h-4 w-4 text-destructive" /></Button>
                    )}
                  </TableCell>
                </TableRow>
              ))}
            </TableBody>
          </Table>
        )}
      </CardContent>
    </Card>
  );
}
