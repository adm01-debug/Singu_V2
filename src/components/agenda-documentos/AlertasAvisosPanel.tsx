import { useState } from 'react';
import { format } from 'date-fns';
import { ptBR } from 'date-fns/locale';
import { BellRing, Check } from 'lucide-react';
import { Badge } from '@/components/ui/badge';
import { Button } from '@/components/ui/button';
import { Card, CardContent, CardHeader, CardTitle } from '@/components/ui/card';
import { Input } from '@/components/ui/input';
import { Label } from '@/components/ui/label';
import { Skeleton } from '@/components/ui/skeleton';
import { Textarea } from '@/components/ui/textarea';
import { Select, SelectContent, SelectItem, SelectTrigger, SelectValue } from '@/components/ui/select';
import { useAlertasPendentes } from '@/hooks/useAlertasPendentes';
import { TIPOS_NOTIFICACAO, validarNotificacao } from '@/hooks/agendaDocumentosRegras';
import { useCriarAviso, useResolverAlerta } from '@/hooks/useAgendaDocumentos';

const vazio = { titulo: '', mensagem: '', tipo: 'info', link: '' };
const ROTULO_PRIORIDADE: Record<string, string> = { critical: 'Crítica', urgent: 'Urgente', high: 'Alta', medium: 'Média', low: 'Baixa' };

export function AlertasAvisosPanel() {
  const { data: alertas = [], isLoading, isError, refetch } = useAlertasPendentes();
  const resolver = useResolverAlerta();
  const criar = useCriarAviso();
  const [form, setForm] = useState(vazio);
  const [tocado, setTocado] = useState(false);
  const erro = tocado ? validarNotificacao(form) : null;
  const set = (k: keyof typeof vazio, v: string) => setForm((f) => ({ ...f, [k]: v }));

  const enviar = () => {
    setTocado(true);
    if (validarNotificacao(form)) return;
    criar.mutate(form, { onSuccess: () => { setForm(vazio); setTocado(false); } });
  };

  return (
    <div className="space-y-4">
      <Card>
        <CardHeader><CardTitle className="text-base">Alertas pendentes</CardTitle></CardHeader>
        <CardContent className="space-y-2">
          <p className="text-xs text-muted-foreground">Resolver marca o alerta como tratado e ele sai da lista. Para resolver vários de uma vez, use a tela de alertas.</p>
          {isLoading && <Skeleton className="h-16 w-full" />}
          {isError && <p className="text-sm text-destructive">Não foi possível carregar os alertas. <button className="underline" onClick={() => refetch()}>Tentar de novo</button></p>}
          {!isLoading && !isError && alertas.length === 0 && <p className="text-sm text-muted-foreground">Nenhum alerta pendente.</p>}
          <ul className="space-y-1">
            {alertas.slice(0, 30).map((a) => (
              <li key={a.id} className="flex items-center justify-between gap-2 rounded-md border px-3 py-2 text-sm">
                <div className="min-w-0">
                  <p className="truncate font-medium">{a.title}</p>
                  <p className="truncate text-xs text-muted-foreground">
                    {a.message}{a.created_at ? ` · ${format(new Date(a.created_at), "dd/MM 'às' HH:mm", { locale: ptBR })}` : ''}
                  </p>
                </div>
                <div className="flex shrink-0 items-center gap-2">
                  {a.priority && <Badge variant="outline">{ROTULO_PRIORIDADE[a.priority] ?? a.priority}</Badge>}
                  <Button size="sm" variant="outline" disabled={resolver.isPending} onClick={() => resolver.mutate(a.id)}>
                    <Check className="mr-1 h-4 w-4" /> Resolver
                  </Button>
                </div>
              </li>
            ))}
          </ul>
          {alertas.length > 30 && <p className="text-xs text-muted-foreground">Mostrando os 30 mais urgentes de {alertas.length}.</p>}
        </CardContent>
      </Card>

      <Card>
        <CardHeader><CardTitle className="flex items-center gap-2 text-base"><BellRing className="h-4 w-4" /> Criar aviso para mim</CardTitle></CardHeader>
        <CardContent className="space-y-3">
          <p className="text-xs text-muted-foreground">O aviso aparece só na sua central de notificações (não é enviado a outras pessoas).</p>
          <div className="grid gap-3 sm:grid-cols-3">
            <div className="space-y-1 sm:col-span-2"><Label htmlFor="av-titulo">Título</Label><Input id="av-titulo" value={form.titulo} onChange={(e) => set('titulo', e.target.value)} aria-invalid={!!erro} /></div>
            <div className="space-y-1"><Label>Tipo</Label>
              <Select value={form.tipo} onValueChange={(v) => set('tipo', v)}>
                <SelectTrigger><SelectValue /></SelectTrigger>
                <SelectContent>{TIPOS_NOTIFICACAO.map((t) => <SelectItem key={t.value} value={t.value}>{t.label}</SelectItem>)}</SelectContent>
              </Select></div>
          </div>
          <div className="space-y-1"><Label htmlFor="av-msg">Mensagem (opcional)</Label><Textarea id="av-msg" rows={2} value={form.mensagem} onChange={(e) => set('mensagem', e.target.value)} /></div>
          <div className="space-y-1"><Label htmlFor="av-link">Página ao clicar (opcional, ex.: /meu-dia)</Label><Input id="av-link" value={form.link} onChange={(e) => set('link', e.target.value)} /></div>
          {erro && <p className="text-xs text-destructive">{erro}</p>}
          <div className="flex justify-end"><Button size="sm" onClick={enviar} disabled={criar.isPending}>Criar aviso</Button></div>
        </CardContent>
      </Card>
    </div>
  );
}
