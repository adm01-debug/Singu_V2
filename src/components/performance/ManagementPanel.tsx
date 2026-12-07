import type { ReactNode } from 'react';
import type { UseQueryResult } from '@tanstack/react-query';
import { AlertCircle, CalendarClock, Hourglass, Target, TrendingUp, Wallet } from 'lucide-react';
import { Card, CardContent, CardDescription, CardHeader, CardTitle } from '@/components/ui/card';
import { Badge } from '@/components/ui/badge';
import { Button } from '@/components/ui/button';
import { Progress } from '@/components/ui/progress';
import { Skeleton } from '@/components/ui/skeleton';
import { fmtMes, fmtMoeda, useManagementPanel } from '@/hooks/useManagementPanel';

function Estado({ q, vazio, children }: {
  q: UseQueryResult<unknown>;
  vazio?: { quando: boolean; texto: string };
  children: ReactNode;
}) {
  if (q.isLoading) return <Skeleton className="h-28 rounded-xl" />;
  if (q.isError) {
    return (
      <div role="alert" className="flex flex-wrap items-center gap-3 rounded-lg border border-destructive/40 bg-destructive/10 p-3 text-sm text-destructive">
        <AlertCircle className="h-4 w-4 shrink-0" />
        <span className="flex-1">Não foi possível carregar este bloco.</span>
        <Button size="sm" variant="outline" onClick={() => void q.refetch()}>Tentar de novo</Button>
      </div>
    );
  }
  if (vazio?.quando) return <p className="py-6 text-center text-sm text-muted-foreground">{vazio.texto}</p>;
  return <>{children}</>;
}

function Indicador({ icone: Icone, rotulo, valor, apoio }: {
  icone: React.ElementType; rotulo: string; valor: string; apoio?: string;
}) {
  return (
    <Card>
      <CardContent className="p-3">
        <div className="mb-1 flex items-center gap-1.5 text-muted-foreground">
          <Icone className="h-3.5 w-3.5 text-primary" />
          <span className="truncate text-[11px] font-medium">{rotulo}</span>
        </div>
        <p className="text-xl font-bold">{valor}</p>
        {apoio && <p className="mt-0.5 text-[10px] text-muted-foreground">{apoio}</p>}
      </CardContent>
    </Card>
  );
}

export function ManagementPanel() {
  const { isAdmin, carregandoPapel, kpis, fechamento, previsao, metas, gargalos } = useManagementPanel();

  if (carregandoPapel || !isAdmin) return null;

  const k = kpis.data;
  const f = fechamento.data;
  const p = previsao.data;
  const totalDias = f ? f.diasPassados + f.diasRestantes : 0;
  const pctMes = totalDias > 0 && f ? Math.round((f.diasPassados / totalDias) * 100) : 0;
  const semPrevisao = !!p && p.meses.every((m) => m.valorProjetado === null);

  return (
    <section aria-labelledby="gestao-titulo" className="space-y-4">
      <div>
        <h2 id="gestao-titulo" className="text-lg font-semibold text-foreground">Visão da gestão</h2>
        <p className="text-sm text-muted-foreground">Resultado da equipe, fechamento do mês e gargalos do funil. Visível só para administradores.</p>
      </div>

      <Estado q={kpis}>
        {k && (
          <div className="grid grid-cols-2 gap-3 lg:grid-cols-3 xl:grid-cols-6">
            <Indicador icone={Wallet} rotulo="Receita no mês" valor={fmtMoeda(k.revenueMtd)} apoio={`${k.dealsWonMtd} negócio(s) ganho(s)`} />
            <Indicador icone={TrendingUp} rotulo="Receita no ano" valor={fmtMoeda(k.revenueYtd)} />
            <Indicador icone={Target} rotulo="Pipeline aberto" valor={fmtMoeda(k.pipelineValue)} apoio={`${k.totalDealsOpen} negócio(s) em aberto`} />
            <Indicador icone={Target} rotulo="Taxa de ganho" valor={k.winRate === null ? '—' : `${k.winRate.toLocaleString('pt-BR')}%`} apoio={k.winRate === null ? 'sem negócios fechados' : undefined} />
            <Indicador icone={Hourglass} rotulo="Ciclo médio" valor={k.avgDealCycleDays === null ? '—' : `${k.avgDealCycleDays.toLocaleString('pt-BR')} d`} />
            <Indicador icone={CalendarClock} rotulo="Interações no mês" valor={k.interactionsMtd.toLocaleString('pt-BR')} apoio={`${k.activeUsers} usuários ativos`} />
          </div>
        )}
      </Estado>

      <div className="grid grid-cols-1 gap-4 lg:grid-cols-2">
        <Card>
          <CardHeader className="pb-2">
            <CardTitle className="text-base">Fechamento do mês</CardTitle>
            <CardDescription className="capitalize">{f?.mesAtual || 'Mês atual'}</CardDescription>
          </CardHeader>
          <CardContent className="space-y-3">
            <Estado q={fechamento}>
              {f && (
                <>
                  <div>
                    <div className="mb-1 flex justify-between text-xs text-muted-foreground">
                      <span>{f.diasPassados} dia(s) passados</span>
                      <span>{f.diasRestantes} restantes</span>
                    </div>
                    <Progress value={pctMes} aria-label="Andamento do mês" />
                  </div>
                  <dl className="grid grid-cols-2 gap-3 text-sm">
                    <div><dt className="text-xs text-muted-foreground">Realizado</dt><dd className="font-semibold">{fmtMoeda(f.valorRealizado)}</dd></div>
                    <div><dt className="text-xs text-muted-foreground">Projeção final</dt><dd className="font-semibold">{fmtMoeda(f.projecaoFinal)}</dd></div>
                    <div><dt className="text-xs text-muted-foreground">Ritmo por dia</dt><dd className="font-semibold">{fmtMoeda(f.taxaDiaria)}</dd></div>
                    <div><dt className="text-xs text-muted-foreground">Novos no mês</dt><dd className="font-semibold">{f.clientesNoMes} cliente(s) · {f.empresasNoMes} empresa(s)</dd></div>
                  </dl>
                </>
              )}
            </Estado>
          </CardContent>
        </Card>

        <Card>
          <CardHeader className="pb-2">
            <CardTitle className="text-base">Previsão de receita</CardTitle>
            <CardDescription>{p?.metodologia || 'Próximos 3 meses'}</CardDescription>
          </CardHeader>
          <CardContent>
            <Estado q={previsao} vazio={{ quando: semPrevisao, texto: 'Ainda não há histórico de receita suficiente para projetar os próximos meses.' }}>
              {p && (
                <ul className="divide-y divide-border">
                  {p.meses.map((m) => (
                    <li key={m.mes} className="flex items-center justify-between py-2 text-sm">
                      <span className="capitalize">{fmtMes(m.mes)}</span>
                      <span className="font-semibold">{fmtMoeda(m.valorProjetado)}</span>
                    </li>
                  ))}
                </ul>
              )}
            </Estado>
          </CardContent>
        </Card>
      </div>

      <div className="grid grid-cols-1 gap-4 lg:grid-cols-2">
        <Card>
          <CardHeader className="pb-2">
            <CardTitle className="text-base">Metas da equipe</CardTitle>
            <CardDescription>Quanto cada pessoa já entregou da própria cota</CardDescription>
          </CardHeader>
          <CardContent>
            <Estado q={metas} vazio={{ quando: (metas.data ?? []).length === 0, texto: 'Nenhuma cota cadastrada para a equipe.' }}>
              <ul className="space-y-3">
                {(metas.data ?? []).map((r) => (
                  <li key={r.user_name}>
                    <div className="mb-1 flex items-center justify-between gap-2 text-sm">
                      <span className="truncate font-medium">{r.user_name}</span>
                      <Badge variant="outline" className="shrink-0 text-[11px]">{r.status}</Badge>
                    </div>
                    <Progress value={Math.min(100, Math.max(0, Number(r.pct_achieved)))} aria-label={`Meta de ${r.user_name}`} />
                    <p className="mt-1 text-xs text-muted-foreground">{fmtMoeda(r.achieved)} de {fmtMoeda(r.quota)} ({Number(r.pct_achieved).toLocaleString('pt-BR')}%)</p>
                  </li>
                ))}
              </ul>
            </Estado>
          </CardContent>
        </Card>

        <Card>
          <CardHeader className="pb-2">
            <CardTitle className="text-base">Gargalos do funil</CardTitle>
            <CardDescription>Negócios parados por etapa</CardDescription>
          </CardHeader>
          <CardContent>
            <Estado q={gargalos} vazio={{ quando: (gargalos.data ?? []).length === 0, texto: 'Nenhum negócio parado no funil.' }}>
              <ul className="divide-y divide-border">
                {(gargalos.data ?? []).map((g) => (
                  <li key={g.stage} className="flex items-center justify-between gap-3 py-2 text-sm">
                    <div className="min-w-0">
                      <p className="truncate font-medium capitalize">{g.stage}</p>
                      <p className="text-xs text-muted-foreground">{g.stuck_deals} parado(s) · média de {Number(g.avg_days_stuck).toLocaleString('pt-BR')} dias</p>
                    </div>
                    <span className="shrink-0 font-semibold">{fmtMoeda(g.total_value)}</span>
                  </li>
                ))}
              </ul>
            </Estado>
          </CardContent>
        </Card>
      </div>
    </section>
  );
}
