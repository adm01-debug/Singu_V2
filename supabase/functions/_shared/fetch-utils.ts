/**
 * Shared fetch helpers for Supabase edge functions.
 *
 * Deno isolates have a hard 60-second wall-clock limit per invocation, but a
 * stalled fetch() still blocks the event loop and consumes a concurrency slot
 * for the full duration — starving other requests. Always pass a deadline.
 *
 * Recommended timeouts by call type:
 *   AI gateway / LLM inference  → AI_TIMEOUT_MS   (45 s)
 *   External scraping APIs      → SCRAPE_TIMEOUT_MS (90 s)
 *   Third-party REST APIs       → API_TIMEOUT_MS  (30 s)
 *   Internal health probes      → HEALTH_TIMEOUT_MS (10 s)
 */

import { checkAiGatewayBudget, userIdFromAuthHeader } from './aiGatewayBudget.ts';

export const AI_TIMEOUT_MS = 45_000;
export const SCRAPE_TIMEOUT_MS = 90_000;
export const API_TIMEOUT_MS = 30_000;
export const HEALTH_TIMEOUT_MS = 10_000;

/**
 * fetch() with a hard deadline via AbortSignal.timeout().
 * Throws a DOMException named "TimeoutError" if the request exceeds timeoutMs.
 *
 * @param url     Request URL or Request object
 * @param opts    RequestInit options (signal is overridden)
 * @param timeoutMs Deadline in milliseconds (default: API_TIMEOUT_MS = 30 s)
 */
type FetchTarget = string | URL | Request;

export function fetchWithTimeout(
  url: FetchTarget,
  opts: RequestInit = {},
  timeoutMs: number = API_TIMEOUT_MS,
): Promise<Response> {
  return fetch(url, { ...opts, signal: AbortSignal.timeout(timeoutMs) });
}

/** Convenience wrapper for AI gateway / LLM inference calls (45 s deadline).
 *  Automatically logs latency, status, model and token usage into
 *  `public.ai_gateway_metrics` (best-effort, never throws). Callers may pass a
 *  `functionName` via the 3rd arg to override the auto-detected name. */
export async function fetchAI(
  url: FetchTarget,
  opts: RequestInit = {},
  meta: { functionName?: string; userId?: string | null } = {},
): Promise<Response> {
  const started = performance.now();
  const functionName = meta.functionName ?? detectFunctionName();
  const userId = meta.userId !== undefined
    ? meta.userId
    : userIdFromAuthHeader(new Headers(opts.headers as HeadersInit | undefined).get('authorization'));
  [url, opts] = routeToAi(url, opts);
  const model = extractModelFromInit(opts);
  const budget = await checkAiGatewayBudget(functionName, userId);
  if (!budget.allowed) {
    const message = budget.blockedBy === 'user'
      ? `Limite diario de IA atingido (${budget.userUsed}/${budget.maxCallsPerUserDay} chamadas hoje). Tente novamente amanha.`
      : `Limite de chamadas de IA da funcao ${functionName} atingido (${budget.used}/${budget.maxCalls} em ${budget.windowMinutes} min).`;
    void logAiGatewayCallSafe({
      function_name: functionName,
      user_id: userId,
      model,
      status: 'rate_limited',
      http_status: 429,
      duration_ms: Math.round(performance.now() - started),
      error_message: `ai_budget_exceeded: ${budget.blockedBy ?? 'function'}`,
    });
    return new Response(
      JSON.stringify({ error: { message, type: 'rate_limit_error', code: 'ai_budget_exceeded' } }),
      { status: 429, headers: { 'Content-Type': 'application/json' } },
    );
  }
  try {
    const res = await fetch(url, { ...opts, signal: AbortSignal.timeout(AI_TIMEOUT_MS) });
    // Peek response body without consuming it for the caller.
    let tokensIn: number | undefined;
    let tokensOut: number | undefined;
    let errorMessage: string | undefined;
    try {
      const cloned = res.clone();
      const text = await cloned.text();
      if (text) {
        const parsed = JSON.parse(text);
        tokensIn = parsed?.usage?.prompt_tokens;
        tokensOut = parsed?.usage?.completion_tokens;
        if (!res.ok) errorMessage = parsed?.error?.message ?? text.slice(0, 500);
      }
    } catch {
      // non-JSON or streaming body — skip token extraction
    }
    const status =
      res.status === 429 ? 'rate_limited' : res.ok ? 'success' : 'error';
    void logAiGatewayCallSafe({
      function_name: functionName,
      user_id: userId,
      model,
      status,
      http_status: res.status,
      duration_ms: Math.round(performance.now() - started),
      tokens_in: tokensIn,
      tokens_out: tokensOut,
      error_message: errorMessage,
    });
    return res;
  } catch (err) {
    const message = err instanceof Error ? err.message : String(err);
    const isTimeout = err instanceof Error && err.name === 'TimeoutError';
    void logAiGatewayCallSafe({
      function_name: functionName,
      user_id: userId,
      model,
      status: isTimeout ? 'timeout' : 'error',
      duration_ms: Math.round(performance.now() - started),
      error_message: message,
    });
    throw err;
  }
}

// ---------- internal helpers ----------

/** Provedor de IA: DeepSeek (decisão do dono, 21/12/2026). As funções ainda chamam o endereço do
 *  antigo gateway do Lovable; `fetchAI` redireciona aqui, com modelo e chave definidos num lugar só. */

/** Modelo padrão. Só o Flash: o Pro é proibido pelo dono, por custo. */
export const DEFAULT_AI_MODEL = 'deepseek-flash';

/** Modelo efetivo da chamada. `DEEPSEEK_MODEL` (secret da Edge) tem precedência: corrigir uma
 *  próxima descontinuação passa a ser trocar o secret, sem deploy de código. */
export function aiModel(): string {
  return envValue('DEEPSEEK_MODEL')?.trim() || DEFAULT_AI_MODEL;
}
export const AI_CHAT_URL = 'https://api.deepseek.com/chat/completions';
const LOVABLE_AI_URLS = new Set([
  'https://ai.gateway.lovable.dev/v1/chat/completions',
  'https://api.lovable.dev/v1/chat/completions',
]);

/** Lê env sem depender de `--allow-env` (no runtime das Edge Functions a leitura é liberada);
 *  sem isso a negativa de permissão viraria `catch` e o corpo seguiria com o modelo antigo. */
export function envValue(name: string): string | undefined {
  try {
    return Deno.env.get(name) ?? undefined;
  } catch {
    return undefined;
  }
}

/** Chave usada nas chamadas de IA. */
export function aiKey(): string | undefined {
  return envValue('DEEPSEEK_API_KEY');
}

/** Reescreve o `Authorization` das chamadas de IA para a chave do provedor.
 *  Sem header `Authorization` o init segue intacto — quem não autentica não ganha chave.
 *  A chave entra por parâmetro para o contrato ficar testável sem `--allow-env`. */
export function applyAiAuth(opts: RequestInit, key: string | undefined): RequestInit {
  if (!key) return opts;
  const headers = new Headers(opts.headers as HeadersInit | undefined);
  if (!headers.has('authorization')) return opts;
  headers.set('Authorization', `Bearer ${key}`);
  return { ...opts, headers };
}

export function routeToAi(url: FetchTarget, opts: RequestInit): [FetchTarget, RequestInit] {
  if (typeof url !== 'string' || !LOVABLE_AI_URLS.has(url)) return [url, opts];
  const model = aiModel();
  let body = opts.body;
  if (typeof body === 'string') {
    try {
      const parsed = JSON.parse(body);
      parsed.model = model;
      // O raciocínio vem ligado por padrão no DeepSeek e é cobrado como saída.
      parsed.thinking ??= { type: 'disabled' };
      body = JSON.stringify(parsed);
    } catch {
      // corpo não-JSON: envia como veio
    }
  }
  const routed = applyAiAuth(opts, aiKey());
  return [AI_CHAT_URL, { ...routed, body }];
}

/** Nome da edge que esta chamando o provedor de IA, lido do stack trace.
 *  O primeiro frame é sempre este arquivo (`functions/_shared/fetch-utils.ts`), então
 *  a regex antiga devolvia `_shared` para toda chamada (20.030 linhas em produção).
 *  Agora o primeiro diretório sob `functions/` que não é `_shared` é o dono da chamada. */
export function detectFunctionName(stack: string = new Error().stack ?? ''): string {
  const matches = stack.matchAll(/functions[\\/]([\w-]+)[\\/]/g);
  for (const match of matches) {
    if (match[1] !== '_shared') return match[1];
  }
  return 'unknown';
}

function extractModelFromInit(opts: RequestInit): string | undefined {
  try {
    if (typeof opts.body === 'string') {
      const parsed = JSON.parse(opts.body);
      if (typeof parsed?.model === 'string') return parsed.model;
    }
  } catch {
    // ignore
  }
  return undefined;
}

interface AiGatewayMetricInsert {
  function_name: string;
  user_id?: string | null;
  model?: string;
  status: 'success' | 'error' | 'rate_limited' | 'timeout';
  http_status?: number;
  duration_ms: number;
  tokens_in?: number;
  tokens_out?: number;
  error_message?: string;
}

async function logAiGatewayCallSafe(row: AiGatewayMetricInsert): Promise<void> {
  try {
    const url = Deno.env.get('SUPABASE_URL');
    const key = Deno.env.get('SUPABASE_SERVICE_ROLE_KEY');
    if (!url || !key) return;
    const payload: Record<string, unknown> = {
      function_name: row.function_name,
      model: row.model ?? null,
      status: row.status,
      http_status: row.http_status ?? null,
      duration_ms: Math.max(0, row.duration_ms),
      tokens_in: row.tokens_in ?? null,
      tokens_out: row.tokens_out ?? null,
      error_message: row.error_message ? row.error_message.slice(0, 500) : null,
    };
    if (row.user_id) payload.user_id = row.user_id;
    const send = (body: Record<string, unknown>) =>
      fetch(`${url}/rest/v1/ai_gateway_metrics`, {
        method: 'POST',
        headers: {
          'Content-Type': 'application/json',
          apikey: key,
          Authorization: `Bearer ${key}`,
          Prefer: 'return=minimal',
        },
        body: JSON.stringify(body),
        signal: AbortSignal.timeout(3_000),
      });
    const res = await send(payload);
    await res.body?.cancel().catch(() => {});
  } catch {
    // telemetry must never break the caller
  }
}

/** Convenience wrapper for external scraping API calls (90 s deadline). */
export function fetchScrape(
  url: string | URL | Request,
  opts: RequestInit = {},
): Promise<Response> {
  return fetch(url, { ...opts, signal: AbortSignal.timeout(SCRAPE_TIMEOUT_MS) });
}

/** Convenience wrapper for third-party REST API calls (30 s deadline). */
export function fetchAPI(
  url: string | URL | Request,
  opts: RequestInit = {},
): Promise<Response> {
  return fetch(url, { ...opts, signal: AbortSignal.timeout(API_TIMEOUT_MS) });
}

export interface RetryOptions {
  /** Total de chamadas, contando a primeira. */
  tentativas?: number;
  /** Espera antes da 2a tentativa; dobra a cada repetição. */
  baseMs?: number;
  /** Nenhuma nova tentativa começa depois deste tempo desde a primeira chamada. */
  tetoMs?: number;
}

/** Repete falha passageira: erro de rede, 408, 429 (respeita `Retry-After`) e 5xx.
 *  Use só em chamada que pode ser repetida sem efeito colateral — nunca em envio de mensagem.
 *  Timeout não repete: o prazo já foi gasto e o provedor pode ter processado o pedido. */
export async function withRetry(
  chamar: () => Promise<Response>,
  { tentativas = 3, baseMs = 500, tetoMs = 10_000 }: RetryOptions = {},
): Promise<Response> {
  const inicio = Date.now();
  for (let tentativa = 1; ; tentativa++) {
    let resposta: Response | undefined;
    let falha: unknown;
    try {
      resposta = await chamar();
      const { status } = resposta;
      if (status !== 408 && status !== 429 && status < 500) return resposta;
    } catch (erro) {
      // `fetch` sinaliza falha de rede com TypeError; o resto sobe direto.
      if (!(erro instanceof TypeError)) throw erro;
      falha = erro;
    }
    const espera = retryAfterMs(resposta?.headers.get('retry-after')) ?? baseMs * 2 ** (tentativa - 1);
    if (tentativa >= tentativas || Date.now() - inicio + espera > tetoMs) {
      if (resposta) return resposta;
      throw falha;
    }
    await resposta?.body?.cancel().catch(() => {});
    await new Promise((resolve) => setTimeout(resolve, espera));
  }
}

/** `Retry-After` vem em segundos ou como data HTTP; ausente ou ilegível devolve undefined. */
function retryAfterMs(valor: string | null | undefined): number | undefined {
  if (!valor) return undefined;
  const ms = /^\d+$/.test(valor.trim()) ? Number(valor) * 1000 : Date.parse(valor) - Date.now();
  return Number.isFinite(ms) ? Math.max(0, ms) : undefined;
}
