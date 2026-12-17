import { useState } from 'react';
import { format } from 'date-fns';
import { ptBR } from 'date-fns/locale';
import { AlarmClock, BellPlus, Check } from 'lucide-react';
import { Badge } from '@/components/ui/badge';
import { Button } from '@/components/ui/button';
import { Card, CardContent, CardHeader, CardTitle } from '@/components/ui/card';
import { Checkbox } from '@/components/ui/checkbox';
import { Input } from '@/components/ui/input';
import { Label } from '@/components/ui/label';
import { Skeleton } from '@/components/ui/skeleton';
import { Textarea } from '@/components/ui/textarea';
import { SeletorEmpresasExport } from '@/components/exportacoes/SeletorEmpresasExport';
import type { OpcaoBusca } from '@/hooks/useRecalculos';
import { Select, SelectContent, SelectItem, SelectTrigger, SelectValue } from '@/components/ui/select';
import { PRIORIDADES_LEMBRETE, horasParaAdiar, lembreteVencido, useLembretesPendentes, useMeuDiaAcoes, validarLembrete } from '@/hooks/useMeuDia';
import { useSnoozeReminder } from '@/hooks/useTasks';

const vazio = { titulo: '', quando: '', descricao: '', prioridade: 'medium' };
const ADIAMENTOS = [{ horas: 1, rotulo: '+1 h' }, { horas: 24, rotulo: '+1 dia' }] as const;

export function LembretesPanel() {
  const { data: lembretes = [], isLoading, isError, refetch } = useLembretesPendentes();
  const { concluirLembrete, criarLembrete } = useMeuDiaAcoes();
  const adiar = useSnoozeReminder();
  const [form, setForm] = useState(vazio);
  const [tocado, setTocado] = useState(false);
  const [registrar, setRegistrar] = useState(true);
  const [empresa, setEmpresa] = useState<OpcaoBusca[]>([]);
  const erro = tocado ? validarLembrete(form, new Date()) : null;
  const set = (k: keyof typeof vazio, v: string) => setForm((f) => ({ ...f, [k]: v }));

  const enviar = () => {
    setTocado(true);
    if (validarLembrete(form, new Date())) return;
    criarLembrete.mutate({ ...form, empresaId: empresa[0]?.id }, { onSuccess: () => { setForm(vazio); setEmpresa([]); setTocado(false); } });
  };

  return (
    <div className="space-y-4">
      <Card>
        <CardHeader><CardTitle className="flex items-center gap-2 text-base"><BellPlus className="h-4 w-4" /> Novo lembrete inteligente</CardTitle></CardHeader>
        <CardContent className="space-y-3">
          <div className="grid gap-3 sm:grid-cols-3">
            <div className="space-y-1 sm:col-span-2"><Label htmlFor="lb-titulo">Título</Label><Input id="lb-titulo" value={form.titulo} onChange={(e) => set('titulo', e.target.value)} aria-invalid={!!erro} /></div>
            <div className="space-y-1"><Label>Prioridade</Label>
              <Select value={form.prioridade} onValueChange={(v) => set('prioridade', v)}>
                <SelectTrigger><SelectValue /></SelectTrigger>
                <SelectContent>{PRIORIDADES_LEMBRETE.map((p) => <SelectItem key={p.value} value={p.value}>{p.label}</SelectItem>)}</SelectContent>
              </Select></div>
          </div>
          <div className="space-y-1"><Label htmlFor="lb-quando">Quando</Label><Input id="lb-quando" type="datetime-local" value={form.quando} onChange={(e) => set('quando', e.target.value)} /></div>
          <div className="space-y-1"><Label htmlFor="lb-desc">Descrição (opcional)</Label><Textarea id="lb-desc" rows={2} value={form.descricao} onChange={(e) => set('descricao', e.target.value)} /></div>
          <SeletorEmpresasExport id="lb-empresa" rotulo="Vincular a uma empresa (opcional)" maximo={1} escolhidas={empresa} onChange={setEmpresa} />
          {empresa.length > 0 && <p className="text-xs text-muted-foreground">Lembrete vinculado usa prioridade média e não leva a descrição.</p>}
          {erro && <p className="text-xs text-destructive">{erro}</p>}
          <div className="flex justify-end"><Button size="sm" onClick={enviar} disabled={criarLembrete.isPending}>Criar lembrete</Button></div>
        </CardContent>
      </Card>

      <Card>
        <CardHeader><CardTitle className="text-base">Lembretes pendentes</CardTitle></CardHeader>
        <CardContent className="space-y-2">
          <label className="flex items-center gap-2 text-sm">
            <Checkbox checked={registrar} onCheckedChange={(c) => setRegistrar(c === true)} />
            Registrar uma interação no histórico ao concluir
          </label>
          {isLoading && <Skeleton className="h-16 w-full" />}
          {isError && <p className="text-sm text-destructive">Não foi possível carregar os lembretes. <button className="underline" onClick={() => refetch()}>Tentar de novo</button></p>}
          {!isLoading && !isError && lembretes.length === 0 && <p className="text-sm text-muted-foreground">Nenhum lembrete pendente.</p>}
          <ul className="space-y-1">
            {lembretes.map((l) => (
              <li key={l.id} className="flex items-center justify-between gap-2 rounded-md border px-3 py-2 text-sm">
                <div>
                  <p className="font-medium">{l.title}</p>
                  <p className="text-xs text-muted-foreground">{format(new Date(l.reminder_date), "dd 'de' MMM 'às' HH:mm", { locale: ptBR })}</p>
                </div>
                <div className="flex items-center gap-2">
                  {lembreteVencido(l.reminder_date, new Date()) && <Badge variant="destructive">Vencido</Badge>}
                  {ADIAMENTOS.map((a) => (
                    <Button key={a.horas} size="sm" variant="ghost" disabled={adiar.isPending} aria-label={`Adiar ${a.rotulo}: ${l.title}`}
                      onClick={() => adiar.mutate({ reminderId: l.id, hours: horasParaAdiar(l.reminder_date, new Date(), a.horas) })}>
                      <AlarmClock className="mr-1 h-4 w-4" /> {a.rotulo}
                    </Button>
                  ))}
                  <Button size="sm" variant="outline" disabled={concluirLembrete.isPending}
                    onClick={() => concluirLembrete.mutate({ id: l.id, registrarInteracao: registrar && !!l.company_id, notas: l.title })}>
                    <Check className="mr-1 h-4 w-4" /> Concluir
                  </Button>
                </div>
              </li>
            ))}
          </ul>
        </CardContent>
      </Card>
    </div>
  );
}
