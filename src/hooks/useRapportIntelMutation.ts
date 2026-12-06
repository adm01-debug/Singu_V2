import { useMutation, useQueryClient } from '@tanstack/react-query';
import { updateExternalData } from '@/lib/externalData';
import { supabase } from '@/integrations/supabase/client';
import { useAuth } from './useAuth';
import { toast } from 'sonner';
import { parseApiError } from '@/lib/errorMessages';

/**
 * Separa o que vai para `contacts` do que mora em outra tabela:
 * - `positive_anchors` → tabela `emotional_anchors` (anchor_type = 'positive'), de onde
 *   `vw_singu_rapport_intel` lê; `contacts` não tem essa coluna (o UPDATE inteiro falhava).
 * - `interests` → `interests_array`, a coluna que a view e o formulário usam
 *   (mantém `interests` espelhado, como `useContacts.ts` já faz).
 */
export function splitRapportUpdates(updates: Record<string, unknown>): {
  contactUpdates: Record<string, unknown>;
  anchors: string[] | null;
} {
  const { positive_anchors, ...rest } = updates;
  const contactUpdates: Record<string, unknown> = { ...rest };
  if (Array.isArray(rest.interests)) contactUpdates.interests_array = rest.interests;
  const anchors = Array.isArray(positive_anchors)
    ? [...new Set(positive_anchors.filter((a): a is string => typeof a === 'string').map(a => a.trim()).filter(Boolean))]
    : null;
  return { contactUpdates, anchors };
}

/** Deixa as âncoras positivas do usuário para o contato iguais à lista editada. */
async function syncPositiveAnchors(userId: string, contactId: string, wanted: string[]) {
  const { data: existing, error } = await supabase
    .from('emotional_anchors')
    .select('id, trigger_word')
    .eq('user_id', userId)
    .eq('contact_id', contactId)
    .eq('anchor_type', 'positive');
  if (error) throw error;

  const rows = existing ?? [];
  const toInsert = wanted.filter(w => !rows.some(r => r.trigger_word === w));
  // Remoção feita pelo próprio usuário no card (botão de lixeira), só nas linhas dele.
  const toRemove = rows.filter(r => !wanted.includes(r.trigger_word)).map(r => r.id);

  if (toInsert.length > 0) {
    const { error: insErr } = await supabase.from('emotional_anchors').insert(
      toInsert.map(trigger_word => ({
        user_id: userId,
        contact_id: contactId,
        trigger_word,
        anchor_type: 'positive',
        emotional_state: 'Confiança',
        strength: 5,
        context: 'Registrada na Ficha 360',
      })),
    );
    if (insErr) throw insErr;
  }
  if (toRemove.length > 0) {
    const { error: delErr } = await supabase
      .from('emotional_anchors')
      .delete()
      .eq('user_id', userId)
      .in('id', toRemove);
    if (delErr) throw delErr;
  }
}

export function useRapportIntelMutation(contactId: string | undefined) {
  const queryClient = useQueryClient();
  const { user } = useAuth();

  return useMutation({
    mutationFn: async (updates: Record<string, unknown>) => {
      if (!contactId || !user) throw new Error('ID do contato ou usuário ausente');

      const { contactUpdates, anchors } = splitRapportUpdates(updates);
      const { data, error } = await updateExternalData('contacts', contactId, contactUpdates);
      if (error) throw error;
      if (anchors) await syncPositiveAnchors(user.id, contactId, anchors);
      return data;
    },
    onSuccess: () => {
      queryClient.invalidateQueries({ queryKey: ['rapport-intel', contactId] });
      queryClient.invalidateQueries({ queryKey: ['contact', contactId] });
      queryClient.invalidateQueries({ queryKey: ['ficha360', contactId] });
      queryClient.invalidateQueries({ queryKey: ['emotional-anchors', contactId] });
      toast.success('Informações de rapport atualizadas');
    },
    onError: (error) => {
      toast.error(`Erro ao atualizar: ${parseApiError(error)}`);
    }
  });
}
