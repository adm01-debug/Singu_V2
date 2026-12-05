/**
 * Rate limiter for Edge Functions (Deno).
 *
 * Janela fixa por chave (tipicamente IP ou user ID). A fonte primaria e a RPC
 * `public.rate_limit_hit` (migration 20261205190000_rate_limit_persistente),
 * que conta no Postgres: o estado vale para todos os isolates e sobrevive a
 * cold start. Se o banco nao responder dentro de DB_TIMEOUT_MS, cai para o
 * contador em memoria do isolate ? o handler continua protegido dentro do
 * limite daquele isolate, nunca falha aberto.
  */

import { createClient, type SupabaseClient } from "npm:@supabase/supabase-js@2";
import { corsHeaders, scopedCorsHeaders } from "./auth.ts";

interface RateLimitOptions {
  /** Time window in milliseconds (default: 60 000 = 1 min) */
  windowMs?: number;
  /** Max requests per window (default: 30) */
  max?: number;
  /** Response message on 429 (default: "Too many requests") */
  message?: string;
}

interface WindowEntry {
  count: number;
  resetAt: number;
}

export function rateLimit(options: RateLimitOptions = {}) {
  const windowMs = options.windowMs ?? 60_000;
  const max = options.max ?? 30;
  const message = options.message ?? "Too many requests. Please try again later.";

  const store = new Map<string, WindowEntry>();

  // Periodic cleanup every 5 minutes to prevent memory leaks
  let lastCleanup = Date.now();
  const CLEANUP_INTERVAL = 5 * 60_000;

  function cleanup() {
    const now = Date.now();
    if (now - lastCleanup < CLEANUP_INTERVAL) return;
    lastCleanup = now;
    for (const [key, entry] of store) {
      if (now >= entry.resetAt) {
        store.delete(key);
      }
    }
  }

  const DB_TIMEOUT_MS = 300;
  let adminClient: SupabaseClient | null = null;

  async function hitDatabase(key: string, req?: Request): Promise<Response | null> {
    try {
      if (!adminClient) {
        const url = Deno.env.get("SUPABASE_URL");
        const svcKey = Deno.env.get("SUPABASE_SERVICE_ROLE_KEY");
        if (!url || !svcKey) return null;
        adminClient = createClient(url, svcKey, { auth: { persistSession: false } });
      }
      const call = adminClient.rpc("rate_limit_hit" as never, {
        p_bucket: key,
        p_window_seconds: Math.max(1, Math.ceil(windowMs / 1000)),
        p_max: max,
      } as never) as unknown as Promise<{ data: unknown; error: unknown }>;
      let timer: ReturnType<typeof setTimeout> | undefined;
      const timeout = new Promise<never>((_, reject) => {
        timer = setTimeout(() => reject(new Error("rate_limit_hit timeout")), DB_TIMEOUT_MS);
      });
      const { data, error } = await Promise.race([call, timeout]).finally(() => {
        if (timer !== undefined) clearTimeout(timer);
      }) as {
        data: Array<{ hits: number; allowed: boolean; retry_after_seconds: number }> | null;
        error: unknown;
      };
      if (error || !data || data.length === 0) return null;
      const row = data[0];
      if (row.allowed) return null;
      const retryAfter = row.retry_after_seconds || 1;
      const baseHeaders = req ? scopedCorsHeaders(req) : corsHeaders;
      return new Response(JSON.stringify({ error: message }), {
        status: 429,
        headers: {
          ...baseHeaders,
          "Content-Type": "application/json",
          "Retry-After": String(retryAfter),
          "X-RateLimit-Limit": String(max),
          "X-RateLimit-Remaining": "0",
          "X-RateLimit-Reset": String(Math.ceil((Date.now() + retryAfter * 1000) / 1000)),
        },
      });
    } catch {
      return null;
    }
  }

  return {
    /**
     * Conta no Postgres (compartilhado entre todos os isolates) e cai para o
     * contador em memoria quando o banco nao responde em DB_TIMEOUT_MS.
     */
    async checkAsync(key: string, req?: Request): Promise<Response | null> {
      const limited = await hitDatabase(key, req);
      return limited ?? this.check(key, req);
    },

    /**
     * Check if a key has exceeded the rate limit.
     * Returns a 429 Response if limited, or null if allowed.
     * Pass `req` to use scoped (origin-specific) CORS headers on the 429 response.
     */
    check(key: string, req?: Request): Response | null {
      cleanup();

      const now = Date.now();
      let entry = store.get(key);

      if (!entry || now >= entry.resetAt) {
        entry = { count: 1, resetAt: now + windowMs };
        store.set(key, entry);
        return null;
      }

      entry.count++;

      if (entry.count > max) {
        const retryAfter = Math.ceil((entry.resetAt - now) / 1000);
        const baseHeaders = req ? scopedCorsHeaders(req) : corsHeaders;
        return new Response(
          JSON.stringify({ error: message }),
          {
            status: 429,
            headers: {
              ...baseHeaders,
              "Content-Type": "application/json",
              "Retry-After": String(retryAfter),
              "X-RateLimit-Limit": String(max),
              "X-RateLimit-Remaining": "0",
              "X-RateLimit-Reset": String(Math.ceil(entry.resetAt / 1000)),
            },
          },
        );
      }

      return null;
    },

    /** Get remaining requests for a key */
    remaining(key: string): number {
      const entry = store.get(key);
      if (!entry || Date.now() >= entry.resetAt) return max;
      return Math.max(0, max - entry.count);
    },
  };
}
