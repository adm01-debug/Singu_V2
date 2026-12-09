import { useState } from 'react';
import { format } from 'date-fns';
import { ptBR } from 'date-fns/locale';
import { ListChecks, Plus, Trash2 } from 'lucide-react';
import { Button } from '@/components/ui/button';
import { Badge } from '@/components/ui/badge';
import { Card, CardContent, CardHeader, CardTitle } from '@/components/ui/card';
import { Input } from '@/components/ui/input';
import { Label } from '@/components/ui/label';
import { Textarea } from '@/components/ui/textarea';
import { Skeleton } from '@/components/ui/skeleton';
import { Select, SelectContent, SelectItem, SelectTrigger, SelectValue } from '@/components/ui/select';
import { useClientesAvulsos } from '@/hooks/useClientesAvulsos';
import {
  TASK_PRIORITIES, TASK_STATUS_LABEL, TASK_TYPES, estaAtrasada, transicoesPermitidas, useSalesTaskActions,
  useSalesTasks, useSalespeople, validarTarefa, type TarefaInput, type TaskStatus,
} from '@/hooks/useSalesTasks';

const NENHUM = '__nenhum__';
const hoje = () => format(new Date(), 'yyyy-MM-dd');
const vazio: TarefaInput = { title: '', description: '', type: 'follow_up', priority: 'medium', due: '', clientId: '', salespersonId: '' };
const rotulo = <T extends string>(lista: ReadonlyArray<{ value: T; label: string }>, v: T) => lista.find((i) => i.value === v)?.label ?? v;

export function SalesTasksPanel() {
  const { data: tarefas = [], isLoading, isError, refetch } = useSalesTasks();
  const { data: vendedores = [] } = useSalespeople();
  const { data: clientes = [] } = useClientesAvulsos();
  const { criar, mudarStatus, excluir } = useSalesTaskActions();
  const [form, setForm] = useState<TarefaInput>(vazio);
  const [tocado, setTocado] = useState(false);
  const [filtro, setFiltro] = useState<'abertas' | 'todas'>('abertas');

  const erro = tocado ? validarTarefa(form, hoje()) : null;
  const set = <K extends keyof TarefaInput>(k: K, v: TarefaInput[K]) => setForm((f) => ({ ...f, [k]: v }));
  const nomeCliente = (id: string | null) => clientes.find((c) => c.id === id)?.name;
  const nomeVendedor = (id: string | null) => vendedores.find((v) => v.id === id)?.name;
  const visiveis = tarefas.filter((t) => filtro === 'todas' || (t.status !== 'completed' && t.status !== 'cancelled'));

  const enviar = () => {
    setTocado(true);
    if (validarTarefa(form, hoje())) return;
    criar.mutate(form, { onSuccess: () => { setForm(vazio); setTocado(false); } });
  };

  const apagar = (id: string) => {
    const motivo = window.prompt('Motivo da exclusão da tarefa:');
    if (motivo) excluir.mutate({ id, motivo });
  };

  return (
    <div className="space-y-4">
      <Card>
        <CardHeader><CardTitle className="flex items-center gap-2 text-base"><Plus className="h-4 w-4" /> Nova tarefa</CardTitle></CardHeader>
        <CardContent className="space-y-3">
          <div className="space-y-1">
            <Label htmlFor="tv-titulo">Título</Label>
            <Input id="tv-titulo" value={form.title} onChange={(e) => set('title', e.target.value)} aria-invalid={!!erro} />
          </div>
          <div className="grid gap-3 sm:grid-cols-3">
            <div className="space-y-1"><Label>Tipo</Label>
              <Select value={form.type} onValueChange={(v) => set('type', v as TarefaInput['type'])}><SelectTrigger><SelectValue /></SelectTrigger>
                <SelectContent>{TASK_TYPES.map((t) => <SelectItem key={t.value} value={t.value}>{t.label}</SelectItem>)}</SelectContent></Select></div>
            <div className="space-y-1"><Label>Prioridade</Label>
              <Select value={form.priority} onValueChange={(v) => set('priority', v as TarefaInput['priority'])}><SelectTrigger><SelectValue /></SelectTrigger>
                <SelectContent>{TASK_PRIORITIES.map((t) => <SelectItem key={t.value} value={t.value}>{t.label}</SelectItem>)}</SelectContent></Select></div>
            <div className="space-y-1"><Label htmlFor="tv-prazo">Prazo</Label>
              <Input id="tv-prazo" type="date" min={hoje()} value={form.due} onChange={(e) => set('due', e.target.value)} /></div>
          </div>
          <div className="grid gap-3 sm:grid-cols-2">
            <div className="space-y-1"><Label>Responsável</Label>
              <Select value={form.salespersonId || NENHUM} onValueChange={(v) => set('salespersonId', v === NENHUM ? '' : v)}><SelectTrigger><SelectValue /></SelectTrigger>
                <SelectContent><SelectItem value={NENHUM}>Sem responsável</SelectItem>{vendedores.map((v) => <SelectItem key={v.id} value={v.id}>{v.name}</SelectItem>)}</SelectContent></Select></div>
            <div className="space-y-1"><Label>Cliente</Label>
              <Select value={form.clientId || NENHUM} onValueChange={(v) => set('clientId', v === NENHUM ? '' : v)}><SelectTrigger><SelectValue /></SelectTrigger>
                <SelectContent><SelectItem value={NENHUM}>Sem cliente</SelectItem>{clientes.map((c) => <SelectItem key={c.id} value={c.id}>{c.name}</SelectItem>)}</SelectContent></Select></div>
          </div>
          <Textarea rows={2} placeholder="Descrição (opcional)" value={form.description} onChange={(e) => set('description', e.target.value)} />
          {erro && <p className="text-xs text-destructive">{erro}</p>}
          <div className="flex justify-end"><Button size="sm" onClick={enviar} disabled={criar.isPending}>Criar tarefa</Button></div>
        </CardContent>
      </Card>

      <Card>
        <CardHeader className="flex flex-row items-center justify-between space-y-0">
          <CardTitle className="flex items-center gap-2 text-base"><ListChecks className="h-4 w-4" /> Tarefas ({visiveis.length})</CardTitle>
          <Select value={filtro} onValueChange={(v) => setFiltro(v as 'abertas' | 'todas')}><SelectTrigger className="w-36"><SelectValue /></SelectTrigger>
            <SelectContent><SelectItem value="abertas">Abertas</SelectItem><SelectItem value="todas">Todas</SelectItem></SelectContent></Select>
        </CardHeader>
        <CardContent className="space-y-2">
          {isLoading && <Skeleton className="h-20 w-full" />}
          {isError && <p className="text-sm text-destructive">Não foi possível carregar as tarefas. <button className="underline" onClick={() => refetch()}>Tentar de novo</button></p>}
          {!isLoading && !isError && visiveis.length === 0 && <p className="text-sm text-muted-foreground">Nenhuma tarefa {filtro === 'abertas' ? 'aberta' : 'cadastrada'}.</p>}
          <ul className="space-y-2">
            {visiveis.map((t) => (
              <li key={t.id} className="rounded-md border p-3">
                <div className="flex flex-wrap items-center justify-between gap-2">
                  <div className="flex flex-wrap items-center gap-2">
                    <span className="text-sm font-medium">{t.title}</span>
                    <Badge variant="secondary">{rotulo(TASK_TYPES, t.type)}</Badge>
                    <Badge variant="outline">{rotulo(TASK_PRIORITIES, t.priority)}</Badge>
                    {estaAtrasada(t, new Date()) && <Badge variant="destructive">Atrasada</Badge>}
                  </div>
                  <div className="flex items-center gap-1">
                    <Select value={t.status} onValueChange={(v) => mudarStatus.mutate({ task: t, status: v as TaskStatus })}>
                      <SelectTrigger className="h-8 w-40"><SelectValue /></SelectTrigger>
                      <SelectContent>{[t.status, ...transicoesPermitidas(t.status)].map((s) => <SelectItem key={s} value={s}>{TASK_STATUS_LABEL[s]}</SelectItem>)}</SelectContent>
                    </Select>
                    <Button size="icon" variant="ghost" aria-label="Excluir tarefa" onClick={() => apagar(t.id)}><Trash2 className="h-4 w-4 text-destructive" /></Button>
                  </div>
                </div>
                {t.description && <p className="mt-1 text-sm text-muted-foreground">{t.description}</p>}
                <p className="mt-1 text-xs text-muted-foreground">
                  {t.due_date ? `Prazo ${format(new Date(t.due_date), "dd 'de' MMM", { locale: ptBR })}` : 'Sem prazo'}
                  {nomeVendedor(t.salesperson_id) ? ` · ${nomeVendedor(t.salesperson_id)}` : ''}
                  {nomeCliente(t.client_id) ? ` · ${nomeCliente(t.client_id)}` : ''}
                </p>
              </li>
            ))}
          </ul>
        </CardContent>
      </Card>
    </div>
  );
}
