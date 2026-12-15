// Busca e mescla as fontes de auditoria do AdminAuditTrail.
//
// audit_log é a fonte genérica (trigger). sync_log guarda as sincronizações
// externas. contact_relatives_audit, contact_cadence_audit e interactions_audit
// são tabelas de auditoria dedicadas (LGPD), com policy própria só para admin:
// não passam pelo trigger genérico, por isso entram como fontes à parte no
// mesmo shape de AuditEntry.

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

type Filtros = { entityFilter: string; actionFilter: string; periodFilter: string };

export async function fetchAuditEntries({ entityFilter, actionFilter, periodFilter }: Filtros): Promise<AuditEntry[]> {
  // Query regular audit_log
  let auditQuery = supabase
    .from('audit_log')
    .select('id, entity_type, entity_id, action, old_data, new_data, user_id, created_at')
    .order('created_at', { ascending: false })
    .limit(400);

  if (entityFilter !== 'all') auditQuery = auditQuery.eq('entity_type', entityFilter);
  // EXTERNAL_SYNC não vive em audit_log: as sincronizações ficam em sync_log.
  if (actionFilter !== 'all' && actionFilter !== 'EXTERNAL_SYNC') {
    auditQuery = auditQuery.eq('action', actionFilter);
  }
  if (periodFilter !== 'all') {
    const since = subDays(new Date(), Number(periodFilter)).toISOString();
    auditQuery = auditQuery.gte('created_at', since);
  }

  const { data: auditData, error: auditError } = await auditQuery;
  if (auditError) throw auditError;

  const auditEntries = (auditData || []) as AuditEntry[];

  if (actionFilter !== 'all' && actionFilter !== 'EXTERNAL_SYNC') return auditEntries;

  // contact_cadence_audit e interactions_audit são tabelas de auditoria dedicadas
  // (não passam pelo trigger genérico de audit_log), só visíveis ao admin via
  // policy própria — mescladas aqui no mesmo shape de AuditEntry.
  let cadenceQuery = supabase
    .from('contact_cadence_audit')
    .select('id, contact_id, operation, old_data, new_data, user_id, created_at')
    .order('created_at', { ascending: false })
    .limit(400);
  if (periodFilter !== 'all') {
    cadenceQuery = cadenceQuery.gte('created_at', subDays(new Date(), Number(periodFilter)).toISOString());
  }
  const { data: cadenceData } = await cadenceQuery;
  const cadenceEntries: AuditEntry[] = (cadenceData || []).map((row) => ({
    id: `cadence-${row.id}`,
    entity_type: 'contact_cadence_audit',
    entity_id: row.contact_id ?? '',
    action: row.operation,
    old_data: row.old_data as Record<string, unknown> | null,
    new_data: row.new_data as Record<string, unknown> | null,
    user_id: row.user_id ?? '',
    created_at: row.created_at ?? '',
  }));

  let interactionsAuditQuery = supabase
    .from('interactions_audit')
    .select('id, contact_id, operation, old_data, new_data, user_id, created_at')
    .order('created_at', { ascending: false })
    .limit(400);
  if (periodFilter !== 'all') {
    interactionsAuditQuery = interactionsAuditQuery.gte('created_at', subDays(new Date(), Number(periodFilter)).toISOString());
  }
  const { data: interactionsAuditData } = await interactionsAuditQuery;
  const interactionsAuditEntries: AuditEntry[] = (interactionsAuditData || []).map((row) => ({
    id: `interactions-audit-${row.id}`,
    entity_type: 'interactions_audit',
    entity_id: row.contact_id ?? '',
    action: row.operation,
    old_data: row.old_data as Record<string, unknown> | null,
    new_data: row.new_data as Record<string, unknown> | null,
    user_id: row.user_id ?? '',
    created_at: row.created_at ?? '',
  }));

  // Sincronizações externas vêm de sync_log, mapeadas para o mesmo formato.
  let syncQuery = supabase
    .from('sync_log')
    .select('id, sync_type, direction, entity_id, status, error_message, records_processed, records_created, records_updated, records_failed, created_at')
    .order('created_at', { ascending: false })
    .limit(400);
  if (periodFilter !== 'all') {
    syncQuery = syncQuery.gte('created_at', subDays(new Date(), Number(periodFilter)).toISOString());
  }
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
}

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
