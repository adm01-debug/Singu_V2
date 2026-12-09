import { useState } from 'react';
import { FileText, Pencil, Plus, Trash2 } from 'lucide-react';
import { format } from 'date-fns';
import { ptBR } from 'date-fns/locale';
import { Button } from '@/components/ui/button';
import { Card, CardContent, CardHeader, CardTitle } from '@/components/ui/card';
import { Textarea } from '@/components/ui/textarea';
import { Input } from '@/components/ui/input';
import { Label } from '@/components/ui/label';
import { Skeleton } from '@/components/ui/skeleton';
import {
  takeawaysOf,
  useInteractionSummaries,
  useInteractionSummaryActions,
  validateSummary,
  type InteractionSummary,
} from '@/hooks/useInteractionSummaries';

interface Props { contactId: string; companyId?: string | null }

export function InteractionSummariesPanel({ contactId, companyId }: Props) {
  const { data: rows = [], isLoading, isError, refetch } = useInteractionSummaries(contactId);
  const { save, remove } = useInteractionSummaryActions(contactId, companyId);
  const [editing, setEditing] = useState<InteractionSummary | 'new' | null>(null);
  const [summary, setSummary] = useState('');
  const [takeaways, setTakeaways] = useState('');
  const [nextSteps, setNextSteps] = useState('');
  const [stage, setStage] = useState('');
  const [touched, setTouched] = useState(false);

  const input = { summary, takeaways: takeaways.split('\n'), next_steps: nextSteps, negotiation_stage_summary: stage };
  const error = touched ? validateSummary(input) : null;

  const open = (row: InteractionSummary | 'new') => {
    setEditing(row);
    setTouched(false);
    const r = row === 'new' ? null : row;
    setSummary(r?.summary ?? '');
    setTakeaways(r ? takeawaysOf(r).join('\n') : '');
    setNextSteps(r?.next_steps ?? '');
    setStage(r?.negotiation_stage_summary ?? '');
  };

  const submit = () => {
    setTouched(true);
    if (validateSummary(input)) return;
    save.mutate(
      { ...input, id: editing && editing !== 'new' ? editing.id : undefined,
        last_interaction_id: editing && editing !== 'new' ? editing.last_interaction_id : null },
      { onSuccess: () => setEditing(null) },
    );
  };

  return (
    <Card>
      <CardHeader className="flex flex-row items-center justify-between space-y-0">
        <CardTitle className="flex items-center gap-2 text-base">
          <FileText className="h-4 w-4" /> Resumos de interação
        </CardTitle>
        {!editing && (
          <Button size="sm" onClick={() => open('new')}><Plus className="mr-1 h-4 w-4" /> Novo resumo</Button>
        )}
      </CardHeader>
      <CardContent className="space-y-4">
        {editing && (
          <div className="space-y-3 rounded-md border p-3">
            <div className="space-y-1">
              <Label htmlFor="is-summary">Resumo</Label>
              <Textarea id="is-summary" rows={4} value={summary} onChange={(e) => setSummary(e.target.value)}
                placeholder="O que aconteceu e o que ficou combinado" aria-invalid={!!error} />
              {error && <p className="text-xs text-destructive">{error}</p>}
            </div>
            <div className="space-y-1">
              <Label htmlFor="is-take">Aprendizados (um por linha)</Label>
              <Textarea id="is-take" rows={3} value={takeaways} onChange={(e) => setTakeaways(e.target.value)} />
            </div>
            <div className="space-y-1">
              <Label htmlFor="is-next">Próximos passos</Label>
              <Input id="is-next" value={nextSteps} onChange={(e) => setNextSteps(e.target.value)} />
            </div>
            <div className="space-y-1">
              <Label htmlFor="is-stage">Etapa da negociação</Label>
              <Input id="is-stage" value={stage} onChange={(e) => setStage(e.target.value)}
                placeholder="Ex.: aguardando aprovação do orçamento" />
            </div>
            <div className="flex justify-end gap-2">
              <Button variant="ghost" size="sm" onClick={() => setEditing(null)}>Cancelar</Button>
              <Button size="sm" onClick={submit} disabled={save.isPending}>Salvar resumo</Button>
            </div>
          </div>
        )}

        {isLoading && <Skeleton className="h-20 w-full" />}
        {isError && (
          <p className="text-sm text-destructive">Não foi possível carregar os resumos.{' '}
            <button className="underline" onClick={() => refetch()}>Tentar de novo</button></p>
        )}
        {!isLoading && !isError && rows.length === 0 && !editing && (
          <p className="text-sm text-muted-foreground">Nenhum resumo ainda. Registre o que foi conversado para não depender de memória.</p>
        )}

        <ul className="space-y-3">
          {rows.map((r) => (
            <li key={r.id} className="rounded-md border p-3 text-sm">
              <div className="mb-1 flex items-center justify-between">
                <span className="text-xs text-muted-foreground">
                  {r.created_at ? format(new Date(r.created_at), "dd 'de' MMM yyyy", { locale: ptBR }) : ''}
                </span>
                <div className="flex gap-1">
                  <Button size="icon" variant="ghost" aria-label="Editar resumo" onClick={() => open(r)}><Pencil className="h-4 w-4" /></Button>
                  <Button size="icon" variant="ghost" aria-label="Excluir resumo" onClick={() => remove.mutate(r.id)}>
                    <Trash2 className="h-4 w-4 text-destructive" /></Button>
                </div>
              </div>
              <p className="whitespace-pre-wrap">{r.summary}</p>
              {takeawaysOf(r).length > 0 && (
                <ul className="mt-2 list-disc pl-5 text-muted-foreground">
                  {takeawaysOf(r).map((t) => <li key={t}>{t}</li>)}
                </ul>
              )}
              {r.next_steps && <p className="mt-2"><strong>Próximos passos:</strong> {r.next_steps}</p>}
              {r.negotiation_stage_summary && <p className="mt-1"><strong>Etapa:</strong> {r.negotiation_stage_summary}</p>}
            </li>
          ))}
        </ul>
      </CardContent>
    </Card>
  );
}
