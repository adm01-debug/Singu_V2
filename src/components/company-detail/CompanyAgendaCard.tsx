import { useState } from 'react';
import { format } from 'date-fns';
import { ptBR } from 'date-fns/locale';
import { CalendarClock, CheckCircle2 } from 'lucide-react';
import { Badge } from '@/components/ui/badge';
import { Button } from '@/components/ui/button';
import { Card, CardContent, CardHeader, CardTitle } from '@/components/ui/card';
import { Input } from '@/components/ui/input';
import { Skeleton } from '@/components/ui/skeleton';
import {
  statusPermitidos, useAcoesAgenda, useAgendaEmpresa, validarNovaData, validarReagendamentoVisita, type StatusNegocio,
} from '@/hooks/useCompanyAgenda';
import { CompanyDealItemForm } from '@/components/company-detail/CompanyDealItemForm';

const hoje = () => format(new Date(), 'yyyy-MM-dd');
const dia = (iso: string | null) => (iso ? format(new Date(iso), "dd 'de' MMM", { locale: ptBR }) : 'sem data');
const brl = (v: number | null) => (v ?? 0).toLocaleString('pt-BR', { style: 'currency', currency: 'BRL' });
const ROTULO: Record<StatusNegocio, string> = { aberto: 'Reabrir', ganho: 'Marcar ganho', perdido: 'Marcar perdido' };

export function CompanyAgendaCard({ companyId }: { companyId: string }) {
  const { data, isLoading, isError, refetch } = useAgendaEmpresa(companyId);
  const { concluirVisita, reagendarVisita, reagendarFollowup, mudarNegocio } = useAcoesAgenda(companyId);
  const [campo, setCampo] = useState<Record<string, string>>({});
  const [erro, setErro] = useState<Record<string, string>>({});
  const set = (k: string, v: string) => setCampo((c) => ({ ...c, [k]: v }));
  const falhou = (k: string, msg: string | null) => { setErro((e) => ({ ...e, [k]: msg ?? '' })); return !!msg; };

  const reagendarVisitaDe = (id: string) => {
    if (falhou(id, validarReagendamentoVisita(campo[`d-${id}`] ?? '', campo[`m-${id}`] ?? '', hoje()))) return;
    reagendarVisita.mutate({ id, data: campo[`d-${id}`], motivo: campo[`m-${id}`] });
  };
  const reagendarFollowupDe = (id: string) => {
    if (falhou(id, validarNovaData(campo[`d-${id}`] ?? '', hoje()))) return;
    reagendarFollowup.mutate({ id, data: campo[`d-${id}`] });
  };

  return (
    <Card>
      <CardHeader><CardTitle className="flex items-center gap-2 text-base"><CalendarClock className="h-4 w-4" /> Agenda e negócios</CardTitle></CardHeader>
      <CardContent className="space-y-5">
        {isLoading && <Skeleton className="h-24 w-full" />}
        {isError && <p className="text-sm text-destructive">Não foi possível carregar a agenda. <button className="underline" onClick={() => refetch()}>Tentar de novo</button></p>}
        {data && data.visitas.length + data.followups.length + data.negocios.length === 0 && (
          <p className="text-sm text-muted-foreground">Nada pendente: sem visitas, follow-ups ou negócios nesta empresa.</p>
        )}

        {data && data.visitas.length > 0 && (
          <section className="space-y-2">
            <h4 className="text-sm font-semibold">Visitas agendadas</h4>
            {data.visitas.map((v) => (
              <div key={v.id} className="space-y-2 rounded-md border p-3">
                <p className="text-sm">{dia(v.visit_date)} <Badge variant="outline">{v.status === 'rescheduled' ? 'Reagendada' : 'Agendada'}</Badge> {v.visit_type && <span className="text-xs text-muted-foreground">{v.visit_type}</span>}</p>
                <div className="flex flex-wrap gap-2">
                  <Input type="date" min={hoje()} className="w-40" value={campo[`d-${v.id}`] ?? ''} onChange={(e) => set(`d-${v.id}`, e.target.value)} aria-label="Nova data da visita" />
                  <Input className="w-56" placeholder="Motivo do reagendamento" value={campo[`m-${v.id}`] ?? ''} onChange={(e) => set(`m-${v.id}`, e.target.value)} />
                  <Button size="sm" variant="outline" onClick={() => reagendarVisitaDe(v.id)} disabled={reagendarVisita.isPending}>Reagendar</Button>
                </div>
                <div className="flex flex-wrap gap-2">
                  <Input className="w-72" placeholder="Como foi a visita? (opcional)" value={campo[`n-${v.id}`] ?? ''} onChange={(e) => set(`n-${v.id}`, e.target.value)} />
                  <Button size="sm" onClick={() => concluirVisita.mutate({ id: v.id, notas: campo[`n-${v.id}`] ?? '' })} disabled={concluirVisita.isPending}><CheckCircle2 className="mr-1 h-4 w-4" /> Concluir</Button>
                </div>
                {erro[v.id] && <p className="text-xs text-destructive">{erro[v.id]}</p>}
              </div>
            ))}
          </section>
        )}

        {data && data.followups.length > 0 && (
          <section className="space-y-2">
            <h4 className="text-sm font-semibold">Follow-ups pendentes</h4>
            {data.followups.map((f) => (
              <div key={f.id} className="space-y-1 rounded-md border p-3">
                <p className="text-sm">Para {dia(f.data_followup)} — <span className="text-muted-foreground">{f.resumo ?? f.conteudo ?? f.type}</span></p>
                <div className="flex flex-wrap gap-2">
                  <Input type="date" min={hoje()} className="w-40" value={campo[`d-${f.id}`] ?? ''} onChange={(e) => set(`d-${f.id}`, e.target.value)} aria-label="Nova data do follow-up" />
                  <Button size="sm" variant="outline" onClick={() => reagendarFollowupDe(f.id)} disabled={reagendarFollowup.isPending}>Reagendar</Button>
                </div>
                {erro[f.id] && <p className="text-xs text-destructive">{erro[f.id]}</p>}
              </div>
            ))}
          </section>
        )}

        {data && data.negocios.length > 0 && (
          <section className="space-y-2">
            <h4 className="text-sm font-semibold">Negócios</h4>
            {data.negocios.map((n) => (
              <div key={n.id} className="space-y-2 rounded-md border p-3">
                <p className="text-sm font-medium">{n.titulo} <Badge variant="secondary">{n.status ?? 'aberto'}</Badge> <span className="text-xs text-muted-foreground">{brl(n.valor)}</span></p>
                <div className="flex flex-wrap gap-2">
                  <Input className="w-56" placeholder="Motivo (obrigatório se perdido)" value={campo[`p-${n.id}`] ?? ''} onChange={(e) => set(`p-${n.id}`, e.target.value)} />
                  {statusPermitidos(n.status).map((s) => (
                    <Button key={s} size="sm" variant={s === 'ganho' ? 'default' : 'outline'} disabled={mudarNegocio.isPending}
                      onClick={() => mudarNegocio.mutate({ id: n.id, status: s, motivo: campo[`p-${n.id}`] ?? '' })}>{ROTULO[s]}</Button>
                  ))}
                </div>
                {(n.status ?? 'aberto') === 'aberto' && <CompanyDealItemForm dealId={n.id} companyId={companyId} />}
              </div>
            ))}
          </section>
        )}
      </CardContent>
    </Card>
  );
}
