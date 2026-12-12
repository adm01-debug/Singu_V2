import { useState } from 'react';
import { Inbox } from 'lucide-react';
import { Badge } from '@/components/ui/badge';
import { Card, CardContent, CardDescription, CardHeader, CardTitle } from '@/components/ui/card';
import { EmptyState } from '@/components/ui/empty-state';
import { Label } from '@/components/ui/label';
import { Skeleton } from '@/components/ui/skeleton';
import { Switch } from '@/components/ui/switch';
import { Table, TableBody, TableCell, TableHead, TableHeader, TableRow } from '@/components/ui/table';
import { useEntradaBarramento } from '@/hooks/useBarramento';
import { fmtData, mensagemDoErro } from './barramentoUi';

export function EntradaBarramento() {
  const [soPendentes, setSoPendentes] = useState(false);
  const { data: eventos, isLoading, error } = useEntradaBarramento(soPendentes, 200);

  return (
    <Card>
      <CardHeader className="flex flex-row items-start justify-between gap-4">
        <div>
          <CardTitle>Caixa de entrada</CardTitle>
          <CardDescription>
            O que os outros sistemas mandaram para cá. A entrada é idempotente pelo
            <code className="mx-1 font-mono text-xs">evento_id</code>: reenvio não duplica.
          </CardDescription>
        </div>
        <div className="flex shrink-0 items-center gap-2">
          <Switch
            id="br-pendentes" checked={soPendentes}
            onCheckedChange={setSoPendentes}
          />
          <Label htmlFor="br-pendentes" className="text-xs">só não processados</Label>
        </div>
      </CardHeader>
      <CardContent>
        {isLoading && <Skeleton className="h-24 w-full" />}
        {error && <p className="text-sm text-destructive">{mensagemDoErro(error)}</p>}
        {!isLoading && !error && (eventos?.length ?? 0) === 0 && (
          <EmptyState
            icon={Inbox}
            title={soPendentes ? 'Nada aguardando processamento' : 'Nenhum evento recebido'}
            description={soPendentes
              ? 'Todo evento que chegou já foi processado.'
              : 'Nenhum outro sistema publicou eventos para o Singu até agora.'}
            actions={soPendentes ? [{
              label: 'Ver todos os recebidos', onClick: () => setSoPendentes(false), variant: 'outline',
            }] : undefined}
          />
        )}
        {(eventos?.length ?? 0) > 0 && (
          <div className="overflow-x-auto">
            <Table>
              <TableHeader>
                <TableRow>
                  <TableHead>Tipo</TableHead>
                  <TableHead>Origem</TableHead>
                  <TableHead>Ocorrido</TableHead>
                  <TableHead>Recebido</TableHead>
                  <TableHead>Processado</TableHead>
                </TableRow>
              </TableHeader>
              <TableBody>
                {eventos?.map(e => (
                  <TableRow key={e.evento_id}>
                    <TableCell>
                      <code className="text-xs font-medium">{e.tipo}</code>
                      <p className="font-mono text-[10px] text-muted-foreground">
                        {e.evento_id.slice(0, 8)}
                      </p>
                    </TableCell>
                    <TableCell className="font-mono text-xs">{e.origem}</TableCell>
                    <TableCell className="whitespace-nowrap text-xs">{fmtData(e.ocorrido_em)}</TableCell>
                    <TableCell className="whitespace-nowrap text-xs">{fmtData(e.recebido_em)}</TableCell>
                    <TableCell className="whitespace-nowrap text-xs">
                      {e.processado_em
                        ? fmtData(e.processado_em)
                        : <Badge variant="outline" className="bg-amber-500/10 text-amber-600 border-amber-500/30">
                            pendente
                          </Badge>}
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
