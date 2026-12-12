import { Handshake, MessageCircle, Ban } from 'lucide-react';
import { Badge } from '@/components/ui/badge';
import { Card, CardContent, CardHeader, CardTitle } from '@/components/ui/card';
import { useSugestoesRapport } from '@/hooks/useInteligenciaRelacionamento';
import { mensagemDeErroRelacionamento } from '@/hooks/useInteligenciaRelacionamento';
import { ROTULO_VALOR_RAPPORT, type ValorRapport } from '@/types/relacionamento';

interface Props {
  contactId: string;
}

/**
 * Sugestões de rapport: chama `generate_rapport_suggestions`, que não tinha chamador.
 *
 * Só lê — estilo de comunicação vigente, interesses ativos e o último score de rapport — e
 * devolve os padrões dela quando não há dado ("Observe e espelhe o ritmo", "Pergunte sobre o
 * dia/semana"). O cartão diz quando é padrão, para o vendedor saber que falta preencher o
 * estilo de comunicação e os interesses, e não confundir padrão com análise.
 */
export function SugestoesRapportCard({ contactId }: Props) {
  const { data, isLoading, error } = useSugestoesRapport(contactId);

  const soPadrao =
    data !== null &&
    data !== undefined &&
    data.shared_interests.length === 0 &&
    data.mirroring_tips.length === 1 &&
    data.mirroring_tips[0] === 'Observe e espelhe o ritmo';

  return (
    <Card>
      <CardHeader className="pb-3">
        <CardTitle className="flex items-center justify-between text-sm">
          <span className="flex items-center gap-2">
            <Handshake className="h-4 w-4 text-success" /> Sugestões de rapport
          </span>
          {data && <Badge variant="outline" className="text-[10px]">Score {data.rapport_score}</Badge>}
        </CardTitle>
      </CardHeader>
      <CardContent className="space-y-3">
        {isLoading && <p className="text-xs text-muted-foreground">Carregando…</p>}
        {error && <p className="text-xs text-destructive">{mensagemDeErroRelacionamento(error)}</p>}

        {data && (
          <>
            {data.mirroring_tips.length > 0 && (
              <div>
                <p className="mb-1 text-xs font-medium text-muted-foreground">Como espelhar</p>
                <ul className="space-y-0.5">
                  {data.mirroring_tips.map((t) => <li key={t} className="text-[11px]">• {t}</li>)}
                </ul>
              </div>
            )}

            {data.conversation_starters.length > 0 && (
              <div>
                <p className="mb-1 flex items-center gap-1 text-xs font-medium text-muted-foreground">
                  <MessageCircle className="h-3 w-3" /> Aberturas de conversa
                </p>
                <div className="flex flex-wrap gap-1">
                  {data.conversation_starters.map((a) => (
                    <Badge key={a} variant="secondary" className="text-[10px]">{a}</Badge>
                  ))}
                </div>
              </div>
            )}

            {data.shared_interests.length > 0 && (
              <div>
                <p className="mb-1 text-xs font-medium text-muted-foreground">Interesses em comum</p>
                <div className="flex flex-wrap gap-1">
                  {data.shared_interests.map((i) => (
                    <Badge key={`${i.category}-${i.name}`} variant="outline" className="text-[10px]">
                      {i.name}
                      {i.value ? ` · ${ROTULO_VALOR_RAPPORT[i.value as ValorRapport] ?? i.value}` : ''}
                    </Badge>
                  ))}
                </div>
              </div>
            )}

            {data.topics_to_avoid.length > 0 && (
              <div>
                <p className="mb-1 flex items-center gap-1 text-xs font-medium text-muted-foreground">
                  <Ban className="h-3 w-3" /> Evitar
                </p>
                <div className="flex flex-wrap gap-1">
                  {data.topics_to_avoid.map((t) => (
                    <Badge key={t} variant="outline" className="text-[10px] text-destructive">{t}</Badge>
                  ))}
                </div>
              </div>
            )}

            {soPadrao && (
              <p className="rounded border border-warning/30 bg-warning/5 p-2 text-[11px]">
                Estas são as sugestões padrão da função: este contato ainda não tem estilo de
                comunicação nem interesses registrados.
              </p>
            )}
          </>
        )}
      </CardContent>
    </Card>
  );
}
