import { Helmet } from 'react-helmet-async';
import { Link } from 'react-router-dom';
import { BadgeDollarSign, RefreshCw } from 'lucide-react';
import { Badge } from '@/components/ui/badge';
import { Button } from '@/components/ui/button';
import { Card, CardContent, CardHeader, CardTitle } from '@/components/ui/card';
import { EmptyState } from '@/components/ui/empty-state';
import { Skeleton } from '@/components/ui/skeleton';
import { Table, TableBody, TableCell, TableHead, TableHeader, TableRow } from '@/components/ui/table';
import { DashboardErrorBoundary } from '@/components/dashboard/DashboardErrorBoundary';
import { ComissoesGestaoTable } from '@/components/comissoes/ComissoesGestaoTable';
import { usePodeGerirComissoes } from '@/hooks/useComissoesGestao';
import {
  STATUS_COMISSAO, formatarReal, useCommissionDashboard, useMyCommissions,
  type CommissionDashboard,
} from '@/hooks/useCommissions';

const CARDS: Array<{ chave: keyof CommissionDashboard; titulo: string }> = [
  { chave: 'pending', titulo: 'Aguardando aprovação' },
  { chave: 'approved', titulo: 'Aprovada, a pagar' },
  { chave: 'paid_this_month', titulo: 'Paga neste mês' },
  { chave: 'paid_total', titulo: 'Paga no total' },
];

function PainelKpis() {
  const { data, isLoading, isError, refetch } = useCommissionDashboard();

  if (isLoading) {
    return (
      <div className="grid gap-4 sm:grid-cols-2 lg:grid-cols-4">
        {CARDS.map(c => <Skeleton key={c.chave} className="h-24 rounded-xl" />)}
      </div>
    );
  }

  if (isError || !data) {
    return (
      <Card>
        <CardContent className="flex flex-col items-start gap-3 py-6">
          <p className="text-sm text-muted-foreground">
            Não foi possível carregar o resumo das suas comissões.
          </p>
          <Button variant="outline" size="sm" onClick={() => refetch()}>
            <RefreshCw className="mr-2 h-4 w-4" /> Tentar novamente
          </Button>
        </CardContent>
      </Card>
    );
  }

  return (
    <div className="grid gap-4 sm:grid-cols-2 lg:grid-cols-4">
      {CARDS.map(({ chave, titulo }) => (
        <Card key={chave}>
          <CardHeader className="pb-2">
            <CardTitle className="text-xs font-medium text-muted-foreground">{titulo}</CardTitle>
          </CardHeader>
          <CardContent>
            <p className="text-2xl font-bold tabular-nums">{formatarReal(data[chave].value)}</p>
            <p className="text-xs text-muted-foreground mt-0.5">
              {data[chave].count} {data[chave].count === 1 ? 'comissão' : 'comissões'}
            </p>
          </CardContent>
        </Card>
      ))}
    </div>
  );
}

function MinhasComissoes() {
  const { data, isLoading, isError, refetch } = useMyCommissions();

  if (isLoading) return <Skeleton className="h-48 rounded-xl" />;

  if (isError) {
    return (
      <Card>
        <CardContent className="flex flex-col items-start gap-3 py-6">
          <p className="text-sm text-muted-foreground">Não foi possível carregar a lista de comissões.</p>
          <Button variant="outline" size="sm" onClick={() => refetch()}>
            <RefreshCw className="mr-2 h-4 w-4" /> Tentar novamente
          </Button>
        </CardContent>
      </Card>
    );
  }

  if (!data || data.length === 0) {
    return (
      <EmptyState
        icon={BadgeDollarSign}
        title="Nenhuma comissão registrada"
        description="A comissão nasce de um negócio ganho, calculada pela regra ativa. Enquanto ninguém gerar a comissão de um negócio, esta lista fica vazia mesmo que haja venda fechada."
      >
        <Button asChild variant="outline" size="sm">
          <Link to="/pipeline">Abrir o pipeline</Link>
        </Button>
      </EmptyState>
    );
  }

  return (
    <Card>
      <CardHeader className="pb-2">
        <CardTitle className="text-sm font-medium">Minhas comissões</CardTitle>
      </CardHeader>
      <CardContent>
        <Table>
          <TableHeader>
            <TableRow>
              <TableHead>Criada em</TableHead>
              <TableHead className="text-right">Valor do negócio</TableHead>
              <TableHead className="text-right">%</TableHead>
              <TableHead className="text-right">Comissão</TableHead>
              <TableHead>Situação</TableHead>
            </TableRow>
          </TableHeader>
          <TableBody>
            {data.map(c => {
              const situacao = STATUS_COMISSAO[c.status ?? 'pending'] ?? STATUS_COMISSAO.pending;
              return (
                <TableRow key={c.id}>
                  <TableCell className="text-xs text-muted-foreground">
                    {c.created_at ? new Date(c.created_at).toLocaleDateString('pt-BR') : '—'}
                  </TableCell>
                  <TableCell className="text-right tabular-nums">{formatarReal(c.deal_value)}</TableCell>
                  <TableCell className="text-right tabular-nums">{c.commission_pct}%</TableCell>
                  <TableCell className="text-right font-medium tabular-nums">{formatarReal(c.commission_value)}</TableCell>
                  <TableCell><Badge className={situacao.classe}>{situacao.rotulo}</Badge></TableCell>
                </TableRow>
              );
            })}
          </TableBody>
        </Table>
      </CardContent>
    </Card>
  );
}

export default function Comissoes() {
  const podeGerir = usePodeGerirComissoes();

  return (
    <>
      <Helmet>
        <title>Comissões | SINGU</title>
        <meta name="description" content="Acompanhe o valor das suas comissões por situação no SINGU CRM." />
      </Helmet>

      <div className="container mx-auto py-6 space-y-6 max-w-7xl">
        <div>
          <h1 className="text-2xl font-bold text-foreground">Comissões</h1>
          <p className="text-sm text-muted-foreground mt-1">
            Quanto você tem a receber, por situação, e o histórico das suas comissões
          </p>
        </div>

        <DashboardErrorBoundary sectionName="Resumo de comissões">
          <PainelKpis />
        </DashboardErrorBoundary>

        <DashboardErrorBoundary sectionName="Minhas comissões">
          <MinhasComissoes />
        </DashboardErrorBoundary>

        {podeGerir && (
          <DashboardErrorBoundary sectionName="Comissões da equipe">
            <ComissoesGestaoTable />
          </DashboardErrorBoundary>
        )}
      </div>
    </>
  );
}
