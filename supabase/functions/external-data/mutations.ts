import { jsonError, jsonOk } from "../_shared/auth.ts";
import { enforceTenantIdentity, getRelationScope, stripTenantIdentity } from "../_shared/tenant-guard.ts";
import { assertVersionMatch } from "../_shared/version-guard.ts";
import { databaseWriteError } from "../_shared/write-error.ts";
import type { tracedLogger } from "../_shared/tracing.ts";
import { checkRelationAccess, getExternalClient, getRelationIdForRecord } from "./database.ts";
import type { AllowedTable } from "./tables.ts";
import { USER_RLS_READ_ONLY_TABLES } from "./tables.ts";
import { logAudit } from "./audit.ts";

/** Tabelas com lixeira: exclusao logica em deleted_at em vez de DELETE fisico. */
const SOFT_DELETE_TABLES = new Set<string>(['contacts']);

/**
 * A checagem de vínculo não pode ser concluída (timeout, conexão, 5xx).
 *
 * Não é falta de permissão: o cliente precisa saber que pode repetir. Antes
 * uma escrita que estourava o statement_timeout em `contacts` era respondida
 * como 403 Forbidden e o sintoma "não grava" chegava ao usuário sem motivo.
 */
function relationUnavailable(req: Request, table: string, operation: string): Response {
  return jsonError(`Não foi possível confirmar o vínculo de ${table} agora (${operation}); tente novamente`, 503, req);
}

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
    const acesso = await checkRelationAccess(client, relationScope, relationId as string | null, userId);
    if (acesso !== 'granted') {
      if (acesso === 'unavailable') return relationUnavailable(req, table, 'insert');
      await logAudit(userId, table, 'insert', 'denied', { id: String(relationId) });
      return jsonError('Forbidden', 403, req);
    }
  }
  // Tabela filha: o vínculo com o pai já foi checado, mas o dono do registro
  // também é decidido no servidor (A-014) — `created_by`/`user_id` vindos do
  // cliente viram o próprio usuário autenticado.
  const safeRecord = isSvc
    ? (record as Record<string, unknown>)
    : relationScope
      ? (enforceTenantIdentity(record, userId) as Record<string, unknown>)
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
    const acesso = await checkRelationAccess(client, relationScope, relationId, userId);
    if (acesso !== 'granted') {
      if (acesso === 'unavailable') return relationUnavailable(req, table, 'update');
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
  // Ficha de empresa: linhas herdadas têm `user_id` nulo e o admin precisa editar
  // qualquer uma; a policy FOR ALL decide. Injetar/filtrar user_id aqui reescreveria
  // o dono da linha e esconderia as 53 mil linhas herdadas.
  const rlsDecide = USER_RLS_READ_ONLY_TABLES.has(table);
  // A-014: dono do registro não é campo de tela. Nos ramos em que o payload
  // passava direto, um update conseguia trocar `user_id`/`owner_id`/`created_by`
  // de um registro acessível. Fora do service role a chave é descartada, então
  // a linha mantém o dono atual (inclusive as herdadas, com dono nulo).
  const safeUpdates = (
    isSvc
      ? updates
      : relationScope || rlsDecide
        ? stripTenantIdentity(updates as Record<string, unknown>)
        : enforceTenantIdentity(updates, userId)
  ) as Record<string, unknown>;
  if (!isSvc && Object.keys(safeUpdates).length === 0) {
    await logAudit(userId, table, 'update', 'denied', { id, reason: 'only_tenant_fields' });
    return jsonError('Nenhum campo editável no update', 400, req);
  }
  let q = client.from(table).update(safeUpdates).eq('id', id);
  if (!isSvc && !relationScope && !rlsDecide) q = q.eq('user_id', userId);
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
    const acesso = await checkRelationAccess(client, relationScope, relationId, userId);
    if (acesso !== 'granted') {
      if (acesso === 'unavailable') return relationUnavailable(req, table, 'update');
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
  const rlsDecide = USER_RLS_READ_ONLY_TABLES.has(table);
  const safeUpdates = (
    isSvc
      ? updates
      : relationScope || rlsDecide
        ? stripTenantIdentity(updates as Record<string, unknown>)
        : enforceTenantIdentity(updates, userId)
  ) as Record<string, unknown>;
  if (!isSvc && Object.keys(safeUpdates).length === 0) {
    await logAudit(userId, table, 'update', 'denied', { id, version, reason: 'only_tenant_fields' });
    return jsonError('Nenhum campo editável no update', 400, req);
  }
  let q = client.from(table).update(safeUpdates).eq('id', id).eq('version', version);
  if (!isSvc && !relationScope && !rlsDecide) q = q.eq('user_id', userId);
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

async function deleteRecord(context: MutationContext): Promise<Response> {
  const { body, table, client, req, userId, isSvc } = context;
  const id = body.id;
  if (!id || typeof id !== 'string') return jsonError('Missing or invalid "id" for delete', 400, req);
  const uuidRegex = /^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$/i;
  if (!uuidRegex.test(id as string)) return jsonError('Invalid UUID format for "id"', 400, req);

  // user_id filter prevents deleting another tenant's record (service role bypasses RLS)
  const relationScope = getRelationScope(table);
  let authorizedRelationId: string | null = null;
  if (!isSvc && relationScope) {
    const relationId = await getRelationIdForRecord(client, table, id, relationScope);
    const acesso = await checkRelationAccess(client, relationScope, relationId, userId);
    if (acesso !== 'granted') {
      if (acesso === 'unavailable') return relationUnavailable(req, table, 'delete');
      await logAudit(userId, table, 'delete', 'denied', { id, reason: 'no_relation_access' });
      return jsonError('Forbidden', 403, req);
    }
    authorizedRelationId = relationId;
  }
  // Empresa excluída precisa levar contatos e clientes junto (o
  // soft_delete_company do banco faz a cascata). Um PATCH direto na linha
  // deixaria contatos ativos apontando para empresa inexistente.
  if (table === 'companies') {
    const { data, error } = await client.rpc('soft_delete_company', { p_company_id: id });
    if (error) return databaseWriteError(error, req);
    if ((data as { success?: boolean } | null)?.success !== true) {
      await logAudit(userId, table, 'delete', 'denied', { id, reason: 'soft_delete_company_recusou' });
      return jsonError('Forbidden', 403, req);
    }
    await logAudit(userId, table, 'delete', 'success', { id, soft_delete: true, via: 'soft_delete_company' });
    return jsonOk({ success: true, soft_deleted: true }, req);
  }
  // Ficha de contato/empresa tem filhos em CASCADE (contatos, telefones,
  // enderecos, historicos): DELETE fisico apagava tudo e o Desfazer do toast
  // so reinseria a linha principal. deleted_at ja existe nas duas tabelas e
  // as listagens filtram deleted_at IS NULL, entao a exclusao vira logica.
  const softDelete = SOFT_DELETE_TABLES.has(table);
  const mutation = softDelete
    ? client.from(table).update({ deleted_at: new Date().toISOString(), deleted_by: userId })
    : client.from(table).delete();
  let q = mutation.eq('id', id);
  if (!isSvc && !relationScope && !USER_RLS_READ_ONLY_TABLES.has(table)) q = q.eq('user_id', userId);
  if (relationScope && authorizedRelationId) {
    q = q.eq(relationScope.foreignKey, authorizedRelationId);
  }
  const { data, error } = await (isSvc ? q : q.select('id'));
  if (error) return databaseWriteError(error, req);
  if (!isSvc && (!Array.isArray(data) || data.length === 0)) {
    await logAudit(userId, table, 'delete', 'denied', { id, reason: 'record_not_found' });
    return jsonError('Forbidden', 403, req);
  }
  await logAudit(userId, table, 'delete', 'success', { id, soft_delete: softDelete });
  return jsonOk({ success: true, soft_deleted: softDelete }, req);
}

export async function handleMutation(context: MutationContext): Promise<Response> {
  const { operation, req } = context;
  if (operation === 'insert') return insertRecord(context);
  if (operation === 'update') return updateRecord(context);
  if (operation === 'update_with_version') return updateRecordWithVersion(context);
  if (operation === 'delete') return deleteRecord(context);
  return jsonError(`Unknown action: ${operation}`, 400, req);
}
