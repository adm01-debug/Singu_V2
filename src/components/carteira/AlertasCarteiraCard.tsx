import { Link } from 'react-router-dom';
import { BellRing, CheckCircle2, PhoneOff, TimerReset } from 'lucide-react';
import { Badge } from '@/components/ui/badge';
import { Card, CardContent, CardDescription, CardHeader, CardTitle } from '@/components/ui/card';
import { Skeleton } from '@/components/ui/skeleton';
import { InlineEmptyState } from '@/components/ui/empty-state';
import { Button } from '@/components/ui/button';
import { useAlertasCarteira } from '@/hooks/useMinhaCarteira';
import { dias, formatarDataBr } from '@/lib/carteiraTextos';
import type { AlertaCarteira } from '@/types/carteira';

function Linha({ a, mostrarVendedor }: { a: AlertaCarteira; mostrarVendedor: boolean }) {
  const suspenso = a.rodizio_trava !== null;
  const texto = a.tipo === 'SAIDA'
    ? (a.dias > 0 ? `Sai da carteira em ${dias(a.dias)}` : 'Sai da carteira na próxima rodada')
    : `Recebido no rodízio há ${dias(a.dias)}, sem primeiro contato`;
  const urgente = a.tipo === 'PRIMEIRO_CONTATO' || a.dias <= 30;
  return (
    <li className="flex flex-wrap items-center justify-between gap-2 border-b border-border/50 py-2 last:border-b-0">
      <div className="min-w-0">
        {a.company_id
          ? <Link to={`/empresas/${a.company_id}`} className="text-sm font-medium hover:underline">{a.empresa ?? 'Empresa'}</Link>
          : <span className="text-sm font-medium">{a.empresa ?? 'Empresa'}</span>}
        <p className="text-xs text-muted-foreground">
          {texto}
          {a.tipo === 'SAIDA' && a.data_referencia ? ` (${formatarDataBr(a.data_referencia)})` : ''}
          {mostrarVendedor && a.vendedor_nome ? ` · ${a.vendedor_nome}` : ''}
        </p>
      </div>
      <div className="flex items-center gap-1">
        {a.tipo === 'SAIDA' && <Badge variant="outline">Marco de {a.marco} dias</Badge>}
        {suspenso
          ? <Badge variant="outline" className="border-border bg-muted text-muted-foreground"
              title="O rodízio automático está suspenso: nada sai nem volta ao gestor até o gestor liberar">Rodízio suspenso</Badge>
          : urgente && <Badge variant="outline" className="border-destructive/30 bg-destructive/10 text-destructive">Atenção</Badge>}
      </div>
    </li>
  );
}

/**
 * Alertas da carteira: clientes que saem em até 90 dias (marcos 90/60/30/15) e clientes recebidos no
 * rodízio sem primeiro contato há 7+ dias. Vendedor vê os seus; gestor/admin veem todos.
 */
export function AlertasCarteiraCard({ visaoGestor }: { visaoGestor: boolean }) {
  const { data = [], isLoading, isError, refetch } = useAlertasCarteira();
  const saida = data.filter((a) => a.tipo === 'SAIDA');
  const contato = data.filter((a) => a.tipo === 'PRIMEIRO_CONTATO');
  const suspenso = data.some((a) => a.rodizio_trava !== null);

  return (
    <Card>
      <CardHeader className="pb-3">
        <CardTitle className="flex items-center gap-2 text-base"><BellRing className="h-4 w-4" /> Alertas da carteira</CardTitle>
        <CardDescription>
          {visaoGestor ? 'Todos os vendedores.' : 'Seus clientes.'} Aviso aos 90, 60, 30 e 15 dias antes de o cliente
          sair da carteira, e cliente do rodízio sem primeiro contato em 7 dias (com 15 dias ele volta ao gestor).
          {suspenso && ' Hoje o rodízio automático está suspenso: as datas são as previstas, nada sai sozinho.'}
        </CardDescription>
      </CardHeader>
      <CardContent className="space-y-4">
        {isLoading && <div className="space-y-2">{[0, 1, 2].map((i) => <Skeleton key={i} className="h-10 w-full" />)}</div>}
        {isError && (
          <div role="alert" className="flex items-center justify-between gap-2 text-sm text-destructive">
            <span>Não foi possível carregar os alertas.</span>
            <Button size="sm" variant="outline" onClick={() => void refetch()}>Tentar novamente</Button>
          </div>
        )}
        {!isLoading && !isError && data.length === 0 && (
          <InlineEmptyState icon={CheckCircle2} title="Nenhum alerta" description="Nenhum cliente sai nos próximos 90 dias e não há primeiro contato atrasado." />
        )}
        {contato.length > 0 && (
          <section>
            <h3 className="mb-1 flex items-center gap-1.5 text-sm font-semibold"><PhoneOff className="h-4 w-4 text-destructive" /> Sem primeiro contato ({contato.length})</h3>
            <ul>{contato.map((a) => <Linha key={`c-${a.customer_id}`} a={a} mostrarVendedor={visaoGestor} />)}</ul>
          </section>
        )}
        {saida.length > 0 && (
          <section>
            <h3 className="mb-1 flex items-center gap-1.5 text-sm font-semibold"><TimerReset className="h-4 w-4 text-warning" /> Saindo da carteira em até 90 dias ({saida.length})</h3>
            <ul>{saida.map((a) => <Linha key={`s-${a.customer_id}`} a={a} mostrarVendedor={visaoGestor} />)}</ul>
          </section>
        )}
      </CardContent>
    </Card>
  );
}
