import { Link } from 'react-router-dom';
import { AlertTriangle, Droplets, RotateCcw } from 'lucide-react';
import { Alert, AlertDescription } from '@/components/ui/alert';
import { Card, CardContent, CardDescription, CardHeader, CardTitle } from '@/components/ui/card';
import { Skeleton } from '@/components/ui/skeleton';
import { Table, TableBody, TableCell, TableHead, TableHeader, TableRow } from '@/components/ui/table';
import { parseApiError } from '@/lib/errorMessages';
import { useCandidatosReativacao, useVazamentosFunil } from '@/hooks/useVazamentosFunil';

const numero = (v: number) => v.toLocaleString('pt-BR');

const moeda = (v: number) =>
  v.toLocaleString('pt-BR', { style: 'currency', currency: 'BRL', maximumFractionDigits: 0 });

function Vazamento({ titulo, valor, detalhe }: { titulo: string; valor: string; detalhe: string }) {
  return (
    <Card>
      <CardHeader className="pb-2">
        <CardDescription>{titulo}</CardDescription>
        <CardTitle className="text-2xl tabular-nums">{valor}</CardTitle>
      </CardHeader>
      <CardContent className="pt-0 text-xs text-muted-foreground">{detalhe}</CardContent>
    </Card>
  );
}

const DIAS_VAZAMENTO = 90;
const DIAS_INATIVIDADE = 60;
const LIMITE_CANDIDATOS = 20;

export function VazamentosFunilPanel() {
  const vazamentos = useVazamentosFunil(DIAS_VAZAMENTO);
  const candidatos = useCandidatosReativacao(DIAS_INATIVIDADE, LIMITE_CANDIDATOS);

  return (
    <div className="space-y-4">
      <Card>
        <CardHeader>
          <CardTitle className="flex items-center gap-2 text-base">
            <Droplets className="h-4 w-4 text-primary" />
            Onde o funil vaza
          </CardTitle>
          <CardDescription>Perdas acumuladas nos últimos {DIAS_VAZAMENTO} dias</CardDescription>
        </CardHeader>
        <CardContent>
          {vazamentos.isLoading ? (
            <div className="grid gap-3 sm:grid-cols-2 xl:grid-cols-4">
              {[0, 1, 2, 3].map((i) => (
                <Skeleton key={i} className="h-28 w-full" />
              ))}
            </div>
          ) : vazamentos.isError ? (
            <Alert variant="destructive">
              <AlertTriangle className="h-4 w-4" />
              <AlertDescription>{parseApiError(vazamentos.error as Error)}</AlertDescription>
            </Alert>
          ) : !vazamentos.data ? (
            <p className="text-sm text-muted-foreground">Sem dados de vazamento no período.</p>
          ) : (
            <div className="grid gap-3 sm:grid-cols-2 xl:grid-cols-4">
              <Vazamento
                titulo="Ativados sem compra"
                valor={numero(vazamentos.data.ativados_sem_compra)}
                detalhe="Entraram no funil e não compraram"
              />
              <Vazamento
                titulo="Empresas sem contato"
                valor={numero(vazamentos.data.empresas_sem_contato)}
                detalhe="Na base e nunca foram abordadas"
              />
              <Vazamento
                titulo="Contatos sem ativação"
                valor={numero(vazamentos.data.contatos_sem_ativacao)}
                detalhe="Abordados e não avançaram"
              />
              <Vazamento
                titulo="Inativas há 30 dias"
                valor={numero(vazamentos.data.empresas_inativas_30d)}
                detalhe="Sem nenhuma interação registrada"
              />
            </div>
          )}
        </CardContent>
      </Card>

      <Card>
        <CardHeader>
          <CardTitle className="flex items-center gap-2 text-base">
            <RotateCcw className="h-4 w-4 text-primary" />
            Melhores candidatas a reativação
          </CardTitle>
          <CardDescription>
            Paradas há mais de {DIAS_INATIVIDADE} dias, ordenadas pela receita que já geraram
          </CardDescription>
        </CardHeader>
        <CardContent>
          {candidatos.isLoading ? (
            <Skeleton className="h-32 w-full" />
          ) : candidatos.isError ? (
            <Alert variant="destructive">
              <AlertTriangle className="h-4 w-4" />
              <AlertDescription>{parseApiError(candidatos.error as Error)}</AlertDescription>
            </Alert>
          ) : (candidatos.data ?? []).length === 0 ? (
            <p className="text-sm text-muted-foreground">
              Nenhuma empresa parada há mais de {DIAS_INATIVIDADE} dias.
            </p>
          ) : (
            <Table>
              <TableHeader>
                <TableRow>
                  <TableHead>Empresa</TableHead>
                  <TableHead className="text-right">Dias parada</TableHead>
                  <TableHead className="text-right">Receita gerada</TableHead>
                </TableRow>
              </TableHeader>
              <TableBody>
                {(candidatos.data ?? []).map((c) => (
                  <TableRow key={c.company_id}>
                    <TableCell className="font-medium">
                      <Link to={`/empresas/${c.company_id}`} className="hover:underline">
                        {c.name ?? 'Sem nome'}
                      </Link>
                    </TableCell>
                    <TableCell className="text-right tabular-nums">{numero(c.days_inactive)}</TableCell>
                    <TableCell className="text-right tabular-nums">{moeda(c.revenue)}</TableCell>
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
