import { useMutation, useQueryClient } from '@tanstack/react-query';
import { insertExternalData, updateExternalData, deleteExternalData } from '@/lib/externalData';
import { toast } from 'sonner';
import { parseApiError } from '@/lib/errorMessages';

/**
 * Generic hook for CRUD on external relational tables (phones, emails, addresses, socials).
 */
export function useExternalRelationalMutations(contactId: string | undefined, table: string, label: string) {
  const queryClient = useQueryClient();

  const invalidate = () => {
    queryClient.invalidateQueries({ queryKey: ['contact-relational-data', contactId] });
  };

  const add = useMutation({
    mutationFn: async (record: Record<string, unknown>) => {
      if (!contactId) throw new Error('Missing contact ID');
      const { error } = await insertExternalData(table, { ...record, contact_id: contactId });
      if (error) throw error;
    },
    onSuccess: () => { toast.success(`${label} adicionado(a)`); invalidate(); },
    onError: (e) => toast.error(`Erro ao adicionar ${label.toLowerCase()}: ${parseApiError(e)}`),
  });

  const update = useMutation({
    mutationFn: async ({ id, ...updates }: { id: string } & Record<string, unknown>) => {
      const { data, error } = await updateExternalData(table, id, updates);
      if (error) throw error;
      if (!data) throw new Error('Alteração não confirmada pelo banco');
    },
    onSuccess: () => { toast.success(`${label} atualizado(a)`); invalidate(); },
    onError: (e) => toast.error(`Erro ao atualizar ${label.toLowerCase()}: ${parseApiError(e)}`),
  });

  const remove = useMutation({
    mutationFn: async (id: string) => {
      const { error } = await deleteExternalData(table, id);
      if (error) throw error;
    },
    onSuccess: () => { toast.success(`${label} removido(a)`); invalidate(); },
    onError: (e) => toast.error(`Erro ao remover ${label.toLowerCase()}: ${parseApiError(e)}`),
  });

  return { add, update, remove };
}
