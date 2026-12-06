import { AlertTriangle, TrendingUp } from 'lucide-react';
import { Link } from 'react-router-dom';
import { Alert, AlertDescription } from '@/components/ui/alert';
import { Card, CardContent, CardDescription, CardHeader, CardTitle } from '@/components/ui/card';
import { Skeleton } from '@/components/ui/skeleton';
import { Table, TableBody, TableCell, TableHead, TableHeader, TableRow } from '@/components/ui/table';
import { parseApiError } from '@/lib/errorMessages';
import { useCandidatosUpsell, useClientesEsfriando } from '@/hooks/useOportunidadesCarteira';

const DIAS_UPSELL = 90;
const DIAS_SEM_CONTATO = 14;

const moeda = (v: number | null) =>
  (v ?? 0).toLocaleString('pt-BR', { style: 'currency', currency: 'BRL', maximumFractionDigits: 0 });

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

function Bloco({
  titulo,
  descricao,
  carregando,
  erro,
  vazio,
  children,
}: {
  titulo: string;
  descricao: string;
  carregando: boolean;
  erro: Error | null;
  vazio: boolean;
  children: React.ReactNode;
}) {
  return (
    <Card>
      <CardHeader>
        <CardTitle>{titulo}</CardTitle>
        <CardDescription>{descricao}</CardDescription>
      </CardHeader>
      <CardContent>
        {carregando ? (
          <Skeleton className="h-40 w-full" />
        ) : erro ? (
          <Alert variant="destructive">
            <AlertTriangle className="h-4 w-4" />
            <AlertDescription>{parseApiError(erro)}</AlertDescription>
          </Alert>
        ) : vazio ? (
          <p className="text-sm text-muted-foreground">Nenhum cliente nesta fila agora.</p>
        ) : (
          children
        )}
      </CardContent>
    </Card>
  );
}

export function OportunidadesCarteiraPanel() {
  const upsell = useCandidatosUpsell(DIAS_UPSELL);
  const esfriando = useClientesEsfriando(DIAS_SEM_CONTATO);

  const comBase = (upsell.data ?? []).filter((c) => c.last_deal_value !== null);
  const potencial = comBase.reduce(
    (soma, c) => soma + ((c.suggested_value ?? 0) - (c.last_deal_value ?? 0)),
    0,
  );
  const esfriandoComReceita = (esfriando.data ?? []).filter((c) => c.revenue > 0);

  return (
    <div className="space-y-4">
      <div className="grid gap-4 md:grid-cols-3">
        <Kpi
          titulo="Clientes com base para upsell"
          valor={String(comBase.length)}
          detalhe="Clientes com pelo menos um negócio fechado"
        />
        <Kpi
          titulo="Potencial de aumento"
          valor={moeda(potencial)}
          detalhe="Soma da sugestão de +30% sobre o último fechamento"
        />
        <Kpi
          titulo="Clientes esfriando com receita"
          valor={String(esfriandoComReceita.length)}
          detalhe={`Receita fechada e sem contato há mais de ${DIAS_SEM_CONTATO} dias`}
        />
      </div>

      <Bloco
        titulo="Candidatos a upsell"
        descricao="Clientes com negócio fechado, ordenados pelo maior valor"
        carregando={upsell.isLoading}
        erro={upsell.isError ? (upsell.error as Error) : null}
        vazio={comBase.length === 0}
      >
        <Table>
          <TableHeader>
            <TableRow>
              <TableHead>Cliente</TableHead>
              <TableHead className="text-right">Último fechamento</TableHead>
              <TableHead className="text-right">Sugestão</TableHead>
            </TableRow>
          </TableHeader>
          <TableBody>
            {comBase.map((c) => (
              <TableRow key={c.company_id}>
                <TableCell>
                  <Link className="underline-offset-2 hover:underline" to={`/empresas/${c.company_id}`}>
                    {c.name ?? 'Sem nome'}
                  </Link>
                </TableCell>
                <TableCell className="text-right">{moeda(c.last_deal_value)}</TableCell>
                <TableCell className="text-right font-medium">
                  <span className="inline-flex items-center gap-1">
                    <TrendingUp className="h-3 w-3" />
                    {moeda(c.suggested_value)}
                  </span>
                </TableCell>
              </TableRow>
            ))}
          </TableBody>
        </Table>
      </Bloco>

      <Bloco
        titulo="Clientes esfriando"
        descricao={`Clientes sem nenhuma interação há mais de ${DIAS_SEM_CONTATO} dias, do maior faturamento para o menor`}
        carregando={esfriando.isLoading}
        erro={esfriando.isError ? (esfriando.error as Error) : null}
        vazio={(esfriando.data ?? []).length === 0}
      >
        <Table>
          <TableHeader>
            <TableRow>
              <TableHead>Cliente</TableHead>
              <TableHead className="text-right">Dias sem contato</TableHead>
              <TableHead className="text-right">Interações</TableHead>
              <TableHead className="text-right">Receita fechada</TableHead>
            </TableRow>
          </TableHeader>
          <TableBody>
            {(esfriando.data ?? []).map((c) => (
              <TableRow key={c.company_id}>
                <TableCell>
                  <Link className="underline-offset-2 hover:underline" to={`/empresas/${c.company_id}`}>
                    {c.name ?? 'Sem nome'}
                  </Link>
                </TableCell>
                <TableCell className="text-right">
                  {c.days_since_touch === null ? 'Sem contato registrado' : c.days_since_touch}
                </TableCell>
                <TableCell className="text-right">{c.touchpoints_total}</TableCell>
                <TableCell className="text-right">{moeda(c.revenue)}</TableCell>
              </TableRow>
            ))}
          </TableBody>
        </Table>
      </Bloco>
    </div>
  );
}
