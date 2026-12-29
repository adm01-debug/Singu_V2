import { createClient } from "npm:@supabase/supabase-js@2";
import { guardBody, scopedCorsHeaders } from "../_shared/auth.ts";
import { rateLimit } from "../_shared/rate-limit.ts";
import { parseContract } from "../_shared/zod-contract.ts";
import { z } from "npm:zod@3.23.8";

const limiter = rateLimit({ windowMs: 60_000, max: 5, message: "Too many form submissions. Please wait before trying again." });

// AUDC-06: o schema recusa o corpo errado com 422 e o campo citado, em vez de
// cair na ramificacao manual que respondia 400 sem dizer o campo.
const CorpoSchema = z.object({
  slug: z.string().max(128),
  data: z.record(z.unknown()),
  utms: z.record(z.unknown()).optional(),
  page_url: z.string().optional(),
  user_agent: z.string().optional(),
}).passthrough();

Deno.serve(async (req) => {
  const cors = scopedCorsHeaders(req);

  if (req.method === "OPTIONS") return new Response(null, { headers: cors });

  // IP-based rate limiting for public form endpoint
  const ip =
    req.headers.get("cf-connecting-ip") ??
    req.headers.get("x-forwarded-for")?.split(",")[0].trim() ??
    "unknown";
  const limited = await limiter.checkAsync(ip, req);
  if (limited) return limited;

  const { body: rawBody, error: bodyError } = await guardBody(req, 64 * 1024);
  if (bodyError) return bodyError;

  try {
    const corpo = rawBody && typeof rawBody === "object" && !Array.isArray(rawBody)
      ? rawBody as Record<string, unknown>
      : {};

    // AUDC-06: honeypot invisivel preenchido = bot. Responde ok sem gravar para nao
    // ensinar o robo a detectar a armadilha.
    const honeypot = corpo["_hp"] ?? corpo["website_url"];
    if (typeof honeypot === "string" && honeypot.trim() !== "") {
      return new Response(JSON.stringify({ ok: true }), {
        headers: { ...cors, "Content-Type": "application/json" },
      });
    }

    const parsed = parseContract(CorpoSchema, corpo, req);
    if (parsed instanceof Response) return parsed;
    const { slug, data, utms = {}, page_url, user_agent } = parsed.data;

    const supabase = createClient(
      Deno.env.get("SUPABASE_URL")!,
      Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!,
    );

    const { data: result, error } = await supabase.rpc("submit_public_form", {
      _slug: slug,
      _data: data,
      _utms: utms,
      _page_url: page_url ? String(page_url).slice(0, 2000) : null,
      _user_agent: user_agent ? String(user_agent).slice(0, 500) : null,
    });

    if (error) throw error;

    return new Response(JSON.stringify({ ok: true, ...result }), {
      headers: { ...cors, "Content-Type": "application/json" },
    });
  } catch (e) {
    console.error("form-submit-handler error", e);
    return new Response(JSON.stringify({ error: "Internal server error" }), {
      status: 500,
      headers: { ...cors, "Content-Type": "application/json" },
    });
  }
});
