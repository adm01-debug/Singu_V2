import { RefreshCw } from 'lucide-react';
import { Badge } from '@/components/ui/badge';
import { Button } from '@/components/ui/button';
import { Card, CardContent, CardHeader, CardTitle } from '@/components/ui/card';
import { Skeleton } from '@/components/ui/skeleton';
import { Table, TableBody, TableCell, TableHead, TableHeader, TableRow } from '@/components/ui/table';
import { STATUS_COMISSAO, formatarReal } from '@/hooks/useCommissions';
import {
  useAprovarComissao, useComissoesGestao, usePagarComissao, type ComissaoGestao,
} from '@/hooks/useComissoesGestao';

/**
 * REV-002, parte 3: a tabela da equipe, com liberar e pagar.
 *
 * O botão só aparece na situação que a RPC aceita: approve_commission faz
 * UPDATE ... AND status = 'pending' e pay_commission AND status = 'approved'.
 * Oferecer o botão errado devolveria 409 e viraria erro na cara do gestor.
 */
function AcoesDaLinha({ comissao }: { comissao: ComissaoGestao }) {
  const aprovar = useAprovarComissao();
  const pagar = usePagarComissao();
  const ocupado = aprovar.isPending || pagar.isPending;

  if (comissao.status === 'pending') {
    return (
      <Button size="sm" variant="outline" disabled={ocupado} onClick={() => aprovar.mutate(comissao.id)}>
        {aprovar.isPending ? 'Aprovando...' : 'Aprovar'}
      </Button>
    );
  }
  if (comissao.status === 'approved') {
    return (
      <Button size="sm" disabled={ocupado} onClick={() => pagar.mutate(comissao.id)}>
        {pagar.isPending ? 'Registrando...' : 'Marcar como paga'}
      </Button>
    );
  }
  return <span className="text-xs text-muted-foreground">—</span>;
}

export function ComissoesGestaoTable() {
  const { data, isLoading, isError, error, refetch } = useComissoesGestao(true);

  if (isLoading) return <Skeleton className="h-48 rounded-xl" />;

  if (isError) {
    return (
      <Card>
        <CardHeader className="pb-2">
          <CardTitle className="text-sm font-medium">Comissões da equipe</CardTitle>
        </CardHeader>
        <CardContent className="flex flex-col items-start gap-3">
          <p className="text-sm text-muted-foreground">
            Não foi possível carregar as comissões da equipe.
            {error instanceof Error && error.message ? ` (${error.message})` : ''}
          </p>
          <Button variant="outline" size="sm" onClick={() => refetch()}>
            <RefreshCw className="mr-2 h-4 w-4" /> Tentar novamente
          </Button>
        </CardContent>
      </Card>
    );
  }

  return (
    <Card>
      <CardHeader className="pb-2">
        <CardTitle className="text-sm font-medium">Comissões da equipe</CardTitle>
      </CardHeader>
      <CardContent>
        {!data || data.length === 0 ? (
          <p className="py-6 text-sm text-muted-foreground">
            Nenhuma comissão registrada na equipe. A comissão nasce de um negócio ganho.
          </p>
        ) : (
          <Table>
            <TableHeader>
              <TableRow>
                <TableHead>Vendedor</TableHead>
                <TableHead>Negócio</TableHead>
                <TableHead className="text-right">Valor do negócio</TableHead>
                <TableHead className="text-right">Comissão</TableHead>
                <TableHead>Situação</TableHead>
                <TableHead className="text-right">Ação</TableHead>
              </TableRow>
            </TableHeader>
            <TableBody>
              {data.map((c) => {
                const situacao = STATUS_COMISSAO[c.status ?? 'pending'] ?? STATUS_COMISSAO.pending;
                return (
                  <TableRow key={c.id}>
                    <TableCell className="text-sm">{c.vendedor}</TableCell>
                    <TableCell className="text-xs text-muted-foreground">{c.negocio ?? '—'}</TableCell>
                    <TableCell className="text-right tabular-nums">{formatarReal(c.deal_value)}</TableCell>
                    <TableCell className="text-right font-medium tabular-nums">{formatarReal(c.commission_value)}</TableCell>
                    <TableCell><Badge className={situacao.classe}>{situacao.rotulo}</Badge></TableCell>
                    <TableCell className="text-right"><AcoesDaLinha comissao={c} /></TableCell>
                  </TableRow>
                );
              })}
            </TableBody>
          </Table>
        )}
      </CardContent>
    </Card>
  );
}
