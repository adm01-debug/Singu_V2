import { supabase } from '@/integrations/supabase/client';
import { logger } from '@/lib/logger';

const CAMPOS_OBSERVADOS = ['relationship_stage', 'relationship_score', 'sentiment', 'tags'] as const;

type Contato = Partial<Record<(typeof CAMPOS_OBSERVADOS)[number], unknown>>;

/** Dispara o motor de regras sem atrasar nem derrubar a gravação que o originou. */
function avaliar(contactId: string, event: Record<string, unknown>) {
  void supabase.functions
    .invoke('automation-runner', { body: { contact_id: contactId, event } })
    .then(({ error }) => {
      if (error) logger.warn('Automações não avaliadas:', { contactId, error: error.message });
    })
    .catch((error: unknown) => logger.warn('Automações não avaliadas:', { contactId, error }));
}

export function aoAtualizarContato(contactId: string, antes: Contato | null | undefined, mudancas: Contato) {
  if (!antes) return;
  const previous: Record<string, unknown> = {};
  for (const campo of CAMPOS_OBSERVADOS) {
    if (mudancas[campo] === undefined) continue;
    if (JSON.stringify(mudancas[campo]) === JSON.stringify(antes[campo] ?? null)) continue;
    previous[campo] = antes[campo] ?? null;
  }
  if (Object.keys(previous).length === 0) return;
  avaliar(contactId, { previous, interactionCreated: false });
}

export function aoCriarInteracao(contactId: string) {
  avaliar(contactId, { interactionCreated: true });
}
