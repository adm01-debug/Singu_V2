/**
 * Hook utilitário para restaurar entidades excluídas via Undo do toast destrutivo.
 * contacts e companies são excluídos de forma lógica (`deleted_at`): o Desfazer
 * limpa a marca, preservando filhos (telefones, endereços, históricos).
 * Empresa usa a RPC restore_company porque só ela devolve os contatos e clientes
 * que a exclusão levou junto. tasks continuam sendo reinseridas pelo snapshot.
 *
 * Contato limpa a marca por updateExternalData (caminho histórico, que devolve a
 * linha gravada para a confirmação de identidade). A RPC restore_contact entra
 * como fallback: quando a policy de UPDATE esconde a linha, o update volta vazio
 * e a RPC SECURITY DEFINER resolve o caso.
 */
import { useCallback } from 'react';
import { useQueryClient } from '@tanstack/react-query';
import { insertExternalData, updateExternalData } from '@/lib/externalData';
import { supabase } from '@/integrations/supabase/client';
import { logger } from '@/lib/logger';
import { toast } from 'sonner';

type ExternalTable = 'contacts' | 'companies' | 'tasks';

const LOCAL_ONLY_BY_TABLE: Record<ExternalTable, Set<string>> = {
  contacts: new Set(['full_name', 'tags', 'interests', 'twitter', 'avatar_url', 'email', 'phone', 'whatsapp', 'linkedin', 'instagram', 'role_title']),
  companies: new Set(['name', 'industry', 'tags', 'notes', 'phone', 'email', 'address', 'city', 'state', 'instagram', 'linkedin', 'facebook', 'youtube', 'twitter', 'tiktok', 'merge_notes']),
  tasks: new Set([]),
};

const SOFT_DELETE_TABLES = new Set<ExternalTable>(['contacts', 'companies']);

async function restaurarEmpresa(id: string): Promise<void> {
  const { data, error } = await supabase.rpc('restore_company', { p_company_id: id });
  if (error) throw error;
  if ((data as { success?: boolean } | null)?.success !== true) {
    throw new Error('Restauração da empresa sem confirmação do banco.');
  }
}

async function restaurarContato(id: string): Promise<boolean> {
  const { data, error } = await supabase.rpc('restore_contact', { p_contact_id: id });
  if (error) throw error;
  return (data as { success?: boolean } | null)?.success === true;
}

function limparSnapshot(table: ExternalTable, snapshot: Record<string, unknown>): Record<string, unknown> {
  const localOnly = LOCAL_ONLY_BY_TABLE[table];
  const clean: Record<string, unknown> = {};
  for (const [k, v] of Object.entries(snapshot)) {
    if (localOnly.has(k)) continue;
    if (v === undefined) continue;
    clean[k] = v;
  }
  return clean;
}

export function useRestoreEntity() {
  const qc = useQueryClient();

  const restore = useCallback(async (
    table: ExternalTable,
    snapshot: Record<string, unknown>,
    invalidateKeys: readonly unknown[][] = [[table]],
  ) => {
    try {
      if (typeof snapshot.id !== 'string' || !snapshot.id) {
        throw new Error('Snapshot sem id: não é possível restaurar.');
      }
      let data: Record<string, unknown> | null = null;
      if (table === 'companies') {
        await restaurarEmpresa(snapshot.id);
      } else if (SOFT_DELETE_TABLES.has(table)) {
        const resposta = await updateExternalData<Record<string, unknown>>(table, snapshot.id, { deleted_at: null, deleted_by: null });
        data = resposta.data;
        // A policy de UPDATE pode esconder a linha: o PostgREST devolve erro de
        // permissão (nunca linha vazia nesse caso). Aí a RPC SECURITY DEFINER resolve.
        if (resposta.error && table === 'contacts' && await restaurarContato(snapshot.id)) {
          data = { ...snapshot, deleted_at: null };
        } else if (resposta.error) {
          throw resposta.error;
        }
      } else {
        const resposta = await insertExternalData<Record<string, unknown>>(table, limparSnapshot(table, snapshot));
        if (resposta.error) throw resposta.error;
        data = resposta.data;
      }
      // A empresa é confirmada pelo retorno da RPC (success:true); as demais
      // tabelas voltam como linha gravada e precisam bater com o snapshot.
      if (table !== 'companies' && (!data || data.id !== snapshot.id
        || (snapshot.user_id !== undefined && data.user_id !== snapshot.user_id) || data.deleted_at != null)) {
        throw new Error('Restauração sem confirmação de um registro ativo correspondente.');
      }
      if (table === 'contacts' && data && typeof data.user_id === 'string') {
        const queryKey = ['contact', data.user_id, data.id];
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
