import { jsonError, jsonOk } from "../_shared/auth.ts";
import { enforceTenantIdentity, getRelationScope } from "../_shared/tenant-guard.ts";
import { assertVersionMatch } from "../_shared/version-guard.ts";
import { databaseWriteError } from "../_shared/write-error.ts";
import type { tracedLogger } from "../_shared/tracing.ts";
import { getExternalClient, getRelationIdForRecord, hasRelationAccess } from "./database.ts";
import type { AllowedTable } from "./tables.ts";
import { logAudit } from "./audit.ts";

type MutationContext = {
  operation: string; body: Record<string, unknown>; table: AllowedTable;
  client: ReturnType<typeof getExternalClient>; req: Request;
  userId: string; isSvc: boolean; log: ReturnType<typeof tracedLogger>;
};

async function insertRecord(context: MutationContext): Promise<Response> {
  const { body, table, client, req, userId, isSvc } = context;
  const { record } = body;
  if (!record || typeof record !== 'object') return jsonError('Missing or invalid "record" for insert', 400, req);

  // Inject user_id so records are always tenant-scoped (service role bypasses RLS — no need)
  const relationScope = getRelationScope(table);
  if (!isSvc && relationScope) {
    const relationId = (record as Record<string, unknown>)[relationScope.foreignKey];
    if (
      typeof relationId !== 'string' ||
      !await hasRelationAccess(client, relationScope, relationId, userId)
    ) {
      await logAudit(userId, table, 'insert', 'denied', { id: String(relationId) });
      return jsonError('Forbidden', 403, req);
    }
  }
  const safeRecord = isSvc || relationScope
    ? (record as Record<string, unknown>)
    : {
        ...(enforceTenantIdentity(record, userId) as Record<string, unknown>),
        user_id: userId,
      };
  const { data, error } = await client.from(table).insert(safeRecord).select().single();
  if (error) return databaseWriteError(error, req);
  await logAudit(userId, table, 'insert', 'success', { id: (data as { id?: string } | null)?.id ?? null });
  return jsonOk({ data }, req);
}

async function updateRecord(context: MutationContext): Promise<Response> {
  const { body, table, client, req, userId, isSvc } = context;
  const id = body.id;
  const updates = body.updates;
  if (!id || typeof id !== 'string') return jsonError('Missing or invalid "id" for update', 400, req);
  const uuidRegex = /^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$/i;
  if (!uuidRegex.test(id)) return jsonError('Invalid UUID format for "id"', 400, req);
  if (!updates || typeof updates !== 'object') return jsonError('Missing or invalid "updates" for update', 400, req);

  // user_id filter prevents updating another tenant's record (service role bypasses RLS)
  const relationScope = getRelationScope(table);
  let authorizedRelationId: string | null = null;
  if (!isSvc && relationScope) {
    const relationId = await getRelationIdForRecord(client, table, id, relationScope);
    if (
      !relationId ||
      !await hasRelationAccess(client, relationScope, relationId, userId)
    ) {
      await logAudit(userId, table, 'update', 'denied', { id, reason: 'no_relation_access' });
      return jsonError('Forbidden', 403, req);
    }
    const requestedRelationId = (updates as Record<string, unknown>)[relationScope.foreignKey];
    if (requestedRelationId !== undefined && requestedRelationId !== relationId) {
      await logAudit(userId, table, 'update', 'denied', { id, reason: 'relation_change_blocked' });
      return jsonError(`${relationScope.foreignKey} cannot be changed`, 400, req);
    }
    authorizedRelationId = relationId;
  }
  const safeUpdates = (
    isSvc || relationScope ? updates : enforceTenantIdentity(updates, userId)
  ) as Record<string, unknown>;
  let q = client.from(table).update(safeUpdates).eq('id', id);
  if (!isSvc && !relationScope) q = q.eq('user_id', userId);
  if (relationScope && authorizedRelationId) {
    q = q.eq(relationScope.foreignKey, authorizedRelationId);
  }
  const { data, error } = await q.select().single();
  if (error) return databaseWriteError(error, req);
  await logAudit(userId, table, 'update', 'success', { id, updated: (data as { id?: string } | null)?.id ?? null });
  return jsonOk({ data }, req);
}

async function updateRecordWithVersion(context: MutationContext): Promise<Response> {
  const { body, table, client, req, userId, isSvc, log } = context;
  const id = typeof body.id === 'string' ? body.id : undefined;
  const version = typeof body.version === 'number' ? body.version : undefined;
  const updates = body.updates;
  const uuidRegex = /^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$/i;
  if (!id || !uuidRegex.test(id)) return jsonError('Invalid "id" for update_with_version', 400, req);
  if (version === undefined || !Number.isFinite(version)) return jsonError('Missing or invalid "version" (number) for update_with_version', 400, req);
  if (!updates || typeof updates !== 'object') return jsonError('Missing or invalid "updates" for update_with_version', 400, req);

  // Conditional update: only succeeds if version matches AND record belongs to this user.
  // O trigger incrementa version; o guard do banco serializa as relações com o pai.
  const relationScope = getRelationScope(table);
  let authorizedRelationId: string | null = null;
  if (!isSvc && relationScope) {
    const relationId = await getRelationIdForRecord(client, table, id, relationScope);
    if (
      !relationId ||
      !await hasRelationAccess(client, relationScope, relationId, userId)
    ) {
      await logAudit(userId, table, 'update', 'denied', { id, version, reason: 'no_relation_access' });
      return jsonError('Forbidden', 403, req);
    }
    const requestedRelationId = (updates as Record<string, unknown>)[relationScope.foreignKey];
    if (requestedRelationId !== undefined && requestedRelationId !== relationId) {
      await logAudit(userId, table, 'update', 'denied', { id, version, reason: 'relation_change_blocked' });
      return jsonError(`${relationScope.foreignKey} cannot be changed`, 400, req);
    }
    authorizedRelationId = relationId;
  }
  const safeUpdates = (
    isSvc || relationScope ? updates : enforceTenantIdentity(updates, userId)
  ) as Record<string, unknown>;
  let q = client.from(table).update(safeUpdates).eq('id', id).eq('version', version);
  if (!isSvc && !relationScope) q = q.eq('user_id', userId);
  if (relationScope && authorizedRelationId) {
    q = q.eq(relationScope.foreignKey, authorizedRelationId);
  }
  const { data, error } = await q.select();

  if (error) return databaseWriteError(error, req);

  const rows = Array.isArray(data) ? data : [];
  const conflict = assertVersionMatch(rows, { entity: table, id, attemptedVersion: version, req });
  if (conflict) {
    log.warn("concurrent_edit_detected", { table, id, attemptedVersion: version });
    await logAudit(userId, table, 'update', 'denied', { id, version, reason: 'concurrent_edit' });
    return conflict;
  }
  await logAudit(userId, table, 'update', 'success', { id, version });
  return jsonOk({ data: rows[0] }, req);
}

/**
 * VEND-211: tabelas com lixeira (deleted_at). Excluir de verdade aqui apagava em
 * cascata os deals/tasks da empresa (FK ON DELETE CASCADE) e deixava contatos,
 * interações e demais vínculos com o pai nulo (ON DELETE SET NULL). O "Desfazer"
 * dos toasts reinseria só a entidade, então a exclusão pela UI era irreversível
 * na prática. Para essas duas tabelas o delete passa a ser soft delete: o registro
 * continua recuperável em /empresas-excluidas (restore_company) e pelo undo.
 */
const SOFT_DELETE_TABLES = new Set(['companies', 'contacts']);

async function softDeleteRecord(context: MutationContext, id: string): Promise<Response | null> {
  const { table, client, req, userId, isSvc } = context;
  let q = client.from(table).update({ deleted_at: new Date().toISOString() }).eq('id', id).is('deleted_at', null);
  if (!isSvc) q = q.eq('user_id', userId);
  const { data, error } = await (isSvc ? q : q.select('id'));
  if (error) return databaseWriteError(error, req);
  if (!isSvc && (!Array.isArray(data) || data.length === 0)) {
    await logAudit(userId, table, 'delete', 'denied', { id, reason: 'record_not_found' });
    return jsonError('Forbidden', 403, req);
  }
  // Mesmo efeito do soft_delete_company do banco: contatos e clientes acompanham a empresa.
  if (table === 'companies') {
    await client.from('contacts').update({ deleted_at: new Date().toISOString() }).eq('company_id', id).is('deleted_at', null);
    await client.from('customers').update({ deleted_at: new Date().toISOString() }).eq('company_id', id).is('deleted_at', null);
  }
  await logAudit(userId, table, 'delete', 'success', { id, mode: 'soft_delete' });
  return jsonOk({ success: true, soft_deleted: true }, req);
}

async function deleteRecord(context: MutationContext): Promise<Response> {
  const { body, table, client, req, userId, isSvc } = context;
  const id = body.id;
  if (!id || typeof id !== 'string') return jsonError('Missing or invalid "id" for delete', 400, req);
  const uuidRegex = /^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$/i;
  if (!uuidRegex.test(id as string)) return jsonError('Invalid UUID format for "id"', 400, req);
  if (SOFT_DELETE_TABLES.has(table)) {
    const soft = await softDeleteRecord(context, id);
    if (soft) return soft;
  }

  // user_id filter prevents deleting another tenant's record (service role bypasses RLS)
  const relationScope = getRelationScope(table);
  let authorizedRelationId: string | null = null;
  if (!isSvc && relationScope) {
    const relationId = await getRelationIdForRecord(client, table, id, relationScope);
    if (
      !relationId ||
      !await hasRelationAccess(client, relationScope, relationId, userId)
    ) {
      await logAudit(userId, table, 'delete', 'denied', { id, reason: 'no_relation_access' });
      return jsonError('Forbidden', 403, req);
    }
    authorizedRelationId = relationId;
  }
  let q = client.from(table).delete().eq('id', id);
  if (!isSvc && !relationScope) q = q.eq('user_id', userId);
  if (relationScope && authorizedRelationId) {
    q = q.eq(relationScope.foreignKey, authorizedRelationId);
  }
  const { data, error } = await (isSvc ? q : q.select('id'));
  if (error) return databaseWriteError(error, req);
  if (!isSvc && (!Array.isArray(data) || data.length === 0)) {
    await logAudit(userId, table, 'delete', 'denied', { id, reason: 'record_not_found' });
    return jsonError('Forbidden', 403, req);
  }
  await logAudit(userId, table, 'delete', 'success', { id });
  return jsonOk({ success: true }, req);
}

export async function handleMutation(context: MutationContext): Promise<Response> {
  const { operation, req } = context;
  if (operation === 'insert') return insertRecord(context);
  if (operation === 'update') return updateRecord(context);
  if (operation === 'update_with_version') return updateRecordWithVersion(context);
  if (operation === 'delete') return deleteRecord(context);
  return jsonError(`Unknown action: ${operation}`, 400, req);
}
