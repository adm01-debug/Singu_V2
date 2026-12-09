import { useState } from 'react';
import { Archive, ArchiveRestore, Pin, PinOff, Plus, StickyNote, Trash2 } from 'lucide-react';
import { format } from 'date-fns';
import { ptBR } from 'date-fns/locale';
import { Button } from '@/components/ui/button';
import { Card, CardContent, CardHeader, CardTitle } from '@/components/ui/card';
import { Textarea } from '@/components/ui/textarea';
import { Badge } from '@/components/ui/badge';
import { Skeleton } from '@/components/ui/skeleton';
import { Switch } from '@/components/ui/switch';
import { Label } from '@/components/ui/label';
import { Select, SelectContent, SelectItem, SelectTrigger, SelectValue } from '@/components/ui/select';
import {
  NOTE_TYPES,
  useContactNoteActions,
  useContactNotes,
  validateNoteContent,
} from '@/hooks/useContactNotes';

const typeLabel = (v: string | null) => NOTE_TYPES.find((t) => t.value === v)?.label ?? 'Rápida';

export function ContactNotesPanel({ contactId }: { contactId: string }) {
  const [showArchived, setShowArchived] = useState(false);
  const { data: notes = [], isLoading, isError, refetch } = useContactNotes(contactId, showArchived);
  const { create, patch, remove } = useContactNoteActions(contactId);
  const [content, setContent] = useState('');
  const [noteType, setNoteType] = useState('quick');
  const [touched, setTouched] = useState(false);

  const error = touched ? validateNoteContent(content) : null;

  const submit = () => {
    setTouched(true);
    if (validateNoteContent(content)) return;
    create.mutate({ content, note_type: noteType }, {
      onSuccess: () => { setContent(''); setTouched(false); },
    });
  };

  return (
    <Card>
      <CardHeader className="flex flex-row items-center justify-between space-y-0">
        <CardTitle className="flex items-center gap-2 text-base">
          <StickyNote className="h-4 w-4" /> Notas do contato
        </CardTitle>
        <div className="flex items-center gap-2">
          <Switch id="notes-archived" checked={showArchived} onCheckedChange={setShowArchived} />
          <Label htmlFor="notes-archived" className="text-xs">Mostrar arquivadas</Label>
        </div>
      </CardHeader>
      <CardContent className="space-y-4">
        <div className="space-y-2">
          <Textarea
            value={content}
            onChange={(e) => setContent(e.target.value)}
            placeholder="Registre algo que vale lembrar sobre este contato…"
            rows={3}
            aria-invalid={!!error}
          />
          {error && <p className="text-xs text-destructive">{error}</p>}
          <div className="flex items-center justify-between gap-2">
            <Select value={noteType} onValueChange={setNoteType}>
              <SelectTrigger className="w-40"><SelectValue /></SelectTrigger>
              <SelectContent>
                {NOTE_TYPES.map((t) => <SelectItem key={t.value} value={t.value}>{t.label}</SelectItem>)}
              </SelectContent>
            </Select>
            <Button size="sm" onClick={submit} disabled={create.isPending}>
              <Plus className="mr-1 h-4 w-4" /> Salvar nota
            </Button>
          </div>
        </div>

        {isLoading && <Skeleton className="h-20 w-full" />}
        {isError && (
          <p className="text-sm text-destructive">
            Não foi possível carregar as notas.{' '}
            <button className="underline" onClick={() => refetch()}>Tentar de novo</button>
          </p>
        )}
        {!isLoading && !isError && notes.length === 0 && (
          <p className="text-sm text-muted-foreground">Nenhuma nota ainda. Escreva a primeira acima.</p>
        )}

        <ul className="space-y-2">
          {notes.map((n) => (
            <li key={n.id} className="rounded-md border p-3">
              <div className="mb-1 flex items-center justify-between gap-2">
                <div className="flex items-center gap-2">
                  <Badge variant="secondary">{typeLabel(n.note_type)}</Badge>
                  {n.is_pinned && <Badge variant="outline">Fixada</Badge>}
                  {n.is_archived && <Badge variant="outline">Arquivada</Badge>}
                  <span className="text-xs text-muted-foreground">
                    {n.created_at ? format(new Date(n.created_at), "dd 'de' MMM, HH:mm", { locale: ptBR }) : ''}
                  </span>
                </div>
                <div className="flex gap-1">
                  <Button size="icon" variant="ghost" aria-label={n.is_pinned ? 'Desafixar' : 'Fixar'}
                    onClick={() => patch.mutate({ id: n.id, changes: { is_pinned: !n.is_pinned } })}>
                    {n.is_pinned ? <PinOff className="h-4 w-4" /> : <Pin className="h-4 w-4" />}
                  </Button>
                  <Button size="icon" variant="ghost" aria-label={n.is_archived ? 'Restaurar' : 'Arquivar'}
                    onClick={() => patch.mutate({ id: n.id, changes: { is_archived: !n.is_archived } })}>
                    {n.is_archived ? <ArchiveRestore className="h-4 w-4" /> : <Archive className="h-4 w-4" />}
                  </Button>
                  <Button size="icon" variant="ghost" aria-label="Excluir nota" onClick={() => remove.mutate(n.id)}>
                    <Trash2 className="h-4 w-4 text-destructive" />
                  </Button>
                </div>
              </div>
              <p className="whitespace-pre-wrap text-sm">{n.content}</p>
            </li>
          ))}
        </ul>
      </CardContent>
    </Card>
  );
}
