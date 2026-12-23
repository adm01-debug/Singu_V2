import { fetchAPI } from "../_shared/fetch-utils.ts";

type Ctx = {
  req: Request;
  isSvc: boolean;
  userId: string;
  jsonOk: (data: unknown, req: Request) => Response;
  jsonError: (message: string, status: number, req: Request) => Response;
  hasAdminRole: (userId: string) => Promise<boolean>;
};

/**
 * Operacoes de introspeccao do banco externo (whoami, list_tables, schema).
 * Extraidas de index.ts para la manter abaixo do limite de 400 linhas.
 * Devolve undefined quando a operacao nao e desta familia, ou a Response.
 */
export async function handleIntrospectionOperation(operation: string, ctx: Ctx): Promise<Response | undefined> {
  // ─── WHOAMI (debug — exposes only the external DB host, never keys) ───
  if (operation === 'whoami') {
    if (!ctx.isSvc) return ctx.jsonError('Service role required', 403, ctx.req);
    const extUrl = Deno.env.get('EXTERNAL_SUPABASE_URL') || '';
    let host = '';
    let ref = '';
    try {
      const u = new URL(extUrl);
      host = u.host;
      ref = u.host.split('.')[0] || '';
    } catch {
      host = 'INVALID_URL';
    }
    const hasKey = !!Deno.env.get('EXTERNAL_SUPABASE_SERVICE_ROLE_KEY');
    return ctx.jsonOk({ host, ref, hasServiceRoleKey: hasKey }, ctx.req);
  }

  // ─── LIST TABLES (schema discovery) ───
  if (operation === 'list_tables') {
    if (!ctx.isSvc) return ctx.jsonError('Service role required', 403, ctx.req);
    const extUrl = Deno.env.get('EXTERNAL_SUPABASE_URL')!;
    const extKey = Deno.env.get('EXTERNAL_SUPABASE_SERVICE_ROLE_KEY')!;
    const resp = await fetchAPI(`${extUrl}/rest/v1/`, {
      headers: { 'apikey': extKey, 'Authorization': `Bearer ${extKey}` }
    });
    const swagger = await resp.json();
    const tableNames = swagger?.definitions
      ? Object.keys(swagger.definitions)
      : swagger?.paths
        ? Object.keys(swagger.paths).map((p: string) => p.replace('/', ''))
        : [];
    return ctx.jsonOk({ tables: tableNames }, ctx.req);
  }

  // ─── FULL SCHEMA INTROSPECTION ───
  if (operation === 'schema') {
    if (!ctx.isSvc && !await ctx.hasAdminRole(ctx.userId)) {
      return ctx.jsonError('Admin role required', 403, ctx.req);
    }
    const extUrl = Deno.env.get('EXTERNAL_SUPABASE_URL')!;
    const extKey = Deno.env.get('EXTERNAL_SUPABASE_SERVICE_ROLE_KEY')!;
    const resp = await fetchAPI(`${extUrl}/rest/v1/`, {
      headers: { 'apikey': extKey, 'Authorization': `Bearer ${extKey}` }
    });
    const swagger = await resp.json();

    const tables: Record<string, { columns: { name: string; type: string; format: string; required: boolean; description?: string }[] }> = {};

    if (swagger?.definitions) {
      for (const [tableName, def] of Object.entries(swagger.definitions)) {
        const d = def as Record<string, unknown>;
        const props = (d.properties || {}) as Record<string, Record<string, unknown>>;
        const required = (d.required || []) as string[];
        const columns = Object.entries(props).map(([colName, colDef]) => ({
          name: colName,
          type: (colDef.type as string) || (colDef.anyOf ? 'nullable' : 'unknown'),
          format: (colDef.format as string) || '',
          required: required.includes(colName),
          ...(colDef.description ? { description: colDef.description as string } : {}),
          ...(colDef.default !== undefined ? { default: colDef.default } : {}),
          ...(colDef.maxLength ? { maxLength: colDef.maxLength } : {}),
          ...(colDef.enum ? { enum: colDef.enum } : {}),
        }));
        tables[tableName] = { columns };
      }
    }

    let functions: string[] = [];
    try {
      const rpcResp = await fetchAPI(`${extUrl}/rest/v1/rpc/`, {
        headers: { 'apikey': extKey, 'Authorization': `Bearer ${extKey}` }
      });
      if (rpcResp.ok) {
        const rpcData = await rpcResp.json();
        functions = Array.isArray(rpcData) ? rpcData : Object.keys(rpcData || {});
      }
    } catch { /* ignore */ }

    return ctx.jsonOk({ tableCount: Object.keys(tables).length, tables, functions }, ctx.req);
  }

  return undefined;
}
