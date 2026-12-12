import { AlertTriangle, Activity, Sparkles, RefreshCw } from 'lucide-react';
import { toast } from 'sonner';
import { Badge } from '@/components/ui/badge';
import { Button } from '@/components/ui/button';
import { Card, CardContent, CardHeader, CardTitle } from '@/components/ui/card';
import { Progress } from '@/components/ui/progress';
import { cn } from '@/lib/utils';
import { mensagemDeErroRelacionamento, useCalcularHealthScore } from '@/hooks/useInteligenciaRelacionamento';
import { ROTULO_HEALTH } from '@/types/relacionamento';

interface Props {
  contactId: string;
}

const COR_POR_STATUS: Record<string, string> = {
  excellent: 'text-success',
  good: 'text-info',
  at_risk: 'text-warning',
  critical: 'text-destructive',
};

const ROTULO_COMPONENTE: Record<string, string> = {
  engagement: 'Engajamento (30%)',
  recency: 'Recência (25%)',
  satisfaction: 'Satisfação (30%)',
  growth: 'Crescimento (15%)',
};

/**
 * Health score do cliente: chama `calculate_client_health_score`, que não tinha chamador.
 *
 * A função também grava — atualiza `contacts.relationship_score` — então é um botão, não uma
 * consulta automática: o vendedor decide quando recalcular. Os pesos (engajamento 30%,
 * recência 25%, satisfação 30%, crescimento 15%), os alertas e as oportunidades vêm todos do
 * banco; esta tela só mostra.
 *
 * Satisfação é 30% e usa a última nota de `satisfaction_scores`; sem nota registrada a função
 * usa 50 fixo — por isso o cartão avisa quando o componente está no padrão.
 */
export function HealthScoreCard({ contactId }: Props) {
  const calcular = useCalcularHealthScore(contactId);
  const resultado = calcular.data ?? null;

  const executar = () => {
    calcular.mutate(undefined, {
      onSuccess: (dados) => {
        if (!dados) {
          toast.error('A função não devolveu resultado para este contato.');
          return;
        }
        toast.success(`Health score ${dados.health_score} — ${ROTULO_HEALTH[dados.health_status] ?? dados.health_status}`);
      },
      onError: (erro) => toast.error(mensagemDeErroRelacionamento(erro)),
    });
  };

  const semSatisfacaoReal = resultado?.components.satisfaction === 50;

  return (
    <Card>
      <CardHeader className="pb-3">
        <CardTitle className="flex items-center justify-between text-sm">
          <span className="flex items-center gap-2">
            <Activity className="h-4 w-4 text-primary" /> Health score do cliente
          </span>
          <Button size="sm" variant="outline" className="h-7 gap-1 text-xs" onClick={executar} disabled={calcular.isPending}>
            <RefreshCw className={cn('h-3 w-3', calcular.isPending && 'animate-spin')} />
            {calcular.isPending ? 'Calculando…' : 'Calcular'}
          </Button>
        </CardTitle>
      </CardHeader>
      <CardContent className="space-y-3">
        {!resultado && !calcular.isPending && (
          <p className="text-xs text-muted-foreground">
            Calcula engajamento, recência, satisfação e crescimento, e grava o resultado no
            score de relacionamento do contato.
          </p>
        )}

        {resultado && (
          <>
            <div className="flex items-center gap-3">
              <div className="flex h-14 w-14 items-center justify-center rounded-full border-4 border-primary/20">
                <span className={cn('text-xl font-bold', COR_POR_STATUS[resultado.health_status] ?? 'text-foreground')}>
                  {resultado.health_score}
                </span>
              </div>
              <div>
                <Badge variant="outline" className={cn('text-xs', COR_POR_STATUS[resultado.health_status] ?? '')}>
                  {ROTULO_HEALTH[resultado.health_status] ?? resultado.health_status}
                </Badge>
                {resultado.components.days_since_contact != null && (
                  <p className="mt-0.5 text-[11px] text-muted-foreground">
                    Último contato há {resultado.components.days_since_contact} dia(s)
                  </p>
                )}
              </div>
            </div>

            <div className="space-y-2">
              {(['engagement', 'recency', 'satisfaction', 'growth'] as const).map((chave) => {
                const valor = resultado.components[chave];
                return (
                  <div key={chave} className="space-y-1">
                    <div className="flex items-center justify-between text-[11px]">
                      <span className="text-muted-foreground">{ROTULO_COMPONENTE[chave]}</span>
                      <span className="font-semibold">{valor ?? '—'}</span>
                    </div>
                    <Progress value={valor ?? 0} className="h-1.5" />
                  </div>
                );
              })}
            </div>

            {semSatisfacaoReal && (
              <p className="rounded border border-warning/30 bg-warning/5 p-2 text-[11px]">
                A satisfação está no valor padrão (50) porque não há nota registrada para este
                contato — e ela pesa 30% do score. Registre uma no cartão de satisfação.
              </p>
            )}

            {resultado.risk_alerts.length > 0 && (
              <div>
                <p className="mb-1 flex items-center gap-1 text-xs font-medium text-muted-foreground">
                  <AlertTriangle className="h-3 w-3" /> Alertas
                </p>
                <ul className="space-y-0.5">
                  {resultado.risk_alerts.map((a) => <li key={a} className="text-[11px]">• {a}</li>)}
                </ul>
              </div>
            )}

            {resultado.opportunities.length > 0 && (
              <div>
                <p className="mb-1 flex items-center gap-1 text-xs font-medium text-muted-foreground">
                  <Sparkles className="h-3 w-3" /> Oportunidades
                </p>
                <ul className="space-y-0.5">
                  {resultado.opportunities.map((o) => <li key={o} className="text-[11px]">• {o}</li>)}
                </ul>
              </div>
            )}
          </>
        )}
      </CardContent>
    </Card>
  );
}
