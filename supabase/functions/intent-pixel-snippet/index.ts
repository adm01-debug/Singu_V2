import { scopedCorsHeaders } from "../_shared/auth.ts";
import { rateLimit } from "../_shared/rate-limit.ts";
import { snippetJs } from "./snippet.ts";

const limiter = rateLimit({ windowMs: 60_000, max: 30 });


Deno.serve(async (req) => {
  const cors = scopedCorsHeaders(req);
  if (req.method === "OPTIONS") return new Response("ok", { headers: cors });
  if (req.method !== "GET") {
    return new Response("Method not allowed", { status: 405, headers: cors });
  }

  const ip = req.headers.get("x-forwarded-for")?.split(",")[0]?.trim() ?? "unknown";
  const limited = await limiter.checkAsync(ip, req);
  if (limited) return limited;

  const url = new URL(req.url);
  const pixelKey = url.searchParams.get("k") ?? "";
  if (!pixelKey || pixelKey.length < 8 || !/^[A-Za-z0-9_-]{8,128}$/.test(pixelKey)) {
    return new Response("// invalid pixel key", {
      status: 400, headers: { ...cors, "Content-Type": "application/javascript" },
    });
  }

  const projectRef = (Deno.env.get("SUPABASE_URL") ?? "").replace(/^https?:\/\//, "").split(".")[0].replace(/[^a-z0-9]/gi, "");
  if (!projectRef) return new Response("// unavailable", { status: 503 });
  const endpoint = `https://${projectRef}.supabase.co/functions/v1/intent-tracker`;

  const js = snippetJs(pixelKey, endpoint);

  return new Response(js, {
    status: 200,
    headers: {
      ...cors,
      "Content-Type": "application/javascript; charset=utf-8",
      "Cache-Control": "public, max-age=300",
    },
  });
});
