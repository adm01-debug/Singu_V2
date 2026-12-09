import { Target, AlertTriangle } from 'lucide-react';
import { Badge } from '@/components/ui/badge';
import { Card, CardContent, CardHeader, CardTitle } from '@/components/ui/card';
import { Progress } from '@/components/ui/progress';
import { mensagemDeErroRelacionamento } from '@/hooks/useInteligenciaRelacionamento';
import { useSugestoesDeGatilho } from '@/hooks/useGatilhosMedidos';

interface Props {
  contactId: string;
  /** Situação em que o gatilho vai ser usado; vai como `p_context` para a função. */
  contexto?: string;
}

const NEUTRO = 50;
const QUANTAS_MOSTRAR = 6;

/**
 * `suggest_triggers_for_contact`, consertada em 20261209160000.
 *
 * Responde uma pergunta diferente de `useClientTriggers` (o catálogo do navegador, que segue
 * na aba de gatilhos): aqui a ordem vem do que foi medido com esta pessoa — histórico de uso,
 * preferências registradas e o perfil DISC vigente — e não de uma tabela fixa por perfil.
 *
 * Quando todas as notas saem 50 e o motivo é "Gatilho universal", a função não tem nada para
 * medir: nenhum uso registrado, nenhuma preferência, nenhum DISC. O cartão diz isso em vez de
 * apresentar o padrão como análise.
 */
export function SugestoesDeGatilhoCard({ contactId, contexto }: Props) {
  const { data, isLoading, error } = useSugestoesDeGatilho(contactId, contexto);

  const sugestoes = data ?? [];
  const semBase =
    sugestoes.length > 0 &&
    sugestoes.every((s) => (s.effectiveness_score ?? NEUTRO) === NEUTRO && (s.times_used ?? 0) === 0);

  return (
    <Card>
      <CardHeader className="pb-3">
        <CardTitle className="flex items-center gap-2 text-sm">
          <Target className="h-4 w-4 text-primary" /> Gatilhos sugeridos pelo histórico
        </CardTitle>
      </CardHeader>
      <CardContent className="space-y-3">
        {isLoading && <p className="text-xs text-muted-foreground">Carregando…</p>}

        {error && (
          <p className="text-xs text-destructive">{mensagemDeErroRelacionamento(error)}</p>
        )}

        {semBase && (
          <p className="flex items-start gap-1.5 rounded-md bg-warning/10 p-2 text-xs text-warning-foreground">
            <AlertTriangle className="mt-0.5 h-3.5 w-3.5 shrink-0" />
            Todos empatados em 50: não há uso registrado, preferência nem perfil DISC para este
            contato. Registre um uso ou marque as preferências para a ordem passar a significar algo.
          </p>
        )}

        {!isLoading && !error && sugestoes.length === 0 && (
          <p className="text-xs text-muted-foreground">
            O catálogo de gatilhos está vazio ou inativo no banco.
          </p>
        )}

        <ul className="space-y-2.5">
          {sugestoes.slice(0, QUANTAS_MOSTRAR).map((s) => (
            <li key={s.trigger_type_id} className="space-y-1">
              <div className="flex items-baseline justify-between gap-2">
                <p className="text-xs font-medium">{s.trigger_name}</p>
                <span className="shrink-0 text-[10px] text-muted-foreground">
                  {Math.round(s.effectiveness_score ?? NEUTRO)}%
                  {(s.times_used ?? 0) > 0 ? ` · ${s.times_used}x` : ''}
                </span>
              </div>
              <Progress value={s.effectiveness_score ?? NEUTRO} className="h-1.5" />
              {s.recommendation_reason && (
                <Badge variant="outline" className="text-[10px]">{s.recommendation_reason}</Badge>
              )}
              {s.example_application && (
                <p className="text-[10px] italic text-muted-foreground">“{s.example_application}”</p>
              )}
            </li>
          ))}
        </ul>
      </CardContent>
    </Card>
  );
}
