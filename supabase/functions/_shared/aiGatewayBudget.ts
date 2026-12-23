// Gate de orcamento do AI Gateway (MEM-M05 / IA_I-107).
//
// ai_gateway_metrics registra consumo depois do fato; nada impedia uma funcao de
// gastar sem teto. Este helper consulta public.check_ai_gateway_budget ANTES da
// chamada ao provedor, com dois limites: por funcao (janela deslizante) e por
// usuario/dia (todas as funcoes de IA). Fail-open de proposito: se a checagem nao
// puder ser feita (RPC indisponivel, env ausente, timeout), a chamada segue como
// antes, porque bloquear producao por falha de telemetria e pior do que o gasto
// excedente. O timeout curto (2,5 s) evita que a checagem coma o prazo da edge.

export interface AiBudgetDecision {
  allowed: boolean;
  used: number;
  maxCalls: number | null;
  windowMinutes: number | null;
  userUsed: number;
  maxCallsPerUserDay: number | null;
  blockedBy: 'function' | 'user' | null;
}

const ALLOW: AiBudgetDecision = {
  allowed: true,
  used: 0,
  maxCalls: null,
  windowMinutes: null,
  userUsed: 0,
  maxCallsPerUserDay: null,
  blockedBy: null,
};

const BUDGET_RPC_TIMEOUT_MS = 2_500;
const UUID_RE = /^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$/i;

/** Extrai o id do usuario autenticado do header Authorization (JWT do Supabase).
 *  Devolve null para service_role/anon, token opaco ou payload sem `sub` uuid. */
export function userIdFromAuthHeader(auth: string | null | undefined): string | null {
  if (!auth) return null;
  const prefixo = auth.slice(0, 7).toLowerCase();
  if (prefixo !== 'bearer ') return null;
  const parts = auth.slice(7).trim().split('.');
  if (parts.length !== 3) return null;
  try {
    let b64 = parts[1].replace(/-/g, '+').replace(/_/g, '/');
    while (b64.length % 4) b64 += '=';
    const payload = JSON.parse(atob(b64));
    if (payload?.role === 'service_role' || payload?.role === 'anon') return null;
    return typeof payload?.sub === 'string' && UUID_RE.test(payload.sub) ? payload.sub : null;
  // Token malformado nunca derruba a chamada de IA: apenas fica sem dono.
  // eslint-disable-next-line sonarjs/no-ignored-exceptions
  } catch (_) {
    return null;
  }
}

interface RpcBudgetResult {
  ok: boolean;
  row: Record<string, unknown> | null;
}

async function rpcBudget(
  url: string,
  key: string,
  args: Record<string, unknown>,
): Promise<RpcBudgetResult | null> {
  try {
    const res = await fetch(`${url.replace(/\/$/, '')}/rest/v1/rpc/check_ai_gateway_budget`, {
      method: 'POST',
      headers: {
        'Content-Type': 'application/json',
        apikey: key,
        Authorization: `Bearer ${key}`,
      },
      body: JSON.stringify(args),
      signal: AbortSignal.timeout(BUDGET_RPC_TIMEOUT_MS),
    });
    if (!res.ok) {
      await res.body?.cancel().catch(() => {});
      return { ok: false, row: null };
    }
    const data = await res.json();
    const row = Array.isArray(data) ? data[0] : data;
    return { ok: true, row: row && typeof row === 'object' ? row : null };
  // Rede/timeout: nao da para saber o saldo, entao libera (fail-open).
  // eslint-disable-next-line sonarjs/no-ignored-exceptions
  } catch (_) {
    return null;
  }
}

export async function checkAiGatewayBudget(
  functionName: string,
  userId?: string | null,
): Promise<AiBudgetDecision> {
  const url = Deno.env.get('SUPABASE_URL');
  const key = Deno.env.get('SUPABASE_SERVICE_ROLE_KEY');
  if (!url || !key || !functionName) return ALLOW;
  const user = userId && UUID_RE.test(userId) ? userId : null;
  const args: Record<string, unknown> = { _function_name: functionName };
  if (user) args._user_id = user;

  let result = await rpcBudget(url, key, args);
  // Antes da migration do teto por usuario a RPC so aceita (_function_name);
  // nesse caso mantem o teto por funcao em vez de cair no fail-open.
  if (result && !result.ok && user) {
    result = await rpcBudget(url, key, { _function_name: functionName });
  }
  if (!result || !result.ok || !result.row || typeof result.row.allowed !== 'boolean') return ALLOW;

  const row = result.row;
  const allowed = row.allowed;
  if (typeof allowed !== 'boolean') return ALLOW;
  const numberOrNull = (value: unknown): number | null =>
    value === null || value === undefined ? null : Number(value);
  const blockedBy = row.blocked_by === 'function' || row.blocked_by === 'user' ? row.blocked_by : null;
  return {
    allowed,
    used: Number(row.used ?? 0),
    maxCalls: numberOrNull(row.max_calls),
    windowMinutes: numberOrNull(row.window_minutes),
    userUsed: Number(row.user_used ?? 0),
    maxCallsPerUserDay: numberOrNull(row.max_calls_per_user_day),
    blockedBy,
  };
}
