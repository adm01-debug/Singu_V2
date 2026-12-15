// Busca e mescla as fontes de auditoria do AdminAuditTrail.
//
// audit_log e a fonte generica (trigger generico). sync_log guarda as
// sincronizacoes externas. contact_relatives_audit, contact_cadence_audit e
// interactions_audit sao tabelas de auditoria dedicadas (LGPD), com policy
// propria so para admin: nao passam pelo trigger generico, por isso entram como
// fontes a parte, no mesmo shape de AuditEntry.

import { subDays } from 'date-fns';
import { supabase } from '@/integrations/supabase/client';

export type AuditEntry = {
  id: string;
  entity_type: string;
  entity_id: string;
  action: string;
  old_data: Record<string, unknown> | null;
  new_data: Record<string, unknown> | null;
  user_id: string;
  created_at: string;
};

type LinhaAuditoria = {
  id: number | string;
  old_data: unknown;
  new_data: unknown;
  user_id: string | null;
  [chave: string]: unknown;
};

/** Mapeia uma tabela de auditoria dedicada para o shape de AuditEntry. */
export function entradasDeAuditoria(
  linhas: LinhaAuditoria[] | null,
  prefixo: string,
  entityType: string,
  campoId: string,
  campoAcao: string,
  campoData: string,
): AuditEntry[] {
  return (linhas || []).map((row) => ({
    id: `${prefixo}-${row.id}`,
    entity_type: entityType,
    entity_id: (row[campoId] as string) ?? '',
    action: row[campoAcao] as string,
    old_data: row.old_data as Record<string, unknown> | null,
    new_data: row.new_data as Record<string, unknown> | null,
    user_id: row.user_id ?? '',
    created_at: (row[campoData] as string) ?? '',
  }));
}

type Filtros = { entityFilter: string; actionFilter: string; periodFilter: string };

export async function fetchAuditEntries({ entityFilter, actionFilter, periodFilter }: Filtros): Promise<AuditEntry[]> {
  const desde = () => subDays(new Date(), Number(periodFilter)).toISOString();

  let auditQuery = supabase
    .from('audit_log')
    .select('id, entity_type, entity_id, action, old_data, new_data, user_id, created_at')
    .order('created_at', { ascending: false })
    .limit(400);

  if (entityFilter !== 'all') auditQuery = auditQuery.eq('entity_type', entityFilter);
  // EXTERNAL_SYNC nao vive em audit_log: as sincronizacoes ficam em sync_log.
  if (actionFilter !== 'all' && actionFilter !== 'EXTERNAL_SYNC') {
    auditQuery = auditQuery.eq('action', actionFilter);
  }
  if (periodFilter !== 'all') auditQuery = auditQuery.gte('created_at', desde());

  const { data: auditData, error: auditError } = await auditQuery;
  if (auditError) throw auditError;

  const auditEntries = (auditData || []) as AuditEntry[];

  if (actionFilter !== 'all' && actionFilter !== 'EXTERNAL_SYNC') return auditEntries;

  let cadenceQuery = supabase
    .from('contact_cadence_audit')
    .select('id, contact_id, operation, old_data, new_data, user_id, created_at')
    .order('created_at', { ascending: false })
    .limit(400);
  if (periodFilter !== 'all') cadenceQuery = cadenceQuery.gte('created_at', desde());
  const { data: cadenceData } = await cadenceQuery;
  const cadenceEntries = entradasDeAuditoria(cadenceData, 'cadence', 'contact_cadence_audit', 'contact_id', 'operation', 'created_at');

  let interactionsAuditQuery = supabase
    .from('interactions_audit')
    .select('id, contact_id, operation, old_data, new_data, user_id, created_at')
    .order('created_at', { ascending: false })
    .limit(400);
  if (periodFilter !== 'all') interactionsAuditQuery = interactionsAuditQuery.gte('created_at', desde());
  const { data: interactionsAuditData } = await interactionsAuditQuery;
  const interactionsAuditEntries = entradasDeAuditoria(interactionsAuditData, 'interactions-audit', 'interactions_audit', 'contact_id', 'operation', 'created_at');

  // Sincronizacoes externas vem de sync_log, mapeadas para o mesmo formato.
  let syncQuery = supabase
    .from('sync_log')
    .select('id, sync_type, direction, entity_id, status, error_message, records_processed, records_created, records_updated, records_failed, created_at')
    .order('created_at', { ascending: false })
    .limit(400);
  if (periodFilter !== 'all') syncQuery = syncQuery.gte('created_at', desde());
  const { data: syncData } = await syncQuery;

  const syncEntries: AuditEntry[] = (syncData || []).map((row) => ({
    id: `sync-${row.id}`,
    entity_type: `sync:${row.sync_type}`,
    entity_id: row.entity_id ?? '',
    action: 'EXTERNAL_SYNC',
    old_data: null,
    new_data: {
      direction: row.direction,
      status: row.status,
      error: row.error_message,
      processados: row.records_processed,
      criados: row.records_created,
      atualizados: row.records_updated,
      falhas: row.records_failed,
    },
    user_id: '',
    created_at: row.created_at ?? '',
  }));

  // contact_relatives_audit: trigger proprio (LGPD - dados de parentes).
  let relativesQuery = supabase
    .from('contact_relatives_audit')
    .select('id, relative_id, change_type, old_data, new_data, user_id, changed_at')
    .order('changed_at', { ascending: false })
    .limit(400);
  if (actionFilter !== 'all' && actionFilter !== 'EXTERNAL_SYNC') {
    relativesQuery = relativesQuery.eq('change_type', actionFilter);
  }
  if (periodFilter !== 'all') relativesQuery = relativesQuery.gte('changed_at', desde());
  const { data: relativesData } = await relativesQuery;
  const relativesEntries = entradasDeAuditoria(relativesData, 'relative', 'contact_relatives', 'relative_id', 'change_type', 'changed_at');

  return [...auditEntries, ...syncEntries, ...relativesEntries, ...cadenceEntries, ...interactionsAuditEntries].sort((a, b) =>
    b.created_at.localeCompare(a.created_at),
  );
}
