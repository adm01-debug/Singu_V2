import { CalendarClock, Flame, PhoneOff } from 'lucide-react';
import { Link } from 'react-router-dom';
import { Alert, AlertDescription } from '@/components/ui/alert';
import { Badge } from '@/components/ui/badge';
import { Card, CardContent, CardDescription, CardHeader, CardTitle } from '@/components/ui/card';
import { Skeleton } from '@/components/ui/skeleton';
import { Table, TableBody, TableCell, TableHead, TableHeader, TableRow } from '@/components/ui/table';
import { parseApiError } from '@/lib/errorMessages';
import {
  useEmpresasInativas,
  useEmpresasMaisEngajadas,
  useEmpresasParadas,
} from '@/hooks/useCarteiraParada';

const DIAS_SEM_INTERACAO = 180;
const DIAS_SEM_ATIVIDADE = 90;
const JANELA_ENGAJAMENTO = 365;
const LIMITE = 20;

const moeda = (v: number | null) =>
  (v ?? 0).toLocaleString('pt-BR', { style: 'currency', currency: 'BRL', maximumFractionDigits: 0 });

const dataCurta = (v: string | null) => (v === null ? 'Nunca' : new Date(v).toLocaleDateString('pt-BR'));

const nome = (v: string | null) => (v === null || v.trim() === '' ? 'Sem nome' : v);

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
  icone,
  isLoading,
  isError,
  error,
  vazio,
  mensagemVazia,
  children,
}: {
  titulo: string;
  descricao: string;
  icone: React.ReactNode;
  isLoading: boolean;
  isError: boolean;
  error: unknown;
  vazio: boolean;
  mensagemVazia: string;
  children: React.ReactNode;
}) {
  return (
    <Card>
      <CardHeader>
        <CardTitle className="flex items-center gap-2 text-base">
          {icone}
          {titulo}
        </CardTitle>
        <CardDescription>{descricao}</CardDescription>
      </CardHeader>
      <CardContent>
        {isLoading ? (
          <div className="space-y-2">
            {[0, 1, 2, 3].map((i) => (
              <Skeleton key={i} className="h-9 w-full" />
            ))}
          </div>
        ) : isError ? (
          <Alert variant="destructive">
            <AlertDescription>{parseApiError(error)}</AlertDescription>
          </Alert>
        ) : vazio ? (
          <p className="py-6 text-center text-sm text-muted-foreground">{mensagemVazia}</p>
        ) : (
          children
        )}
      </CardContent>
    </Card>
  );
}

export function CarteiraParadaPanel() {
  const inativas = useEmpresasInativas(DIAS_SEM_INTERACAO, LIMITE);
  const paradas = useEmpresasParadas(DIAS_SEM_ATIVIDADE, LIMITE);
  const engajadas = useEmpresasMaisEngajadas(10, JANELA_ENGAJAMENTO);

  const listaInativas = inativas.data ?? [];
  const clientesInativos = listaInativas.filter((e) => e.is_customer === true);
  const receitaParada = clientesInativos.reduce((soma, e) => soma + (e.total_revenue ?? 0), 0);
  const semResponsavel = (paradas.data ?? []).filter(
    (e) => e.user_name === null || e.user_name === 'Sem responsável',
  ).length;

  return (
    <div className="space-y-6">
      <div className="grid gap-4 md:grid-cols-3">
        <Kpi
          titulo="Clientes sem contato"
          valor={String(clientesInativos.length)}
          detalhe={`já compraram e estão há mais de ${DIAS_SEM_INTERACAO} dias sem interação`}
        />
        <Kpi
          titulo="Receita sem acompanhamento"
          valor={moeda(receitaParada)}
          detalhe="valor já faturado por esses clientes sem contato"
        />
        <Kpi
          titulo="Empresas sem responsável"
          valor={String(semResponsavel)}
          detalhe={`paradas há mais de ${DIAS_SEM_ATIVIDADE} dias e sem vendedor definido`}
        />
      </div>

      <Bloco
        titulo="Clientes para retomar contato"
        descricao={`Sem interação há mais de ${DIAS_SEM_INTERACAO} dias, do maior faturamento para o menor`}
        icone={<PhoneOff className="h-4 w-4 text-destructive" />}
        isLoading={inativas.isLoading}
        isError={inativas.isError}
        error={inativas.error}
        vazio={listaInativas.length === 0}
        mensagemVazia="Nenhuma empresa nesse prazo de inatividade."
      >
        <Table>
          <TableHeader>
            <TableRow>
              <TableHead>Empresa</TableHead>
              <TableHead>Último contato</TableHead>
              <TableHead className="text-right">Dias parado</TableHead>
              <TableHead className="text-right">Faturado</TableHead>
              <TableHead>Prioridade</TableHead>
            </TableRow>
          </TableHeader>
          <TableBody>
            {listaInativas.map((e) => (
              <TableRow key={e.company_id}>
                <TableCell>
                  <Link to={`/empresas/${e.company_id}`} className="font-medium hover:underline">
                    {nome(e.company_name)}
                  </Link>
                </TableCell>
                <TableCell className="text-muted-foreground">{dataCurta(e.last_interaction_date)}</TableCell>
                <TableCell className="text-right">{e.days_inactive ?? '—'}</TableCell>
                <TableCell className="text-right">{moeda(e.total_revenue)}</TableCell>
                <TableCell>
                  <Badge variant={e.priority === 'ALTA' ? 'destructive' : 'secondary'}>
                    {e.priority ?? 'sem prioridade'}
                  </Badge>
                </TableCell>
              </TableRow>
            ))}
          </TableBody>
        </Table>
      </Bloco>

      <Bloco
        titulo="Empresas paradas e sem dono"
        descricao={`Nenhuma atividade há mais de ${DIAS_SEM_ATIVIDADE} dias, com o responsável atual`}
        icone={<CalendarClock className="h-4 w-4 text-amber-500" />}
        isLoading={paradas.isLoading}
        isError={paradas.isError}
        error={paradas.error}
        vazio={(paradas.data ?? []).length === 0}
        mensagemVazia="Nenhuma empresa parada nesse prazo."
      >
        <Table>
          <TableHeader>
            <TableRow>
              <TableHead>Empresa</TableHead>
              <TableHead>Responsável</TableHead>
              <TableHead>Última atividade</TableHead>
              <TableHead className="text-right">Dias parado</TableHead>
            </TableRow>
          </TableHeader>
          <TableBody>
            {(paradas.data ?? []).map((e) => (
              <TableRow key={e.company_id}>
                <TableCell>
                  <Link to={`/empresas/${e.company_id}`} className="font-medium hover:underline">
                    {nome(e.company_name)}
                  </Link>
                </TableCell>
                <TableCell className="text-muted-foreground">{e.user_name ?? 'Sem responsável'}</TableCell>
                <TableCell className="text-muted-foreground">{dataCurta(e.last_activity)}</TableCell>
                <TableCell className="text-right">{e.days_stale ?? '—'}</TableCell>
              </TableRow>
            ))}
          </TableBody>
        </Table>
      </Bloco>

      <Bloco
        titulo="Quem mais recebe atenção"
        descricao={`Empresas com mais interações nos últimos ${JANELA_ENGAJAMENTO} dias`}
        icone={<Flame className="h-4 w-4 text-primary" />}
        isLoading={engajadas.isLoading}
        isError={engajadas.isError}
        error={engajadas.error}
        vazio={(engajadas.data ?? []).length === 0}
        mensagemVazia="Nenhuma interação registrada no período."
      >
        <Table>
          <TableHeader>
            <TableRow>
              <TableHead className="w-12">#</TableHead>
              <TableHead>Empresa</TableHead>
              <TableHead className="text-right">Interações</TableHead>
              <TableHead>Última</TableHead>
            </TableRow>
          </TableHeader>
          <TableBody>
            {(engajadas.data ?? []).map((e) => (
              <TableRow key={e.company_id}>
                <TableCell className="text-muted-foreground">{e.ranking}</TableCell>
                <TableCell>
                  <Link to={`/empresas/${e.company_id}`} className="font-medium hover:underline">
                    {nome(e.nome_crm)}
                  </Link>
                </TableCell>
                <TableCell className="text-right">{e.total_interacoes}</TableCell>
                <TableCell className="text-muted-foreground">{dataCurta(e.ultima_interacao)}</TableCell>
              </TableRow>
            ))}
          </TableBody>
        </Table>
      </Bloco>
    </div>
  );
}
