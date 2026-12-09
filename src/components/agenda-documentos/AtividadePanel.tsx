import { useState } from 'react';
import { History } from 'lucide-react';
import { Button } from '@/components/ui/button';
import { Card, CardContent, CardHeader, CardTitle } from '@/components/ui/card';
import { Label } from '@/components/ui/label';
import { Textarea } from '@/components/ui/textarea';
import { Select, SelectContent, SelectItem, SelectTrigger, SelectValue } from '@/components/ui/select';
import { FiltroRelatorio } from '@/components/relatorios/FiltroRelatorio';
import { TIPOS_ATIVIDADE, validarAtividade } from '@/hooks/agendaDocumentosRegras';
import { useRegistrarAtividade } from '@/hooks/useAgendaDocumentos';

const vazio = { tipo: 'call_made', descricao: '', empresaId: '', contatoId: '' };

export function AtividadePanel() {
  const registrar = useRegistrarAtividade();
  const [form, setForm] = useState(vazio);
  const [chaveBusca, setChaveBusca] = useState(0);
  const [tocado, setTocado] = useState(false);
  const erro = tocado ? validarAtividade(form) : null;
  const set = (k: keyof typeof vazio, v: string) => setForm((f) => ({ ...f, [k]: v }));

  const enviar = () => {
    setTocado(true);
    if (validarAtividade(form)) return;
    registrar.mutate(form, { onSuccess: () => { setForm(vazio); setChaveBusca((c) => c + 1); setTocado(false); } });
  };

  return (
    <Card>
      <CardHeader><CardTitle className="flex items-center gap-2 text-base"><History className="h-4 w-4" /> Registrar atividade manual</CardTitle></CardHeader>
      <CardContent className="space-y-3">
        <p className="text-xs text-muted-foreground">Anota no histórico algo que você fez fora do sistema (ligação, mensagem, e-mail). A empresa, se informada, precisa ser da sua carteira.</p>
        <div className="space-y-1"><Label>Tipo de atividade</Label>
          <Select value={form.tipo} onValueChange={(v) => set('tipo', v)}>
            <SelectTrigger><SelectValue /></SelectTrigger>
            <SelectContent>{TIPOS_ATIVIDADE.map((t) => <SelectItem key={t.value} value={t.value}>{t.label}</SelectItem>)}</SelectContent>
          </Select></div>
        <div className="grid gap-3 sm:grid-cols-2">
          <div className="space-y-1"><Label>Empresa</Label>
            <FiltroRelatorio key={`e${chaveBusca}`} param={{ nome: 'empresa', rotulo: 'Empresa da atividade', tipo: 'empresa' }} valor={form.empresaId} onChange={(v) => set('empresaId', v)} /></div>
          <div className="space-y-1"><Label>Contato</Label>
            <FiltroRelatorio key={`c${chaveBusca}`} param={{ nome: 'contato', rotulo: 'Contato da atividade', tipo: 'contato' }} valor={form.contatoId} onChange={(v) => set('contatoId', v)} /></div>
        </div>
        <div className="space-y-1"><Label htmlFor="at-desc">O que aconteceu</Label><Textarea id="at-desc" rows={3} value={form.descricao} onChange={(e) => set('descricao', e.target.value)} aria-invalid={!!erro} /></div>
        {erro && <p className="text-xs text-destructive">{erro}</p>}
        <div className="flex justify-end"><Button size="sm" onClick={enviar} disabled={registrar.isPending}>Registrar atividade</Button></div>
      </CardContent>
    </Card>
  );
}
