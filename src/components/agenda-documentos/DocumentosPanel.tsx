import { useState } from 'react';
import { ExternalLink, FilePlus2, Trash2 } from 'lucide-react';
import { Badge } from '@/components/ui/badge';
import { Button } from '@/components/ui/button';
import { Card, CardContent, CardHeader, CardTitle } from '@/components/ui/card';
import { Input } from '@/components/ui/input';
import { Label } from '@/components/ui/label';
import { Skeleton } from '@/components/ui/skeleton';
import { Textarea } from '@/components/ui/textarea';
import { Select, SelectContent, SelectItem, SelectTrigger, SelectValue } from '@/components/ui/select';
import {
  AlertDialog, AlertDialogAction, AlertDialogCancel, AlertDialogContent, AlertDialogDescription,
  AlertDialogFooter, AlertDialogHeader, AlertDialogTitle,
} from '@/components/ui/alert-dialog';
import { FiltroRelatorio } from '@/components/relatorios/FiltroRelatorio';
import { safehref } from '@/lib/utils';
import {
  TIPOS_ARQUIVO, TIPOS_ENTIDADE_DOCUMENTO, formatarTamanho, validarDocumento,
} from '@/hooks/agendaDocumentosRegras';
import { useAnexarDocumento, useDocumentosRecentes, useRemoverDocumento } from '@/hooks/useAgendaDocumentos';

const vazio = { tipoEntidade: 'company', entidadeId: '', nome: '', url: '', tipoArquivo: 'document', tamanho: '', descricao: '' };
const rotulo = (lista: readonly { value: string; label: string }[], v: string | null) => lista.find((t) => t.value === v)?.label ?? v ?? '—';

export function DocumentosPanel() {
  const { data: docs = [], isLoading, isError, refetch } = useDocumentosRecentes();
  const anexar = useAnexarDocumento();
  const remover = useRemoverDocumento();
  const [form, setForm] = useState(vazio);
  const [chaveBusca, setChaveBusca] = useState(0);
  const [tocado, setTocado] = useState(false);
  const [alvo, setAlvo] = useState<{ id: string; nome: string } | null>(null);
  const erro = tocado ? validarDocumento(form) : null;
  const set = (k: keyof typeof vazio, v: string) => setForm((f) => ({ ...f, [k]: v }));

  const enviar = () => {
    setTocado(true);
    if (validarDocumento(form)) return;
    anexar.mutate(form, { onSuccess: () => { setForm(vazio); setChaveBusca((c) => c + 1); setTocado(false); } });
  };

  const confirmarRemocao = () => {
    if (alvo) remover.mutate(alvo.id);
    setAlvo(null);
  };

  return (
    <div className="space-y-4">
      <Card>
        <CardHeader><CardTitle className="flex items-center gap-2 text-base"><FilePlus2 className="h-4 w-4" /> Anexar documento por link</CardTitle></CardHeader>
        <CardContent className="space-y-3">
          <p className="text-xs text-muted-foreground">Registra o link de um arquivo que já está guardado (Drive, SharePoint etc.) na ficha da empresa ou do contato. O arquivo em si não é enviado ao sistema.</p>
          <div className="grid gap-3 sm:grid-cols-3">
            <div className="space-y-1"><Label>Pertence a</Label>
              <Select value={form.tipoEntidade} onValueChange={(v) => { set('tipoEntidade', v); set('entidadeId', ''); setChaveBusca((c) => c + 1); }}>
                <SelectTrigger><SelectValue /></SelectTrigger>
                <SelectContent>{TIPOS_ENTIDADE_DOCUMENTO.map((t) => <SelectItem key={t.value} value={t.value}>{t.label}</SelectItem>)}</SelectContent>
              </Select></div>
            <div className="space-y-1 sm:col-span-2"><Label>{form.tipoEntidade === 'contact' ? 'Contato' : 'Empresa'}</Label>
              <FiltroRelatorio key={chaveBusca} param={{ nome: 'entidade', rotulo: 'Entidade do documento', tipo: form.tipoEntidade === 'contact' ? 'contato' : 'empresa' }}
                valor={form.entidadeId} onChange={(v) => set('entidadeId', v)} /></div>
            <div className="space-y-1 sm:col-span-2"><Label htmlFor="dc-nome">Nome do arquivo</Label><Input id="dc-nome" value={form.nome} onChange={(e) => set('nome', e.target.value)} aria-invalid={!!erro} /></div>
            <div className="space-y-1"><Label>Tipo</Label>
              <Select value={form.tipoArquivo} onValueChange={(v) => set('tipoArquivo', v)}>
                <SelectTrigger><SelectValue /></SelectTrigger>
                <SelectContent>{TIPOS_ARQUIVO.map((t) => <SelectItem key={t.value} value={t.value}>{t.label}</SelectItem>)}</SelectContent>
              </Select></div>
            <div className="space-y-1 sm:col-span-2"><Label htmlFor="dc-url">Link (https://…)</Label><Input id="dc-url" inputMode="url" value={form.url} onChange={(e) => set('url', e.target.value)} /></div>
            <div className="space-y-1"><Label htmlFor="dc-tam">Tamanho em bytes (opcional)</Label><Input id="dc-tam" inputMode="numeric" value={form.tamanho} onChange={(e) => set('tamanho', e.target.value)} /></div>
          </div>
          <div className="space-y-1"><Label htmlFor="dc-desc">Descrição (opcional)</Label><Textarea id="dc-desc" rows={2} value={form.descricao} onChange={(e) => set('descricao', e.target.value)} /></div>
          {erro && <p className="text-xs text-destructive">{erro}</p>}
          <div className="flex justify-end"><Button size="sm" onClick={enviar} disabled={anexar.isPending}>Anexar documento</Button></div>
        </CardContent>
      </Card>

      <Card>
        <CardHeader><CardTitle className="text-base">Meus documentos recentes</CardTitle></CardHeader>
        <CardContent className="space-y-2">
          {isLoading && <Skeleton className="h-16 w-full" />}
          {isError && <p className="text-sm text-destructive">Não foi possível carregar os documentos. <button className="underline" onClick={() => refetch()}>Tentar de novo</button></p>}
          {!isLoading && !isError && docs.length === 0 && <p className="text-sm text-muted-foreground">Nenhum documento anexado.</p>}
          <ul className="space-y-1">
            {docs.map((d) => (
              <li key={d.id} className="flex items-center justify-between gap-2 rounded-md border px-3 py-2 text-sm">
                <div className="min-w-0">
                  <p className="truncate font-medium">{d.file_name}</p>
                  <p className="truncate text-xs text-muted-foreground">
                    {rotulo(TIPOS_ENTIDADE_DOCUMENTO, d.entity_type)}{d.entidade ? `: ${d.entidade}` : ''} · {formatarTamanho(d.file_size)}
                  </p>
                </div>
                <div className="flex shrink-0 items-center gap-1">
                  <Badge variant="outline">{rotulo(TIPOS_ARQUIVO, d.file_type)}</Badge>
                  <Button asChild size="icon" variant="ghost" aria-label={`Abrir ${d.file_name}`}>
                    <a href={safehref(d.file_url)} target="_blank" rel="noopener noreferrer"><ExternalLink className="h-4 w-4" /></a>
                  </Button>
                  <Button size="icon" variant="ghost" aria-label={`Remover ${d.file_name}`} disabled={remover.isPending} onClick={() => setAlvo({ id: d.id, nome: d.file_name })}>
                    <Trash2 className="h-4 w-4" />
                  </Button>
                </div>
              </li>
            ))}
          </ul>
        </CardContent>
      </Card>

      <AlertDialog open={!!alvo} onOpenChange={(o) => { if (!o) setAlvo(null); }}>
        <AlertDialogContent>
          <AlertDialogHeader>
            <AlertDialogTitle>Remover documento?</AlertDialogTitle>
            <AlertDialogDescription>O registro de “{alvo?.nome}” será apagado da ficha. O arquivo original no local de origem não é afetado. Não dá para desfazer.</AlertDialogDescription>
          </AlertDialogHeader>
          <AlertDialogFooter>
            <AlertDialogCancel>Cancelar</AlertDialogCancel>
            <AlertDialogAction onClick={confirmarRemocao}>Remover</AlertDialogAction>
          </AlertDialogFooter>
        </AlertDialogContent>
      </AlertDialog>
    </div>
  );
}
