import { Brain, Lightbulb, Shield, Target, Zap } from 'lucide-react';
import { Card, CardContent, CardHeader, CardTitle } from '@/components/ui/card';
import { Badge } from '@/components/ui/badge';
import { Input } from '@/components/ui/input';
import { Textarea } from '@/components/ui/textarea';

// `type` (e não interface) porque vai direto para a coluna JSON insights_data.
export type ReportInsights = {
  recurringObjections: string[];
  topPreferences: string[];
  preferredTone: string;
  communicationRecommendations: string[];
};

interface Props {
  insights: ReportInsights | null;
  editing: boolean;
  onChange: (patch: Partial<ReportInsights>) => void;
}

export function InsightsHistorico({ insights, editing, onChange }: Props) {
  const preferencias = insights?.topPreferences.filter(Boolean) ?? [];
  const objecoes = insights?.recurringObjections.filter(Boolean) ?? [];
  const recomendacoes = insights?.communicationRecommendations.filter(Boolean) ?? [];

  return (
    <section className="mb-8">
      <h2 className="text-xl font-bold text-foreground border-b-2 border-primary pb-2 mb-6 flex items-center gap-2">
        <Brain className="h-5 w-5 text-primary" /> Insights do Histórico
      </h2>

      <div className="grid grid-cols-1 md:grid-cols-2 gap-6">
        <Card className="bg-muted/30 border-none shadow-none">
          <CardHeader className="pb-2">
            <CardTitle className="text-sm flex items-center gap-2">
              <Target className="h-4 w-4 text-primary" /> Preferências e Tom
            </CardTitle>
          </CardHeader>
          <CardContent className="space-y-4">
            <div>
              <p className="text-xs font-bold text-muted-foreground uppercase tracking-wider mb-2">Tom Preferido</p>
              {editing ? (
                <Input
                  value={insights?.preferredTone ?? ''}
                  onChange={(e) => onChange({ preferredTone: e.target.value })}
                  className="h-8 text-sm"
                />
              ) : insights?.preferredTone ? (
                <Badge variant="secondary" className="bg-primary/10 text-primary border-primary/20">
                  {insights.preferredTone}
                </Badge>
              ) : (
                <p className="text-sm text-muted-foreground italic">Não informado.</p>
              )}
            </div>
            <div>
              <p className="text-xs font-bold text-muted-foreground uppercase tracking-wider mb-2">Padrões de Preferência</p>
              {editing ? (
                <Textarea
                  value={insights?.topPreferences.join('\n') ?? ''}
                  onChange={(e) => onChange({ topPreferences: e.target.value.split('\n') })}
                  className="text-sm min-h-[100px]"
                  placeholder="Uma preferência por linha"
                />
              ) : (
                <ul className="text-sm space-y-1.5">
                  {preferencias.length ? preferencias.map((p, i) => (
                    <li key={i} className="flex items-start gap-2">
                      <div className="h-1.5 w-1.5 rounded-full bg-primary mt-1.5 shrink-0" />
                      <span className="line-clamp-2">{p}</span>
                    </li>
                  )) : (
                    <li className="text-muted-foreground italic">Nenhum padrão detectado ainda.</li>
                  )}
                </ul>
              )}
            </div>
          </CardContent>
        </Card>

        <Card className="bg-muted/30 border-none shadow-none">
          <CardHeader className="pb-2">
            <CardTitle className="text-sm flex items-center gap-2">
              <Shield className="h-4 w-4 text-destructive" /> Objeções Recorrentes
            </CardTitle>
          </CardHeader>
          <CardContent>
            {editing ? (
              <Textarea
                value={insights?.recurringObjections.join('\n') ?? ''}
                onChange={(e) => onChange({ recurringObjections: e.target.value.split('\n') })}
                className="text-sm min-h-[120px]"
                placeholder="Uma objeção por linha"
              />
            ) : (
              <ul className="text-sm space-y-3">
                {objecoes.length ? objecoes.map((o, i) => (
                  <li key={i} className="bg-card/50 p-2.5 rounded border border-destructive/10">
                    <span className="text-destructive font-medium text-[11px] uppercase block mb-1">Barreira {i + 1}</span>
                    <p className="line-clamp-2 italic text-foreground/80">"{o}"</p>
                  </li>
                )) : (
                  <li className="text-muted-foreground italic">Nenhuma objeção explícita no histórico.</li>
                )}
              </ul>
            )}
          </CardContent>
        </Card>
      </div>

      <Card className="mt-6 border-primary/20 bg-primary/5">
        <CardHeader className="pb-2">
          <CardTitle className="text-sm flex items-center gap-2">
            <Lightbulb className="h-4 w-4 text-primary" /> Recomendações Estratégicas
          </CardTitle>
        </CardHeader>
        <CardContent>
          {editing ? (
            <Textarea
              value={insights?.communicationRecommendations.join('\n') ?? ''}
              onChange={(e) => onChange({ communicationRecommendations: e.target.value.split('\n') })}
              className="text-sm min-h-[100px]"
              placeholder="Uma recomendação por linha"
            />
          ) : recomendacoes.length ? (
            <div className="grid grid-cols-1 md:grid-cols-3 gap-4">
              {recomendacoes.map((rec, i) => (
                <div key={i} className="flex gap-3 items-start p-2">
                  <div className="bg-primary/20 rounded-full p-1 mt-0.5 shrink-0">
                    <Zap className="h-3 w-3 text-primary" />
                  </div>
                  <p className="text-xs leading-relaxed text-foreground/90">{rec}</p>
                </div>
              ))}
            </div>
          ) : (
            <p className="text-sm text-muted-foreground italic">Nenhuma recomendação registrada.</p>
          )}
        </CardContent>
      </Card>
    </section>
  );
}
