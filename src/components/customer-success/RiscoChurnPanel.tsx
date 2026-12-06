import { AlertTriangle, CalendarClock } from 'lucide-react';
import { Link } from 'react-router-dom';
import { Alert, AlertDescription } from '@/components/ui/alert';
import { Card, CardContent, CardDescription, CardHeader, CardTitle } from '@/components/ui/card';
import { Skeleton } from '@/components/ui/skeleton';
import { Table, TableBody, TableCell, TableHead, TableHeader, TableRow } from '@/components/ui/table';
import { parseApiError } from '@/lib/errorMessages';
import { useRiscoChurn } from '@/hooks/useRiscoChurn';

const DIAS_INATIVIDADE = 90;

const moeda = (v: number | null) =>
  (v ?? 0).toLocaleString('pt-BR', { style: 'currency', currency: 'BRL', maximumFractionDigits: 0 });

const data = (v: string | null) =>
  v === null ? 'Nunca' : new Date(v).toLocaleDateString('pt-BR');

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

export function RiscoChurnPanel() {
  const { data: analise, isLoading, isError, error } = useRiscoChurn(DIAS_INATIVIDADE);

  if (isLoading) {
    return (
      <div className="grid gap-4 md:grid-cols-3">
        {[0, 1, 2].map((i) => (
          <Skeleton key={i} className="h-28 w-full" />
        ))}
      </div>
    );
  }

  if (isError) {
    return (
      <Alert variant="destructive">
        <AlertTriangle className="h-4 w-4" />
        <AlertDescription>{parseApiError(error as Error)}</AlertDescription>
      </Alert>
    );
  }

  if (!analise || analise.total_clientes_ativos === 0) {
    return (
      <Alert>
        <CalendarClock className="h-4 w-4" />
        <AlertDescription>
          Nenhum cliente ativo na sua carteira para avaliar risco de churn.
        </AlertDescription>
      </Alert>
    );
  }

  const emRisco = analise.top_10_risco ?? [];

  return (
    <div className="space-y-4">
      <div className="grid gap-4 md:grid-cols-3">
        <Kpi
          titulo="Clientes ativos"
          valor={String(analise.total_clientes_ativos)}
          detalhe="Clientes com cadastro ativo na carteira"
        />
        <Kpi
          titulo={`Sem contato há ${analise.dias_inatividade} dias`}
          valor={String(analise.clientes_inativos)}
          detalhe={`Nenhuma interação desde ${data(analise.data_corte)}`}
        />
        <Kpi
          titulo="Risco potencial de churn"
          valor={`${analise.taxa_churn_potencial.toFixed(1)}%`}
          detalhe="Fatia da carteira sem contato no período"
        />
      </div>

      <Card>
        <CardHeader>
          <CardTitle>Clientes a recontatar primeiro</CardTitle>
          <CardDescription>
            Maior valor histórico de compras entre os clientes sem contato no período
          </CardDescription>
        </CardHeader>
        <CardContent>
          {emRisco.length === 0 ? (
            <p className="text-sm text-muted-foreground">
              Nenhum cliente sem contato nos últimos {analise.dias_inatividade} dias.
            </p>
          ) : (
            <Table>
              <TableHeader>
                <TableRow>
                  <TableHead>Cliente</TableHead>
                  <TableHead>Última interação</TableHead>
                  <TableHead className="text-right">Compras</TableHead>
                </TableRow>
              </TableHeader>
              <TableBody>
                {emRisco.map((c) => (
                  <TableRow key={c.company_id}>
                    <TableCell>
                      <Link className="underline-offset-2 hover:underline" to={`/empresas/${c.company_id}`}>
                        {c.nome_crm ?? 'Sem nome'}
                      </Link>
                    </TableCell>
                    <TableCell>{data(c.ultima_interacao)}</TableCell>
                    <TableCell className="text-right">{moeda(c.valor_total_compras)}</TableCell>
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
