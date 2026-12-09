import { useState } from 'react';
import { Handshake } from 'lucide-react';
import { Badge } from '@/components/ui/badge';
import { Button } from '@/components/ui/button';
import { Card, CardContent } from '@/components/ui/card';
import { Skeleton } from '@/components/ui/skeleton';
import { Select, SelectContent, SelectItem, SelectTrigger, SelectValue } from '@/components/ui/select';
import { MudarStatusDialog } from '@/components/oportunidades/MudarStatusDialog';
import { useMinhasOportunidades, type OportunidadeLinha } from '@/hooks/useOportunidades';
import {
  ROTULO_PRIORIDADE,
  ROTULO_STATUS_OPORTUNIDADE,
  ROTULO_TIPO_OPORTUNIDADE,
  ehStatusOportunidade,
  proximosStatusPermitidos,
  type PrioridadeOportunidade,
  type StatusOportunidade,
  type TipoOportunidade,
} from '@/hooks/oportunidadesRegras';

const moeda = new Intl.NumberFormat('pt-BR', { style: 'currency', currency: 'BRL' });

function rotuloTipo(tipo: string): string {
  return ROTULO_TIPO_OPORTUNIDADE[tipo as TipoOportunidade] ?? tipo;
}

function rotuloPrioridade(p: string | null): string {
  return p ? (ROTULO_PRIORIDADE[p as PrioridadeOportunidade] ?? p) : '—';
}

function formatarPrazo(prazo: string | null): string {
  if (!prazo) return 'Sem prazo';
  const [ano, mes, dia] = prazo.split('-');
  return `${dia}/${mes}/${ano}`;
}

function variantStatus(status: string | null): 'default' | 'secondary' | 'destructive' | 'outline' {
  if (status === 'won') return 'default';
  if (status === 'lost') return 'destructive';
  if (status === 'on_hold') return 'outline';
  return 'secondary';
}

export function ListaOportunidades() {
  const { data, isLoading, isError, refetch } = useMinhasOportunidades();
  const [alvo, setAlvo] = useState<{ opp: OportunidadeLinha; status: StatusOportunidade } | null>(null);

  if (isLoading) {
    return (
      <div className="space-y-3">
        <Skeleton className="h-24 w-full" />
        <Skeleton className="h-24 w-full" />
      </div>
    );
  }

  if (isError) {
    return (
      <Card>
        <CardContent className="flex flex-col items-center gap-3 py-10 text-center">
          <p className="text-sm text-destructive">Não foi possível carregar as oportunidades.</p>
          <Button variant="outline" onClick={() => void refetch()}>
            Tentar novamente
          </Button>
        </CardContent>
      </Card>
    );
  }

  if (!data || data.length === 0) {
    return (
      <Card>
        <CardContent className="flex flex-col items-center gap-2 py-12 text-center">
          <Handshake className="h-10 w-10 text-muted-foreground" />
          <p className="font-medium">Nenhuma oportunidade ainda</p>
          <p className="text-sm text-muted-foreground">Use "Nova oportunidade" para registrar a primeira.</p>
        </CardContent>
      </Card>
    );
  }

  return (
    <>
      <ul className="space-y-3">
        {data.map((opp) => {
          const proximos = proximosStatusPermitidos(opp.status);
          return (
            <li key={opp.id}>
              <Card>
                <CardContent className="flex flex-col gap-3 py-4 md:flex-row md:items-center md:justify-between">
                  <div className="min-w-0 space-y-1">
                    <div className="flex flex-wrap items-center gap-2">
                      <span className="truncate font-medium">{opp.title}</span>
                      <Badge variant={variantStatus(opp.status)}>
                        {ehStatusOportunidade(opp.status) ? ROTULO_STATUS_OPORTUNIDADE[opp.status] : 'Sem status'}
                      </Badge>
                    </div>
                    <p className="text-sm text-muted-foreground">
                      {opp.companies?.nome_crm ?? 'Sem empresa'} · {rotuloTipo(opp.opportunity_type)} · Prioridade{' '}
                      {rotuloPrioridade(opp.priority)}
                    </p>
                    <p className="text-sm text-muted-foreground">
                      {moeda.format(opp.estimated_value ?? 0)} · Prazo: {formatarPrazo(opp.due_date)}
                    </p>
                    {opp.notes && <p className="text-sm italic text-muted-foreground">{opp.notes}</p>}
                  </div>
                  <div className="w-full md:w-52">
                    {proximos.length > 0 ? (
                      <Select
                        value=""
                        onValueChange={(v) => {
                          if (ehStatusOportunidade(v)) setAlvo({ opp, status: v });
                        }}
                      >
                        <SelectTrigger aria-label={`Mudar etapa de ${opp.title}`}>
                          <SelectValue placeholder="Mudar etapa" />
                        </SelectTrigger>
                        <SelectContent>
                          {proximos.map((s) => (
                            <SelectItem key={s} value={s}>
                              {ROTULO_STATUS_OPORTUNIDADE[s]}
                            </SelectItem>
                          ))}
                        </SelectContent>
                      </Select>
                    ) : (
                      <p className="text-sm text-muted-foreground md:text-right">Etapa final</p>
                    )}
                  </div>
                </CardContent>
              </Card>
            </li>
          );
        })}
      </ul>
      <MudarStatusDialog
        key={alvo ? `${alvo.opp.id}-${alvo.status}` : 'vazio'}
        oportunidade={alvo?.opp ?? null}
        novoStatus={alvo?.status ?? null}
        onFechar={() => setAlvo(null)}
      />
    </>
  );
}
