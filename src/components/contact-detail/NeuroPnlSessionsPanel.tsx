import { useState } from 'react';
import { Brain, Plus } from 'lucide-react';
import { format } from 'date-fns';
import { ptBR } from 'date-fns/locale';
import { Button } from '@/components/ui/button';
import { Badge } from '@/components/ui/badge';
import { Card, CardContent, CardHeader, CardTitle } from '@/components/ui/card';
import { Input } from '@/components/ui/input';
import { Label } from '@/components/ui/label';
import { Textarea } from '@/components/ui/textarea';
import { Skeleton } from '@/components/ui/skeleton';
import { Select, SelectContent, SelectItem, SelectTrigger, SelectValue } from '@/components/ui/select';
import {
  PNL_TECHNIQUES, anchorsOf, useCreateNeuroPnlSession, useNeuroPnlSessions, validatePnlSession,
} from '@/hooks/useNeuroPnlSessions';

interface Props { contactId: string; companyId?: string | null }

export function NeuroPnlSessionsPanel({ contactId, companyId }: Props) {
  const { data: sessions = [], isLoading, isError, refetch } = useNeuroPnlSessions(contactId);
  const create = useCreateNeuroPnlSession(contactId, companyId);
  const [open, setOpen] = useState(false);
  const [technique, setTechnique] = useState('');
  const [before, setBefore] = useState('');
  const [after, setAfter] = useState('');
  const [results, setResults] = useState('');
  const [nextSteps, setNextSteps] = useState('');
  const [anchors, setAnchors] = useState('');
  const [touched, setTouched] = useState(false);

  const input = {
    technique_used: technique, results_summary: results, emotional_state_before: before,
    emotional_state_after: after, next_steps: nextSteps, anchors: anchors.split(','),
  };
  const error = touched ? validatePnlSession(input) : null;

  const submit = () => {
    setTouched(true);
    if (validatePnlSession(input)) return;
    create.mutate(input, {
      onSuccess: () => {
        setOpen(false); setTouched(false); setTechnique(''); setBefore(''); setAfter('');
        setResults(''); setNextSteps(''); setAnchors('');
      },
    });
  };

  return (
    <Card>
      <CardHeader className="flex flex-row items-center justify-between space-y-0">
        <CardTitle className="flex items-center gap-2 text-base"><Brain className="h-4 w-4" /> Sessões de PNL</CardTitle>
        {!open && <Button size="sm" onClick={() => setOpen(true)}><Plus className="mr-1 h-4 w-4" /> Registrar sessão</Button>}
      </CardHeader>
      <CardContent className="space-y-4">
        {open && (
          <div className="space-y-3 rounded-md border p-3">
            <div className="space-y-1">
              <Label>Técnica usada</Label>
              <Select value={technique} onValueChange={setTechnique}>
                <SelectTrigger><SelectValue placeholder="Selecione" /></SelectTrigger>
                <SelectContent>{PNL_TECHNIQUES.map((t) => <SelectItem key={t} value={t}>{t}</SelectItem>)}</SelectContent>
              </Select>
            </div>
            <div className="grid grid-cols-2 gap-3">
              <div className="space-y-1"><Label htmlFor="pnl-b">Estado antes</Label>
                <Input id="pnl-b" value={before} onChange={(e) => setBefore(e.target.value)} /></div>
              <div className="space-y-1"><Label htmlFor="pnl-a">Estado depois</Label>
                <Input id="pnl-a" value={after} onChange={(e) => setAfter(e.target.value)} /></div>
            </div>
            {error && <p className="text-xs text-destructive">{error}</p>}
            <div className="space-y-1"><Label htmlFor="pnl-an">Âncoras instaladas (separadas por vírgula)</Label>
              <Input id="pnl-an" value={anchors} onChange={(e) => setAnchors(e.target.value)} /></div>
            <div className="space-y-1"><Label htmlFor="pnl-r">Resultado</Label>
              <Textarea id="pnl-r" rows={3} value={results} onChange={(e) => setResults(e.target.value)} /></div>
            <div className="space-y-1"><Label htmlFor="pnl-n">Próximos passos</Label>
              <Input id="pnl-n" value={nextSteps} onChange={(e) => setNextSteps(e.target.value)} /></div>
            <div className="flex justify-end gap-2">
              <Button variant="ghost" size="sm" onClick={() => setOpen(false)}>Cancelar</Button>
              <Button size="sm" onClick={submit} disabled={create.isPending}>Salvar sessão</Button>
            </div>
          </div>
        )}
        {isLoading && <Skeleton className="h-16 w-full" />}
        {isError && <p className="text-sm text-destructive">Não foi possível carregar as sessões.{' '}
          <button className="underline" onClick={() => refetch()}>Tentar de novo</button></p>}
        {!isLoading && !isError && sessions.length === 0 && !open && (
          <p className="text-sm text-muted-foreground">Nenhuma sessão registrada para este contato.</p>
        )}
        <ul className="space-y-2">
          {sessions.map((s) => (
            <li key={s.id} className="rounded-md border p-3 text-sm">
              <div className="mb-1 flex flex-wrap items-center gap-2">
                <Badge variant="secondary">{s.technique_used}</Badge>
                <span className="text-xs text-muted-foreground">
                  {s.session_date ? format(new Date(s.session_date), "dd 'de' MMM yyyy", { locale: ptBR }) : ''}
                </span>
                {s.emotional_state_before && (
                  <span className="text-xs">{s.emotional_state_before} → {s.emotional_state_after}</span>
                )}
              </div>
              {s.results_summary && <p className="whitespace-pre-wrap">{s.results_summary}</p>}
              {anchorsOf(s).length > 0 && (
                <div className="mt-1 flex flex-wrap gap-1">{anchorsOf(s).map((a) => <Badge key={a} variant="outline">{a}</Badge>)}</div>
              )}
              {s.next_steps && <p className="mt-1 text-muted-foreground"><strong>Próximos passos:</strong> {s.next_steps}</p>}
            </li>
          ))}
        </ul>
      </CardContent>
    </Card>
  );
}
