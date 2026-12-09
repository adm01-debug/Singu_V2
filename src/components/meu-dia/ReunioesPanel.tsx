import { useState } from 'react';
import { format } from 'date-fns';
import { ptBR } from 'date-fns/locale';
import { CalendarPlus } from 'lucide-react';
import { Badge } from '@/components/ui/badge';
import { Button } from '@/components/ui/button';
import { Card, CardContent, CardHeader, CardTitle } from '@/components/ui/card';
import { Input } from '@/components/ui/input';
import { Label } from '@/components/ui/label';
import { Skeleton } from '@/components/ui/skeleton';
import { Textarea } from '@/components/ui/textarea';
import { Select, SelectContent, SelectItem, SelectTrigger, SelectValue } from '@/components/ui/select';
import { FiltroRelatorio } from '@/components/relatorios/FiltroRelatorio';
import { TIPOS_REUNIAO, useMeuDiaAcoes, useReunioesProximas, validarReuniao, type TipoReuniao } from '@/hooks/useMeuDia';

const vazio = { empresaId: '', titulo: '', inicio: '', duracao: '30', descricao: '' };

export function ReunioesPanel() {
  const { data: reunioes = [], isLoading, isError, refetch } = useReunioesProximas();
  const { criarReuniao } = useMeuDiaAcoes();
  const [form, setForm] = useState(vazio);
  const [tipo, setTipo] = useState<TipoReuniao>('video');
  const [chaveBusca, setChaveBusca] = useState(0);
  const [tocado, setTocado] = useState(false);
  const erro = tocado ? validarReuniao(form, new Date()) : null;
  const set = (k: keyof typeof vazio, v: string) => setForm((f) => ({ ...f, [k]: v }));

  const enviar = () => {
    setTocado(true);
    if (validarReuniao(form, new Date())) return;
    criarReuniao.mutate({ ...form, tipo }, { onSuccess: () => { setForm(vazio); setChaveBusca((c) => c + 1); setTocado(false); } });
  };

  return (
    <div className="space-y-4">
      <Card>
        <CardHeader><CardTitle className="flex items-center gap-2 text-base"><CalendarPlus className="h-4 w-4" /> Agendar reunião</CardTitle></CardHeader>
        <CardContent className="space-y-3">
          <div className="space-y-1"><Label>Empresa</Label>
            <FiltroRelatorio key={chaveBusca} param={{ nome: 'empresa', rotulo: 'Empresa da reunião', tipo: 'empresa' }} valor={form.empresaId} onChange={(v) => set('empresaId', v)} /></div>
          <div className="grid gap-3 sm:grid-cols-2">
            <div className="space-y-1"><Label htmlFor="ru-titulo">Título</Label><Input id="ru-titulo" value={form.titulo} onChange={(e) => set('titulo', e.target.value)} /></div>
            <div className="space-y-1"><Label>Formato</Label>
              <Select value={tipo} onValueChange={(v) => setTipo(v as TipoReuniao)}>
                <SelectTrigger><SelectValue /></SelectTrigger>
                <SelectContent>{TIPOS_REUNIAO.map((t) => <SelectItem key={t.value} value={t.value}>{t.label}</SelectItem>)}</SelectContent>
              </Select></div>
            <div className="space-y-1"><Label htmlFor="ru-inicio">Início</Label><Input id="ru-inicio" type="datetime-local" value={form.inicio} onChange={(e) => set('inicio', e.target.value)} /></div>
            <div className="space-y-1"><Label htmlFor="ru-dur">Duração (minutos)</Label><Input id="ru-dur" inputMode="numeric" value={form.duracao} onChange={(e) => set('duracao', e.target.value)} /></div>
          </div>
          <div className="space-y-1"><Label htmlFor="ru-desc">Pauta (opcional)</Label><Textarea id="ru-desc" rows={2} value={form.descricao} onChange={(e) => set('descricao', e.target.value)} /></div>
          {erro && <p className="text-xs text-destructive">{erro}</p>}
          <div className="flex justify-end"><Button size="sm" onClick={enviar} disabled={criarReuniao.isPending}>Agendar</Button></div>
        </CardContent>
      </Card>

      <Card>
        <CardHeader><CardTitle className="text-base">Próximas reuniões</CardTitle></CardHeader>
        <CardContent className="space-y-2">
          {isLoading && <Skeleton className="h-16 w-full" />}
          {isError && <p className="text-sm text-destructive">Não foi possível carregar as reuniões. <button className="underline" onClick={() => refetch()}>Tentar de novo</button></p>}
          {!isLoading && !isError && reunioes.length === 0 && <p className="text-sm text-muted-foreground">Nenhuma reunião agendada.</p>}
          <ul className="space-y-1">
            {reunioes.map((r) => (
              <li key={r.id} className="flex items-center justify-between rounded-md border px-3 py-2 text-sm">
                <div>
                  <p className="font-medium">{r.title}</p>
                  <p className="text-xs text-muted-foreground">{format(new Date(r.scheduled_at), "dd 'de' MMM 'às' HH:mm", { locale: ptBR })} · {r.duration_minutes ?? 30} min</p>
                </div>
                <Badge variant="secondary">{TIPOS_REUNIAO.find((t) => t.value === r.meeting_type)?.label ?? r.meeting_type}</Badge>
              </li>
            ))}
          </ul>
        </CardContent>
      </Card>
    </div>
  );
}
