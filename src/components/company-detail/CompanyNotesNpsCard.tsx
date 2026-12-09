import { useState } from 'react';
import { format } from 'date-fns';
import { ptBR } from 'date-fns/locale';
import { Archive, Gauge, Pin, PinOff, StickyNote } from 'lucide-react';
import { Badge } from '@/components/ui/badge';
import { Button } from '@/components/ui/button';
import { Card, CardContent, CardHeader, CardTitle } from '@/components/ui/card';
import { Checkbox } from '@/components/ui/checkbox';
import { Input } from '@/components/ui/input';
import { Label } from '@/components/ui/label';
import { Skeleton } from '@/components/ui/skeleton';
import { Textarea } from '@/components/ui/textarea';
import { Select, SelectContent, SelectItem, SelectTrigger, SelectValue } from '@/components/ui/select';
import {
  TIPOS_NOTA, calcularNps, categoriaNps, useNotasNpsAcoes, useNotasRapidas, useRespostasNps, validarNota, validarNps,
} from '@/hooks/useCompanyNotesNps';

const COR_CATEGORIA = { promotor: 'default', neutro: 'secondary', detrator: 'destructive' } as const;

function Notas({ companyId }: { companyId: string }) {
  const { data: notas = [], isLoading, isError, refetch } = useNotasRapidas(companyId);
  const { adicionarNota, fixarNota, arquivarNota } = useNotasNpsAcoes(companyId);
  const [conteudo, setConteudo] = useState('');
  const [tipo, setTipo] = useState('general');
  const [fixar, setFixar] = useState(false);
  const [tocado, setTocado] = useState(false);
  const erro = tocado ? validarNota(conteudo) : null;

  const salvar = () => {
    setTocado(true);
    if (validarNota(conteudo)) return;
    adicionarNota.mutate({ conteudo, tipo, fixar }, { onSuccess: () => { setConteudo(''); setFixar(false); setTocado(false); } });
  };

  return (
    <Card>
      <CardHeader><CardTitle className="flex items-center gap-2 text-base"><StickyNote className="h-4 w-4" /> Notas rápidas</CardTitle></CardHeader>
      <CardContent className="space-y-3">
        <Textarea rows={3} value={conteudo} onChange={(e) => setConteudo(e.target.value)} placeholder="Anote algo importante sobre esta empresa" aria-invalid={!!erro} />
        <div className="flex flex-wrap items-center gap-3">
          <Select value={tipo} onValueChange={setTipo}>
            <SelectTrigger className="w-40"><SelectValue /></SelectTrigger>
            <SelectContent>{TIPOS_NOTA.map((t) => <SelectItem key={t.value} value={t.value}>{t.label}</SelectItem>)}</SelectContent>
          </Select>
          <label className="flex items-center gap-2 text-sm"><Checkbox checked={fixar} onCheckedChange={(c) => setFixar(c === true)} /> Fixar no topo</label>
          <Button size="sm" className="ml-auto" onClick={salvar} disabled={adicionarNota.isPending}>Salvar nota</Button>
        </div>
        {erro && <p className="text-xs text-destructive">{erro}</p>}
        {isLoading && <Skeleton className="h-12 w-full" />}
        {isError && <p className="text-sm text-destructive">Não foi possível carregar as notas. <button className="underline" onClick={() => refetch()}>Tentar de novo</button></p>}
        {!isLoading && !isError && notas.length === 0 && <p className="text-sm text-muted-foreground">Nenhuma nota ainda.</p>}
        <ul className="space-y-1">
          {notas.map((n) => (
            <li key={n.id} className="flex items-start justify-between gap-2 rounded-md border px-3 py-2 text-sm">
              <div className="min-w-0">
                <p className="whitespace-pre-wrap break-words">{n.content}</p>
                <p className="text-xs text-muted-foreground">
                  {TIPOS_NOTA.find((t) => t.value === n.note_type)?.label ?? n.note_type}
                  {n.created_at ? ` · ${format(new Date(n.created_at), "dd 'de' MMM", { locale: ptBR })}` : ''}
                </p>
              </div>
              <div className="flex shrink-0 gap-1">
                <Button size="icon" variant="ghost" aria-label={n.is_pinned ? 'Desafixar nota' : 'Fixar nota'} disabled={fixarNota.isPending} onClick={() => fixarNota.mutate(n.id)}>
                  {n.is_pinned ? <PinOff className="h-4 w-4" /> : <Pin className="h-4 w-4" />}
                </Button>
                <Button size="icon" variant="ghost" aria-label="Arquivar nota" disabled={arquivarNota.isPending} onClick={() => arquivarNota.mutate(n.id)}><Archive className="h-4 w-4" /></Button>
              </div>
            </li>
          ))}
        </ul>
      </CardContent>
    </Card>
  );
}

function Nps({ companyId }: { companyId: string }) {
  const { data: respostas = [], isLoading, isError, refetch } = useRespostasNps(companyId);
  const { registrarNps } = useNotasNpsAcoes(companyId);
  const [nota, setNota] = useState('');
  const [feedback, setFeedback] = useState('');
  const [tocado, setTocado] = useState(false);
  const erro = tocado ? validarNps(nota, feedback) : null;
  const geral = calcularNps(respostas.map((r) => r.score ?? 0));

  const enviar = () => {
    setTocado(true);
    if (validarNps(nota, feedback)) return;
    registrarNps.mutate({ nota, feedback }, { onSuccess: () => { setNota(''); setFeedback(''); setTocado(false); } });
  };

  return (
    <Card>
      <CardHeader><CardTitle className="flex items-center gap-2 text-base"><Gauge className="h-4 w-4" /> NPS da empresa{geral !== null && <Badge variant="outline">NPS {geral}</Badge>}</CardTitle></CardHeader>
      <CardContent className="space-y-3">
        <div className="grid gap-3 sm:grid-cols-4">
          <div className="space-y-1"><Label htmlFor="nps-nota">Nota (0 a 10)</Label><Input id="nps-nota" inputMode="numeric" value={nota} onChange={(e) => setNota(e.target.value)} aria-invalid={!!erro} /></div>
          <div className="space-y-1 sm:col-span-3"><Label htmlFor="nps-fb">Comentário (opcional)</Label><Input id="nps-fb" value={feedback} onChange={(e) => setFeedback(e.target.value)} /></div>
        </div>
        {erro && <p className="text-xs text-destructive">{erro}</p>}
        <div className="flex justify-end"><Button size="sm" variant="outline" onClick={enviar} disabled={registrarNps.isPending}>Registrar resposta</Button></div>
        {isLoading && <Skeleton className="h-10 w-full" />}
        {isError && <p className="text-sm text-destructive">Não foi possível carregar o NPS. <button className="underline" onClick={() => refetch()}>Tentar de novo</button></p>}
        {!isLoading && !isError && respostas.length === 0 && <p className="text-sm text-muted-foreground">Nenhuma resposta de NPS registrada.</p>}
        <ul className="space-y-1">
          {respostas.slice(0, 8).map((r) => (
            <li key={r.id} className="flex items-center justify-between rounded-md border px-3 py-2 text-sm">
              <span className="truncate">{r.feedback || 'Sem comentário'}</span>
              <Badge variant={COR_CATEGORIA[categoriaNps(r.score ?? 0)]}>{r.score}</Badge>
            </li>
          ))}
        </ul>
      </CardContent>
    </Card>
  );
}

export function CompanyNotesNpsCard({ companyId }: { companyId: string }) {
  return <><Notas companyId={companyId} /><Nps companyId={companyId} /></>;
}
