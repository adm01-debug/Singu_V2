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

type Filtros = {
  entityFilter: string;
  actionFilter: string;
  periodFilter: string;
  /** Termo buscado em old_data/new_data — filtrado no servidor (FNC-012). */
  termo?: string;
};

/** Tamanho maximo de uma lista `in` por request (o PostgREST corta URLs longas). */
export const LOTE_IDS = 40;

/**
 * Carrega as linhas de `audit_log` cujas chaves JSON contenham o termo.
 * A busca roda no servidor: antes o painel baixava 400 linhas e procurava no
 * navegador, entao um registro antigo simplesmente nao aparecia (FNC-012).
 */
export async function buscarIdsPorTexto(q: string, desdePeriodo: string | null): Promise<Set<string>> {
  const ids = new Set<string>();
  const campos = ['old_data', 'new_data'] as const;
  for (const campo of campos) {
    let consulta = supabase
      .from('audit_log')
      .select('id')
      .ilike(campo, `%${q}%`)
      .order('created_at', { ascending: false })
      .limit(1000);
    if (desdePeriodo) consulta = consulta.gte('created_at', desdePeriodo);
    const { data, error } = await consulta;
    if (error) throw error;
    for (const row of data ?? []) ids.add(String((row as { id: string }).id));
  }
  return ids;
}

/** Busca ids de chave primaria em blocos para nao estourar a URL do PostgREST. */
export async function carregarPorIds(
  tabela: 'audit_log' | 'contact_relatives_audit',
  coluna: string,
  ids: string[],
  colunaTempo: string,
  desdePeriodo: string | null,
): Promise<Array<Record<string, unknown>>> {
  const unicos = [...new Set(ids)];
  const linhas: Array<Record<string, unknown>> = [];
  for (let i = 0; i < unicos.length; i += LOTE_IDS) {
    let consulta = supabase
      .from(tabela)
      .select(coluna)
      .in('id', unicos.slice(i, i + LOTE_IDS))
      .order(colunaTempo, { ascending: false });
    if (desdePeriodo) consulta = consulta.gte(colunaTempo, desdePeriodo);
    const { data, error } = await consulta;
    if (error) throw error;
    // O builder do PostgREST nao garante a ordem depois do `in`, entao filtra-se aqui.
    const idsDoLote = new Set(unicos.slice(i, i + LOTE_IDS));
    for (const linha of (data ?? []) as unknown as Array<Record<string, unknown>>) {
      if (idsDoLote.has(String(linha.id))) linhas.push(linha);
    }
  }
  return linhas;
}

function toAuditEntries(
  prefix: string,
  rows: Array<{ id: string; contact_id: string | null; operation: string; old_data: unknown; new_data: unknown; user_id: string | null; created_at: string | null }> | null,
  entityType: string,
): AuditEntry[] {
  return (rows || []).map((row) => ({
    id: `${prefix}-${row.id}`,
    entity_type: entityType,
    entity_id: row.contact_id ?? '',
    action: row.operation,
    old_data: row.old_data as Record<string, unknown> | null,
    new_data: row.new_data as Record<string, unknown> | null,
    user_id: row.user_id ?? '',
    created_at: row.created_at ?? '',
  }));
}

// Mescla as fontes de auditoria que nao passam pelo trigger generico de audit_log:
// contact_cadence_audit e interactions_audit (policies proprias de admin),
// sync_log (sincronizacoes externas) e contact_relatives_audit (LGPD).
export async function carregarEntradasAuditoria({ entityFilter, actionFilter, periodFilter, termo }: Filtros): Promise<AuditEntry[]> {
  const termoBusca = termo?.trim() ? termo.trim() : null;
  const desdePeriodoFiltro = periodFilter !== 'all'
    ? subDays(new Date(), Number(periodFilter)).toISOString()
    : null;
  // Query regular audit_log
  const colunasAudit = 'id, entity_type, entity_id, action, old_data, new_data, user_id, created_at';
  const consultaAuditPorIds = async (ids: string[]): Promise<AuditEntry[]> => {
    const linhas = await carregarPorIds('audit_log', colunasAudit, ids, 'created_at', desdePeriodoFiltro);
    return linhas.filter((r) => {
      if (entityFilter !== 'all' && r.entity_type !== entityFilter) return false;
      if (actionFilter !== 'all' && actionFilter !== 'EXTERNAL_SYNC' && r.action !== actionFilter) return false;
      return true;
    }) as unknown as AuditEntry[];
  };

  let auditQuery = supabase
    .from('audit_log')
    .select(colunasAudit)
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

  // Com termo de busca o servidor devolve tudo que casa, e a pagina mostra o
  // resultado completo em vez do recorte dos 400 registros mais recentes.
  let auditEntries: AuditEntry[];
  if (termoBusca) {
    const ids = await buscarIdsPorTexto(termoBusca, desdePeriodoFiltro);
    auditEntries = ids.size > 0 ? await consultaAuditPorIds([...ids]) : [];
  } else {
    const { data: auditData, error: auditError } = await auditQuery;
    if (auditError) throw auditError;
    auditEntries = (auditData || []) as AuditEntry[];
  }

  if (actionFilter !== 'all' && actionFilter !== 'EXTERNAL_SYNC') return auditEntries;

  // contact_cadence_audit e interactions_audit são tabelas de auditoria dedicadas
  // (não passam pelo trigger genérico de audit_log), só visíveis ao admin via
  // policy própria — mescladas aqui no mesmo shape de AuditEntry.
  const desdePeriodo = periodFilter !== 'all'
    ? subDays(new Date(), Number(periodFilter)).toISOString()
    : null;
  const consultaAuditoria = async (tabela: 'contact_cadence_audit' | 'interactions_audit') => {
    let q = supabase
      .from(tabela)
      .select('id, contact_id, operation, old_data, new_data, user_id, created_at')
      .order('created_at', { ascending: false })
      .limit(400);
    if (desdePeriodo) q = q.gte('created_at', desdePeriodo);
    return (await q).data;
  };

  const cadenceEntries = toAuditEntries('cadence', await consultaAuditoria('contact_cadence_audit'), 'contact_cadence_audit');
  const interactionsAuditEntries = toAuditEntries('interactions-audit', await consultaAuditoria('interactions_audit'), 'interactions_audit');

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
    },
    user_id: '',
    created_at: row.created_at ?? '',
  }));

  // contact_relatives_audit: trigger próprio (LGPD — dados de parentes). Visível para
  // admin via policy dedicada; não vive em audit_log, por isso entra como fonte à parte.
  const relativesQueryBuilder = () => supabase
    .from('contact_relatives_audit')
    .select('id, relative_id, change_type, old_data, new_data, user_id, changed_at')
    .order('changed_at', { ascending: false });
  let relativesQuery = relativesQueryBuilder().limit(400);
  if (actionFilter !== 'all' && actionFilter !== 'EXTERNAL_SYNC') {
    relativesQuery = relativesQuery.eq('change_type', actionFilter);
  }
  if (periodFilter !== 'all') {
    relativesQuery = relativesQuery.gte('changed_at', subDays(new Date(), Number(periodFilter)).toISOString());
  }
  type LinhaRelatives = {
    id: string;
    relative_id: string | null;
    change_type: string;
    old_data: unknown;
    new_data: unknown;
    user_id: string | null;
    changed_at: string | null;
  };
  let relativesData: LinhaRelatives[] = [];
  if (termoBusca) {
    const campos = ['old_data', 'new_data'] as const;
    const idsRelatives = new Set<string>();
    for (const campo of campos) {
      let q = relativesQueryBuilder().select('id').ilike(campo, `%${termoBusca}%`).limit(1000);
      if (periodFilter !== 'all') {
        q = q.gte('changed_at', subDays(new Date(), Number(periodFilter)).toISOString());
      }
      const { data } = await q;
      for (const row of data ?? []) idsRelatives.add(String((row as { id: string }).id));
    }
    relativesData = (await carregarPorIds(
      'contact_relatives_audit',
      'id, relative_id, change_type, old_data, new_data, user_id, changed_at',
      [...idsRelatives],
      'changed_at',
      desdePeriodoFiltro,
    )) as unknown as LinhaRelatives[];
    if (actionFilter !== 'all' && actionFilter !== 'EXTERNAL_SYNC') {
      relativesData = relativesData.filter((r) => r.change_type === actionFilter);
    }
  } else {
    const { data } = await relativesQuery;
    relativesData = data ?? [];
  }

  const relativesEntries: AuditEntry[] = relativesData.map((row) => ({

    id: `relative-${row.id}`,
    entity_type: 'contact_relatives',
    entity_id: row.relative_id ?? '',
    action: row.change_type,
    old_data: row.old_data as Record<string, unknown> | null,
    new_data: row.new_data as Record<string, unknown> | null,
    user_id: row.user_id ?? '',
    created_at: row.changed_at ?? '',
  }));

  return [...auditEntries, ...cadenceEntries, ...interactionsAuditEntries, ...syncEntries, ...relativesEntries].sort((a, b) =>
    b.created_at.localeCompare(a.created_at),
  );
}
