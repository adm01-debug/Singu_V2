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
import { TIPOS_EVENTO, validarEvento } from '@/hooks/agendaDocumentosRegras';
import { useCriarEvento, useEventosProximos } from '@/hooks/useAgendaDocumentos';

const vazio = { titulo: '', inicio: '', fim: '', tipo: 'meeting', descricao: '', local: '' };
const rotuloTipo = (v: string | null) => TIPOS_EVENTO.find((t) => t.value === v)?.label ?? 'Compromisso';

export function AgendaPanel() {
  const { data: eventos = [], isLoading, isError, refetch } = useEventosProximos();
  const criar = useCriarEvento();
  const [form, setForm] = useState(vazio);
  const [empresaId, setEmpresaId] = useState('');
  const [chaveBusca, setChaveBusca] = useState(0);
  const [tocado, setTocado] = useState(false);
  const erro = tocado ? validarEvento(form) : null;
  const set = (k: keyof typeof vazio, v: string) => setForm((f) => ({ ...f, [k]: v }));

  const enviar = () => {
    setTocado(true);
    if (validarEvento(form)) return;
    criar.mutate({ ...form, empresaId }, {
      onSuccess: () => { setForm(vazio); setEmpresaId(''); setChaveBusca((c) => c + 1); setTocado(false); },
    });
  };

  return (
    <div className="space-y-4">
      <Card>
        <CardHeader><CardTitle className="flex items-center gap-2 text-base"><CalendarPlus className="h-4 w-4" /> Novo compromisso na agenda</CardTitle></CardHeader>
        <CardContent className="space-y-3">
          <div className="grid gap-3 sm:grid-cols-3">
            <div className="space-y-1 sm:col-span-2"><Label htmlFor="ag-titulo">Título</Label><Input id="ag-titulo" value={form.titulo} onChange={(e) => set('titulo', e.target.value)} aria-invalid={!!erro} /></div>
            <div className="space-y-1"><Label>Tipo</Label>
              <Select value={form.tipo} onValueChange={(v) => set('tipo', v)}>
                <SelectTrigger><SelectValue /></SelectTrigger>
                <SelectContent>{TIPOS_EVENTO.map((t) => <SelectItem key={t.value} value={t.value}>{t.label}</SelectItem>)}</SelectContent>
              </Select></div>
            <div className="space-y-1"><Label htmlFor="ag-inicio">Início</Label><Input id="ag-inicio" type="datetime-local" value={form.inicio} onChange={(e) => set('inicio', e.target.value)} /></div>
            <div className="space-y-1"><Label htmlFor="ag-fim">Término (opcional, padrão 1 hora)</Label><Input id="ag-fim" type="datetime-local" value={form.fim} onChange={(e) => set('fim', e.target.value)} /></div>
            <div className="space-y-1"><Label htmlFor="ag-local">Local (opcional)</Label><Input id="ag-local" value={form.local} onChange={(e) => set('local', e.target.value)} /></div>
          </div>
          <div className="space-y-1"><Label>Empresa (opcional, apenas da sua carteira)</Label>
            <FiltroRelatorio key={chaveBusca} param={{ nome: 'empresa', rotulo: 'Empresa do compromisso', tipo: 'empresa' }} valor={empresaId} onChange={setEmpresaId} /></div>
          <div className="space-y-1"><Label htmlFor="ag-desc">Descrição (opcional)</Label><Textarea id="ag-desc" rows={2} value={form.descricao} onChange={(e) => set('descricao', e.target.value)} /></div>
          {erro && <p className="text-xs text-destructive">{erro}</p>}
          <div className="flex justify-end"><Button size="sm" onClick={enviar} disabled={criar.isPending}>Criar compromisso</Button></div>
        </CardContent>
      </Card>

      <Card>
        <CardHeader><CardTitle className="text-base">Próximos compromissos</CardTitle></CardHeader>
        <CardContent className="space-y-2">
          {isLoading && <Skeleton className="h-16 w-full" />}
          {isError && <p className="text-sm text-destructive">Não foi possível carregar a agenda. <button className="underline" onClick={() => refetch()}>Tentar de novo</button></p>}
          {!isLoading && !isError && eventos.length === 0 && <p className="text-sm text-muted-foreground">Nenhum compromisso agendado.</p>}
          <ul className="space-y-1">
            {eventos.map((e) => (
              <li key={e.id} className="flex items-center justify-between gap-2 rounded-md border px-3 py-2 text-sm">
                <div>
                  <p className="font-medium">{e.title}</p>
                  <p className="text-xs text-muted-foreground">
                    {format(new Date(e.start_time), "dd 'de' MMM 'às' HH:mm", { locale: ptBR })}
                    {e.end_time ? ` até ${format(new Date(e.end_time), 'HH:mm', { locale: ptBR })}` : ''}
                    {e.empresa ? ` · ${e.empresa}` : ''}{e.location ? ` · ${e.location}` : ''}
                  </p>
                </div>
                <Badge variant="outline">{rotuloTipo(e.event_type)}</Badge>
              </li>
            ))}
          </ul>
        </CardContent>
      </Card>
    </div>
  );
}
