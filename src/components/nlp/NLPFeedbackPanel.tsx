import { useState } from 'react';
import { ThumbsDown, ThumbsUp } from 'lucide-react';
import { format } from 'date-fns';
import { ptBR } from 'date-fns/locale';
import { Badge } from '@/components/ui/badge';
import { Button } from '@/components/ui/button';
import { Card, CardContent, CardHeader, CardTitle } from '@/components/ui/card';
import { Input } from '@/components/ui/input';
import { Label } from '@/components/ui/label';
import { Textarea } from '@/components/ui/textarea';
import { Select, SelectContent, SelectItem, SelectTrigger, SelectValue } from '@/components/ui/select';
import type { Json } from '@/integrations/supabase/types';
import {
  NLP_ANALYSIS_TYPES, accuracyRate, useNlpFeedback, useSubmitNlpFeedback, validateNlpFeedback,
} from '@/hooks/useNlpFeedback';

interface Props {
  contactId: string;
  /** O que o sistema detectou hoje para este contato (guardado junto do feedback). */
  detection?: Json;
}

export function NLPFeedbackPanel({ contactId, detection = {} }: Props) {
  const { data: rows = [], isLoading } = useNlpFeedback(contactId);
  const submit = useSubmitNlpFeedback(contactId);
  const [type, setType] = useState('vak');
  const [correct, setCorrect] = useState(true);
  const [adjusted, setAdjusted] = useState('');
  const [notes, setNotes] = useState('');
  const [touched, setTouched] = useState(false);

  const input = { analysis_type: type, is_correct: correct, adjusted_value: adjusted, feedback_notes: notes, original_detection: detection };
  const error = touched ? validateNlpFeedback(input) : null;
  const rate = accuracyRate(rows);

  const send = () => {
    setTouched(true);
    if (validateNlpFeedback(input)) return;
    submit.mutate(input, { onSuccess: () => { setAdjusted(''); setNotes(''); setTouched(false); setCorrect(true); } });
  };

  return (
    <Card>
      <CardHeader className="flex flex-row items-center justify-between space-y-0">
        <CardTitle className="text-base">A detecção está certa?</CardTitle>
        {rate != null && <Badge variant="secondary">Acerto: {rate.toFixed(0)}% ({rows.length})</Badge>}
      </CardHeader>
      <CardContent className="space-y-3">
        <div className="flex flex-wrap items-end gap-3">
          <div className="space-y-1">
            <Label>Análise</Label>
            <Select value={type} onValueChange={setType}>
              <SelectTrigger className="w-44"><SelectValue /></SelectTrigger>
              <SelectContent>{NLP_ANALYSIS_TYPES.map((t) => <SelectItem key={t.value} value={t.value}>{t.label}</SelectItem>)}</SelectContent>
            </Select>
          </div>
          <Button variant={correct ? 'default' : 'outline'} size="sm" onClick={() => setCorrect(true)}>
            <ThumbsUp className="mr-1 h-4 w-4" /> Correta
          </Button>
          <Button variant={!correct ? 'destructive' : 'outline'} size="sm" onClick={() => setCorrect(false)}>
            <ThumbsDown className="mr-1 h-4 w-4" /> Errada
          </Button>
        </div>
        {!correct && (
          <div className="space-y-1">
            <Label htmlFor="nlp-adj">Valor correto</Label>
            <Input id="nlp-adj" value={adjusted} onChange={(e) => setAdjusted(e.target.value)} placeholder="Ex.: Auditivo" aria-invalid={!!error} />
          </div>
        )}
        {error && <p className="text-xs text-destructive">{error}</p>}
        <Textarea rows={2} value={notes} onChange={(e) => setNotes(e.target.value)} placeholder="Observações (opcional)" />
        <div className="flex justify-end"><Button size="sm" onClick={send} disabled={submit.isPending}>Enviar feedback</Button></div>

        {!isLoading && rows.length === 0 && <p className="text-xs text-muted-foreground">Nenhum feedback ainda para este contato.</p>}
        <ul className="space-y-1">
          {rows.slice(0, 5).map((r) => (
            <li key={r.id} className="flex items-center gap-2 text-xs text-muted-foreground">
              {r.is_correct ? <ThumbsUp className="h-3 w-3 text-success" /> : <ThumbsDown className="h-3 w-3 text-destructive" />}
              <span>{NLP_ANALYSIS_TYPES.find((t) => t.value === r.analysis_type)?.label ?? r.analysis_type}</span>
              <span>{r.created_at ? format(new Date(r.created_at), 'dd/MM/yyyy', { locale: ptBR }) : ''}</span>
            </li>
          ))}
        </ul>
      </CardContent>
    </Card>
  );
}
