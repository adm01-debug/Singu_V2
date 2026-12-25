import { useMutation, useQueryClient } from '@tanstack/react-query';
import { updateExternalData } from '@/lib/externalData';
import { supabase } from '@/integrations/supabase/client';
import { useAuth } from './useAuth';
import { toast } from 'sonner';
import { parseApiError } from '@/lib/errorMessages';
import { lerEdicaoFicha360 } from '@/lib/familyInfo';

/**
 * Separa o que vai para `contacts` do que mora em outra tabela:
 * - `family_info` no formato do card (`{spouse, children}`) → `contact_relatives` (cônjuge/filho);
 * - `positive_anchors` → tabela `emotional_anchors` (anchor_type = 'positive'), de onde
 *   `vw_singu_rapport_intel` lê; `contacts` não tem essa coluna (o UPDATE inteiro falhava).
 * - `interests` → `interests_array`, a coluna que a view e o formulário usam
 *   (mantém `interests` espelhado, como `useContacts.ts` já faz).
 * - `upcoming_events` → derivado da view a partir de `life_events` (ver
 *   migration 20261207262000, vw_singu_rapport_intel); `contacts` não tem essa
 *   coluna, então mandá-la no UPDATE fazia a edição inteira do card falhar com
 *   "Could not find the 'upcoming_events' column of 'contacts'".
 */
export function splitRapportUpdates(updates: Record<string, unknown>): {
  contactUpdates: Record<string, unknown>;
  anchors: string[] | null;
  familia: { conjuge: string; filhos: string[] } | null;
} {
  const { positive_anchors, upcoming_events: _derivedEvents, ...rest } = updates;
  const contactUpdates: Record<string, unknown> = { ...rest };
  // `upcoming_events` é derivado de `life_events` pela view vw_singu_rapport_intel; `contacts`
  // não tem essa coluna e mandá-la no UPDATE fazia a edição inteira falhar.
  delete contactUpdates.upcoming_events;
  if (Array.isArray(rest.interests)) contactUpdates.interests_array = rest.interests;
  const anchors = Array.isArray(positive_anchors)
    ? [...new Set(positive_anchors.filter((a): a is string => typeof a === 'string').map(a => a.trim()).filter(Boolean))]
    : null;
  // Cônjuge/filhos do card vão para contact_relatives; family_info (texto livre) não é sobrescrito com JSON.
  const familia = lerEdicaoFicha360(rest.family_info);
  if (familia) delete contactUpdates.family_info;
  return { contactUpdates, anchors, familia };
}

const TIPOS_FILHO = ['filho', 'filha'];

/** Deixa cônjuge e filhos do contato (parentes do usuário) iguais ao que foi editado no card. */
async function syncConjugeEFilhos(userId: string, contactId: string, familia: { conjuge: string; filhos: string[] }) {
  const { data, error } = await supabase
    .from('contact_relatives')
    .select('id, name, relationship_type')
    .eq('user_id', userId)
    .eq('contact_id', contactId)
    .in('relationship_type', ['conjuge', ...TIPOS_FILHO]);
  if (error) throw error;
  const rows = data ?? [];
  const conjuges = rows.filter(r => r.relationship_type === 'conjuge');
  const filhos = rows.filter(r => TIPOS_FILHO.includes(r.relationship_type));

  const inserir: Array<{ name: string; relationship_type: string }> = [];
  const remover: string[] = [];

  if (!familia.conjuge) {
    remover.push(...conjuges.map(r => r.id));
  } else if (!conjuges.some(r => r.name === familia.conjuge)) {
    if (conjuges.length === 1) {
      // Troca de nome preserva telefone, aniversário e demais dados do parente.
      const { error: upErr } = await supabase
        .from('contact_relatives')
        .update({ name: familia.conjuge })
        .eq('user_id', userId)
        .eq('id', conjuges[0].id);
      if (upErr) throw upErr;
    } else {
      inserir.push({ name: familia.conjuge, relationship_type: 'conjuge' });
    }
  }
  for (const nome of familia.filhos) {
    if (!filhos.some(r => r.name === nome)) inserir.push({ name: nome, relationship_type: 'filho' });
  }
  // Remoção feita pelo próprio usuário no card (lixeira/campo vazio), só nas linhas dele.
  remover.push(...filhos.filter(r => !familia.filhos.includes(r.name)).map(r => r.id));

  if (inserir.length > 0) {
    const { error: insErr } = await supabase
      .from('contact_relatives')
      .insert(inserir.map(p => ({ ...p, user_id: userId, contact_id: contactId })));
    if (insErr) throw insErr;
  }
  if (remover.length > 0) {
    const { error: delErr } = await supabase.from('contact_relatives').delete().eq('user_id', userId).in('id', remover);
    if (delErr) throw delErr;
  }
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

      const { contactUpdates, anchors, familia } = splitRapportUpdates(updates);
      const { data, error } = await updateExternalData('contacts', contactId, contactUpdates);
      if (error) throw error;
      if (anchors) await syncPositiveAnchors(user.id, contactId, anchors);
      if (familia) await syncConjugeEFilhos(user.id, contactId, familia);
      return data;
    },
    onSuccess: () => {
      queryClient.invalidateQueries({ queryKey: ['rapport-intel', contactId] });
      queryClient.invalidateQueries({ queryKey: ['contact', contactId] });
      queryClient.invalidateQueries({ queryKey: ['ficha360', contactId] });
      queryClient.invalidateQueries({ queryKey: ['emotional-anchors', contactId] });
      queryClient.invalidateQueries({ queryKey: ['contact-relational-data', contactId] });
      toast.success('Informações de rapport atualizadas');
    },
    onError: (error) => {
      toast.error(`Erro ao atualizar: ${parseApiError(error)}`);
    }
  });
}
