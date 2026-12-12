/**
 * Hook utilitário para o "Desfazer" do toast destrutivo.
 *
 * Empresas e contatos são excluídos por soft delete (deleted_at), então o
 * snapshot continua no banco: reinseri-lo bateria na chave primária e ainda
 * perderia os vínculos. O undo dessas duas tabelas restaura o próprio registro
 * pelas RPCs de restore (restore_company devolve contatos/clientes em cascata).
 *
 * Tasks seguem o caminho antigo: re-inserir o snapshot completo via
 * insertExternalData.
 */
import { useCallback } from 'react';
import { useQueryClient } from '@tanstack/react-query';
import { insertExternalData } from '@/lib/externalData';
import { supabase } from '@/integrations/supabase/client';
import { logger } from '@/lib/logger';
import { toast } from 'sonner';

type ExternalTable = 'contacts' | 'companies' | 'tasks';

async function restoreSoftDeleted(table: 'contacts' | 'companies', id: string): Promise<void> {
  const { data, error } = table === 'companies'
    ? await supabase.rpc('restore_company', { p_company_id: id })
    : await supabase.rpc('restore_contact', { p_contact_id: id });
  if (error) throw error;
  if ((data as { success?: boolean } | null)?.success !== true) {
    throw new Error('Restauração sem confirmação do banco.');
  }
}

export function useRestoreEntity() {
  const qc = useQueryClient();

  const restore = useCallback(async (
    table: ExternalTable,
    snapshot: Record<string, unknown>,
    invalidateKeys: readonly unknown[][] = [[table]],
  ) => {
    try {
      const id = snapshot.id;
      if (typeof id !== 'string' || !id) throw new Error('Snapshot sem id para restauração.');

      if (table === 'companies' || table === 'contacts') {
        await restoreSoftDeleted(table, id);
      } else {
        const clean: Record<string, unknown> = {};
        for (const [k, v] of Object.entries(snapshot)) {
          if (v === undefined) continue;
          clean[k] = v;
        }
        const { data, error } = await insertExternalData<Record<string, unknown>>(table, clean);
        if (error) throw error;
        if (!data || data.id !== id || (snapshot.user_id !== undefined && data.user_id !== snapshot.user_id) || data.deleted_at != null) {
          throw new Error('Restauração sem confirmação de um registro ativo correspondente.');
        }
      }

      if (table === 'contacts' && typeof snapshot.user_id === 'string') {
        const queryKey = ['contact', snapshot.user_id, id];
        await qc.cancelQueries({ queryKey, exact: true });
        await qc.invalidateQueries({ queryKey, exact: true });
      }
      for (const key of invalidateKeys) {
        await qc.cancelQueries({ queryKey: key });
        await qc.invalidateQueries({ queryKey: key });
      }
      toast.success('Restaurado com sucesso');
      return true;
    } catch (err) {
      logger.error(`[useRestoreEntity] Failed to restore ${table}:`, err);
      toast.error('Não foi possível confirmar a restauração. Tente novamente.');
      return false;
    }
  }, [qc]);

  return { restore };
}
