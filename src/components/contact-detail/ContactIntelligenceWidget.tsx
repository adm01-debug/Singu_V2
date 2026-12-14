import { AlertTriangle, Brain, Lightbulb, Sparkles } from 'lucide-react';
import { Card, CardContent, CardHeader, CardTitle } from '@/components/ui/card';
import { Badge } from '@/components/ui/badge';
import { Skeleton } from '@/components/ui/skeleton';
import { useContactIntelligence } from '@/hooks/useContactIntelligence';
import { cn } from '@/lib/utils';

interface Props {
  contactId: string;
}

const DISC_LABELS: Record<string, string> = {
  D: 'Dominância',
  I: 'Influência',
  S: 'Estabilidade',
  C: 'Conformidade',
};

function formatDate(value: string | null): string | null {
  if (!value) return null;
  const date = new Date(value);
  if (Number.isNaN(date.getTime())) return null;
  return date.toLocaleDateString('pt-BR');
}

export function ContactIntelligenceWidget({ contactId }: Props) {
  const { data, isLoading, error } = useContactIntelligence(contactId);

  if (isLoading) {
    return (
      <Card>
        <CardHeader className="pb-2"><Skeleton className="h-4 w-32" /></CardHeader>
        <CardContent className="space-y-2">
          {[1, 2, 3].map(i => <Skeleton key={i} className="h-8" />)}
        </CardContent>
      </Card>
    );
  }

  if (error) return null;

  const analyzedAt = data ? formatDate(data.analyzedAt) : null;

  if (!data?.hasAnyData) {
    return (
      <Card>
        <CardHeader className="pb-2">
          <CardTitle className="flex items-center gap-2 text-sm">
            <Brain className="h-4 w-4 text-primary" />
            Inteligência 360°
          </CardTitle>
        </CardHeader>
        <CardContent>
          <p className="text-xs text-muted-foreground">
            Sem análise comportamental registrada para este contato. As seções aparecem
            depois que a IA processa uma conversa ou você preenche o perfil na aba Comportamental.
          </p>
        </CardContent>
      </Card>
    );
  }

  const discScores: Array<readonly [string, number]> = [];
  if (data.disc) {
    for (const [letter, score] of [
      ['D', data.disc.scores.d],
      ['I', data.disc.scores.i],
      ['S', data.disc.scores.s],
      ['C', data.disc.scores.c],
    ] as const) {
      if (typeof score === 'number') discScores.push([letter, score]);
    }
  }

  return (
    <Card>
      <CardHeader className="pb-2">
        <CardTitle className="flex items-center justify-between gap-2 text-sm">
          <span className="flex items-center gap-2">
            <Brain className="h-4 w-4 text-primary" />
            Inteligência 360°
          </span>
          {analyzedAt && <span className="text-[10px] font-normal text-muted-foreground">Analisado em {analyzedAt}</span>}
        </CardTitle>
      </CardHeader>
      <CardContent className="space-y-3">
        <div className="flex flex-wrap gap-1.5">
          {data.disc?.primary && (
            <Badge variant="outline" className="text-[10px]">
              DISC: {data.disc.primary}
              {data.disc.secondary ? ` / ${data.disc.secondary}` : ''}
            </Badge>
          )}
          {data.eq?.level && (
            <Badge variant="outline" className="text-[10px]">
              EQ: {data.eq.level}{data.eq.score !== null ? ` (${data.eq.score})` : ''}
            </Badge>
          )}
          {data.emotionalState?.state && (
            <Badge variant="outline" className="text-[10px]">Estado: {data.emotionalState.state}</Badge>
          )}
          {data.hiddenObjections.length > 0 && (
            <Badge variant="outline" className={cn('text-[10px]', 'border-warning/40 text-warning')}>
              {data.hiddenObjections.length} objeção(ões) oculta(s)
            </Badge>
          )}
          {data.insights.length > 0 && (
            <Badge variant="outline" className="text-[10px] border-info/40 text-info">
              {data.insights.length} insight(s) ativo(s)
            </Badge>
          )}
        </div>

        {discScores.length > 0 && (
          <div className="grid grid-cols-4 gap-1.5">
            {discScores.map(([letter, score]) => (
              <div key={letter} className="rounded-lg bg-muted/20 p-1.5 text-center">
                <p className="text-[10px] text-muted-foreground">{DISC_LABELS[letter] ?? letter}</p>
                <p className="text-sm font-semibold tabular-nums">{score}</p>
                <p className="text-[10px] text-muted-foreground">{letter}</p>
              </div>
            ))}
          </div>
        )}

        {data.disc?.summary && (
          <p className="text-[11px] text-muted-foreground leading-snug">{data.disc.summary}</p>
        )}

        {data.hiddenObjections.length > 0 && (
          <div className="space-y-1">
            <p className="flex items-center gap-1 text-[11px] font-medium text-muted-foreground">
              <AlertTriangle className="h-3 w-3 text-warning" />
              Objeções a sondar
            </p>
            {data.hiddenObjections.slice(0, 2).map((objection, index) => (
              <p key={`${objection.type ?? 'objecao'}-${index}`} className="text-[11px] leading-snug">
                <span className="font-medium">{objection.type ?? 'Objeção'}</span>
                {objection.severity ? ` · ${objection.severity}` : ''}
                {objection.realObjection ? ` — ${objection.realObjection}` : ''}
              </p>
            ))}
          </div>
        )}

        {data.insights.length > 0 && (
          <div className="space-y-1">
            <p className="flex items-center gap-1 text-[11px] font-medium text-muted-foreground">
              <Lightbulb className="h-3 w-3 text-info" />
              Insights
            </p>
            {data.insights.slice(0, 2).map((insight, index) => (
              <p key={`${insight.title ?? 'insight'}-${index}`} className="text-[11px] leading-snug">
                {insight.title ?? insight.description ?? 'Insight sem título'}
              </p>
            ))}
          </div>
        )}

        {data.values.length > 0 && (
          <div className="flex items-center gap-1.5 flex-wrap">
            <p className="flex items-center gap-1 text-[11px] font-medium text-muted-foreground">
              <Sparkles className="h-3 w-3 text-success" />
              Valores
            </p>
            {data.values.slice(0, 3).map((value, index) => (
              <Badge key={`${value.name ?? 'valor'}-${index}`} variant="secondary" className="text-[10px]">
                {value.name ?? value.category ?? '—'}
              </Badge>
            ))}
          </div>
        )}

        {data.metaprograms && (data.metaprograms.toward !== null || data.metaprograms.awayFrom !== null) && (
          <div className="flex items-center gap-3 border-t border-border/20 pt-1 text-[11px] text-muted-foreground">
            <span>Meta: Toward {data.metaprograms.toward ?? '—'} · Away {data.metaprograms.awayFrom ?? '—'}</span>
            {data.metaprograms.internal !== null && (
              <span>Interno {data.metaprograms.internal} · Externo {data.metaprograms.external ?? '—'}</span>
            )}
          </div>
        )}
      </CardContent>
    </Card>
  );
}
