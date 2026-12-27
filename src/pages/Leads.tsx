import { useState } from 'react';
import { Link, useSearchParams } from 'react-router-dom';
import { ChevronLeft, ChevronRight, Filter, Inbox, RefreshCw, Search, Users } from 'lucide-react';
import { Card, CardContent } from '@/components/ui/card';
import { Button } from '@/components/ui/button';
import { Input } from '@/components/ui/input';
import { Skeleton } from '@/components/ui/skeleton';
import {
  Select, SelectContent, SelectItem, SelectTrigger, SelectValue,
} from '@/components/ui/select';
import { useDebounce } from '@/hooks/useDebounce';
import {
  ROTULO_STATUS, STATUS_LEAD, TAMANHO_PAGINA,
  useAtualizarStatusLead, useLeads,
  type LeadLinha, type StatusLead,
} from '@/hooks/useLeads';
import { useGestorDeLeads } from '@/hooks/useFilaDeLeads';
import { LeadCard } from '@/components/leads/LeadCard';

type FiltroStatus = StatusLead | 'todos';

export default function Leads() {
  const [busca, setBusca] = useState('');
  const [status, setStatus] = useState<FiltroStatus>('todos');
  const [pagina, setPagina] = useState(0);
  const buscaDebounced = useDebounce(busca, 400);
  const { gestor, faltaSegundoFator } = useGestorDeLeads();
  const [params, setParams] = useSearchParams();
  const fila = gestor && params.get('fila') === '1';

  const { leads, total, paginas, carregando, atualizando, erro, recarregar } = useLeads({
    status,
    busca: buscaDebounced,
    pagina,
    fila,
  });
  const atualizarStatus = useAtualizarStatusLead();

  const mudarFiltro = (proximo: FiltroStatus) => {
    setStatus(proximo);
    setPagina(0);
  };

  const mudarBusca = (texto: string) => {
    setBusca(texto);
    setPagina(0);
  };

  const aoMudarStatus = (lead: LeadLinha, novo: StatusLead) => {
    atualizarStatus.mutate({ id: lead.id, status: novo });
  };

  const primeiro = total === 0 ? 0 : pagina * TAMANHO_PAGINA + 1;
  const ultimo = Math.min(total, (pagina + 1) * TAMANHO_PAGINA);

  return (
    <div className="p-4 md:p-6 space-y-5 max-w-5xl mx-auto">
      <div className="flex items-center justify-between gap-4 flex-wrap">
        <div className="flex items-center gap-2">
          <Users className="h-5 w-5 text-primary" aria-hidden="true" />
          <h1 className="text-xl font-bold">Leads</h1>
          <span className="text-sm text-muted-foreground tabular-nums">({total})</span>
        </div>
        <Button variant="outline" size="sm" onClick={recarregar} disabled={atualizando}>
          <RefreshCw className={`h-3.5 w-3.5 mr-1 ${atualizando ? 'animate-spin' : ''}`} aria-hidden="true" />
          Atualizar
        </Button>
      </div>
      <p className="text-sm text-muted-foreground -mt-2">
        Leads captados pelas origens do sistema, antes de virarem contato ou negócio.
      </p>

      {faltaSegundoFator && (
        <p role="status" className="rounded-md border border-warning/40 bg-warning/5 px-3 py-2 text-sm">
          Para ver os leads de todos e distribuir a fila, <Link to="/seguranca" className="font-medium underline">confirme o segundo fator</Link>.
        </p>
      )}

      <div className="flex items-center gap-2 flex-wrap">
        {gestor && (
          <Button
            size="sm" className="h-9" variant={fila ? 'default' : 'outline'} aria-pressed={fila}
            onClick={() => { setParams(fila ? {} : { fila: '1' }, { replace: true }); setPagina(0); }}
          >
            Para distribuir
          </Button>
        )}
        <div className="relative flex-1 min-w-[220px]">
          <Search className="absolute left-2.5 top-1/2 -translate-y-1/2 h-3.5 w-3.5 text-muted-foreground" aria-hidden="true" />
          <Input
            value={busca}
            onChange={(e) => mudarBusca(e.target.value)}
            placeholder="Buscar por nome, empresa, e-mail, telefone ou código"
            aria-label="Buscar leads"
            className="pl-8 h-9 text-sm"
          />
        </div>
        <Select value={status} onValueChange={(v) => mudarFiltro(v as FiltroStatus)}>
          <SelectTrigger className="h-9 w-[190px] text-sm" aria-label="Filtrar por status">
            <Filter className="h-3.5 w-3.5 mr-1 text-muted-foreground" aria-hidden="true" />
            <SelectValue placeholder="Status" />
          </SelectTrigger>
          <SelectContent>
            <SelectItem value="todos">Todos os status</SelectItem>
            {STATUS_LEAD.map((s) => (
              <SelectItem key={s} value={s}>{ROTULO_STATUS[s]}</SelectItem>
            ))}
          </SelectContent>
        </Select>
      </div>

      {carregando ? (
        <div className="space-y-3" aria-busy="true">
          {[1, 2, 3, 4].map((i) => <Skeleton key={i} className="h-28 w-full rounded-lg" />)}
        </div>
      ) : erro ? (
        <Card>
          <CardContent className="py-10 text-center space-y-3">
            <p className="text-sm text-destructive">Não foi possível carregar os leads.</p>
            <Button size="sm" variant="outline" onClick={recarregar}>Tentar de novo</Button>
          </CardContent>
        </Card>
      ) : leads.length === 0 ? (
        <Card>
          <CardContent className="py-14 text-center text-muted-foreground">
            <Inbox className="h-10 w-10 mx-auto mb-3 opacity-30" aria-hidden="true" />
            <p className="text-sm">
              {buscaDebounced || status !== 'todos'
                ? 'Nenhum lead com esse filtro.'
                : fila ? 'Nenhum lead esperando distribuição.' : 'Nenhum lead captado até agora.'}
            </p>
          </CardContent>
        </Card>
      ) : (
        <>
          <div className="space-y-3">
            {leads.map((lead) => (
              <LeadCard
                key={lead.id}
                lead={lead}
                aoMudarStatus={aoMudarStatus}
                gestor={gestor}
                salvando={atualizarStatus.isPending && atualizarStatus.variables?.id === lead.id}
              />
            ))}
          </div>

          <div className="flex items-center justify-between gap-3 flex-wrap pt-1">
            <span className="text-xs text-muted-foreground tabular-nums">
              {primeiro}–{ultimo} de {total}
            </span>
            <div className="flex items-center gap-2">
              <Button
                size="sm"
                variant="outline"
                disabled={pagina === 0 || atualizando}
                onClick={() => setPagina((p) => Math.max(0, p - 1))}
              >
                <ChevronLeft className="h-3.5 w-3.5 mr-1" aria-hidden="true" />
                Anterior
              </Button>
              <span className="text-xs text-muted-foreground tabular-nums">
                Página {pagina + 1} de {paginas}
              </span>
              <Button
                size="sm"
                variant="outline"
                disabled={pagina + 1 >= paginas || atualizando}
                onClick={() => setPagina((p) => p + 1)}
              >
                Próxima
                <ChevronRight className="h-3.5 w-3.5 ml-1" aria-hidden="true" />
              </Button>
            </div>
          </div>
        </>
      )}
    </div>
  );
}
