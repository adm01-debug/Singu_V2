import { AlertTriangle, PieChart, TrendingUp } from 'lucide-react';
import { Alert, AlertDescription } from '@/components/ui/alert';
import { Badge } from '@/components/ui/badge';
import { Card, CardContent, CardDescription, CardHeader, CardTitle } from '@/components/ui/card';
import { Skeleton } from '@/components/ui/skeleton';
import { Table, TableBody, TableCell, TableHead, TableHeader, TableRow } from '@/components/ui/table';
import { parseApiError } from '@/lib/errorMessages';
import { useClientesPareto, useConcentracaoCarteira } from '@/hooks/useConcentracaoCarteira';

const moeda = (v: number | null) =>
  (v ?? 0).toLocaleString('pt-BR', { style: 'currency', currency: 'BRL', maximumFractionDigits: 0 });

const pct = (v: number | null) => (v === null ? '—' : `${v.toFixed(1)}%`);

const ROTULO_RISCO: Record<string, string> = {
  alto: 'Risco alto',
  medio: 'Risco médio',
  baixo: 'Risco baixo',
};

function BadgeRisco({ risco }: { risco: string }) {
  const variante = risco === 'alto' ? 'destructive' : risco === 'medio' ? 'secondary' : 'outline';
  return <Badge variant={variante}>{ROTULO_RISCO[risco] ?? risco}</Badge>;
}

function Kpi({ titulo, valor, detalhe }: { titulo: string; valor: string; detalhe: string }) {
  return (
    <Card>
      <CardHeader className="pb-2">
        <CardDescription>{titulo}</CardDescription>
        <CardTitle className="text-2xl">{valor}</CardTitle>
      </CardHeader>
      <CardContent className="pt-0 text-xs text-muted-foreground">{detalhe}</CardContent>
    </Card>
  );
}

export function ConcentracaoCarteiraPanel() {
  const concentracao = useConcentracaoCarteira();
  const pareto = useClientesPareto();

  if (concentracao.isLoading) {
    return (
      <div className="grid gap-4 md:grid-cols-4">
        {[0, 1, 2, 3].map((i) => (
          <Skeleton key={i} className="h-28 w-full" />
        ))}
      </div>
    );
  }

  if (concentracao.isError) {
    return (
      <Alert variant="destructive">
        <AlertTriangle className="h-4 w-4" />
        <AlertDescription>{parseApiError(concentracao.error as Error)}</AlertDescription>
      </Alert>
    );
  }

  const dados = concentracao.data;
  if (!dados || dados.valor_total === 0) {
    return (
      <Card>
        <CardContent className="py-10 text-center text-sm text-muted-foreground">
          Nenhuma compra registrada na carteira visível. Os indicadores aparecem quando houver valor de
          compras nos clientes.
        </CardContent>
      </Card>
    );
  }

  const top5 = dados.top_5_clientes ?? [];

  return (
    <div className="space-y-4">
      <div className="grid gap-4 md:grid-cols-4">
        <Kpi titulo="Valor total da carteira" valor={moeda(dados.valor_total)} detalhe="Soma das compras dos clientes" />
        <Kpi titulo="Top 10 clientes" valor={pct(dados.top_10_percentual)} detalhe="Fatia da receita nos 10 maiores" />
        <Kpi titulo="Top 20 clientes" valor={pct(dados.top_20_percentual)} detalhe="Fatia da receita nos 20 maiores" />
        <Card>
          <CardHeader className="pb-2">
            <CardDescription>Concentração</CardDescription>
            <CardTitle className="text-2xl">
              <BadgeRisco risco={dados.risco_concentracao} />
            </CardTitle>
          </CardHeader>
          <CardContent className="pt-0 text-xs text-muted-foreground">
            Alto quando os 10 maiores passam de 50% da receita
          </CardContent>
        </Card>
      </div>

      <Card>
        <CardHeader>
          <CardTitle className="flex items-center gap-2 text-base">
            <PieChart className="h-4 w-4 text-primary" />
            Maiores clientes por compras
          </CardTitle>
          <CardDescription>Cinco clientes com maior valor acumulado de compras</CardDescription>
        </CardHeader>
        <CardContent>
          {top5.length === 0 ? (
            <p className="text-sm text-muted-foreground">Nenhum cliente com compras registradas.</p>
          ) : (
            <Table>
              <TableHeader>
                <TableRow>
                  <TableHead>Cliente</TableHead>
                  <TableHead className="text-right">Compras</TableHead>
                  <TableHead className="text-right">% da carteira</TableHead>
                </TableRow>
              </TableHeader>
              <TableBody>
                {top5.map((c, i) => (
                  <TableRow key={`${c.nome_crm ?? 'cliente'}-${i}`}>
                    <TableCell className="font-medium">{c.nome_crm ?? 'Sem nome'}</TableCell>
                    <TableCell className="text-right">{moeda(c.valor_total_compras)}</TableCell>
                    <TableCell className="text-right">{pct(c.percentual)}</TableCell>
                  </TableRow>
                ))}
              </TableBody>
            </Table>
          )}
        </CardContent>
      </Card>

      <Card>
        <CardHeader>
          <CardTitle className="flex items-center gap-2 text-base">
            <TrendingUp className="h-4 w-4 text-primary" />
            Curva ABC por negócios ganhos
          </CardTitle>
          <CardDescription>
            Empresas marcadas como cliente, ordenadas pelo valor dos negócios ganhos
          </CardDescription>
        </CardHeader>
        <CardContent>
          {pareto.isLoading ? (
            <Skeleton className="h-24 w-full" />
          ) : pareto.isError ? (
            <Alert variant="destructive">
              <AlertTriangle className="h-4 w-4" />
              <AlertDescription>{parseApiError(pareto.error as Error)}</AlertDescription>
            </Alert>
          ) : (pareto.data ?? []).length === 0 ? (
            <p className="text-sm text-muted-foreground">Nenhum negócio ganho registrado nas empresas cliente.</p>
          ) : (
            <Table>
              <TableHeader>
                <TableRow>
                  <TableHead>Empresa</TableHead>
                  <TableHead className="text-right">Ganhos</TableHead>
                  <TableHead className="text-right">Acumulado</TableHead>
                  <TableHead>Grupo</TableHead>
                </TableRow>
              </TableHeader>
              <TableBody>
                {(pareto.data ?? []).map((c) => (
                  <TableRow key={c.company_id}>
                    <TableCell className="font-medium">{c.name ?? 'Sem nome'}</TableCell>
                    <TableCell className="text-right">{moeda(c.revenue)}</TableCell>
                    <TableCell className="text-right">{pct(c.cumulative_pct)}</TableCell>
                    <TableCell>
                      <Badge variant={c.pareto_group === 'Top 20%' ? 'default' : 'outline'}>{c.pareto_group}</Badge>
                    </TableCell>
                  </TableRow>
                ))}
              </TableBody>
            </Table>
          )}
        </CardContent>
      </Card>
    </div>
  );
}
