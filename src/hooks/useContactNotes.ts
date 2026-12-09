import { useMutation, useQuery, useQueryClient } from '@tanstack/react-query';
import { supabase } from '@/integrations/supabase/client';
import { useAuth } from '@/hooks/useAuth';
import { toast } from 'sonner';
import { logger } from '@/lib/logger';
import type { Tables } from '@/integrations/supabase/types';

export type ContactNote = Tables<'contact_notes'>;

export const NOTE_TYPES = [
  { value: 'quick', label: 'Rápida' },
  { value: 'meeting', label: 'Reunião' },
  { value: 'call', label: 'Ligação' },
  { value: 'insight', label: 'Insight' },
] as const;

/** Regra de negócio: texto da nota entre 2 e 5000 caracteres, sem espaços nas pontas. */
export function validateNoteContent(content: string): string | null {
  const text = content.trim();
  if (text.length < 2) return 'Escreva ao menos 2 caracteres.';
  if (text.length > 5000) return 'A nota pode ter no máximo 5000 caracteres.';
  return null;
}

/** Fixadas primeiro; dentro de cada grupo, mais recentes primeiro. */
export function sortNotes(notes: ContactNote[]): ContactNote[] {
  return [...notes].sort((a, b) => {
    if (a.is_pinned !== b.is_pinned) return a.is_pinned ? -1 : 1;
    return new Date(b.created_at ?? 0).getTime() - new Date(a.created_at ?? 0).getTime();
  });
}

export function useContactNotes(contactId: string, includeArchived = false) {
  const { user } = useAuth();
  return useQuery({
    queryKey: ['contact-notes', contactId, user?.id, includeArchived],
    enabled: !!user && !!contactId,
    queryFn: async () => {
      let q = supabase.from('contact_notes').select('*').eq('contact_id', contactId);
      if (!includeArchived) q = q.eq('is_archived', false);
      const { data, error } = await q;
      if (error) throw error;
      return sortNotes(data ?? []);
    },
  });
}

export function useContactNoteActions(contactId: string) {
  const { user } = useAuth();
  const qc = useQueryClient();
  const invalidate = () => qc.invalidateQueries({ queryKey: ['contact-notes', contactId] });
  const onError = (e: unknown) => {
    logger.error('[contact_notes] falha', e);
    toast.error('Não foi possível salvar a nota. Tente novamente.');
  };

  const create = useMutation({
    mutationFn: async (input: { content: string; note_type: string }) => {
      if (!user) throw new Error('Não autenticado');
      const invalid = validateNoteContent(input.content);
      if (invalid) throw new Error(invalid);
      const { error } = await supabase.from('contact_notes').insert({
        contact_id: contactId,
        user_id: user.id,
        content: input.content.trim(),
        note_type: input.note_type,
      });
      if (error) throw error;
    },
    onSuccess: () => { toast.success('Nota salva'); invalidate(); },
    onError,
  });

  const patch = useMutation({
    mutationFn: async (input: { id: string; changes: Partial<Pick<ContactNote, 'is_pinned' | 'is_archived' | 'content'>> }) => {
      const { error } = await supabase.from('contact_notes').update(input.changes).eq('id', input.id);
      if (error) throw error;
    },
    onSuccess: invalidate,
    onError,
  });

  const remove = useMutation({
    mutationFn: async (id: string) => {
      const { error } = await supabase.from('contact_notes').delete().eq('id', id);
      if (error) throw error;
    },
    onSuccess: () => { toast.success('Nota removida'); invalidate(); },
    onError,
  });

  return { create, patch, remove };
}
