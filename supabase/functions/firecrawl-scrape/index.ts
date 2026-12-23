import { integrationEnabled } from "../_shared/integration-flags.ts";
import { withAuth, jsonError, jsonOk, scopedCorsHeaders, guardBody } from "../_shared/auth.ts";
import { rateLimit } from "../_shared/rate-limit.ts";
import { fetchScrape, withRetry } from "../_shared/fetch-utils.ts";
import { createClient } from "npm:@supabase/supabase-js@2";
import { z } from "npm:zod@3.23.8";

const bodySchema = z.object({
  url:     z.string().url().max(2048),
  // A UI (useEdgeFunctionActions.firecrawlScrape) manda o alvo; sem eles o scrape
  // era uma consulta avulsa e "Dados coletados do site" nao gravava nada.
  entityId:   z.string().uuid().optional(),
  entityType: z.enum(["contact", "company"]).optional(),
  options: z.object({
    formats:         z.array(z.enum(["markdown","html","rawHtml","screenshot"])).optional(),
    onlyMainContent: z.boolean().optional(),
    waitFor:         z.number().int().min(0).max(30000).optional(),
    location:        z.string().max(100).optional(),
  }).optional(),
});

const limiter = rateLimit({ windowMs: 60_000, max: 15 });

Deno.serve(async (req) => {
  const cors = scopedCorsHeaders(req);
  if (req.method === 'OPTIONS') return new Response(null, { headers: cors });

  const ip = req.headers.get("x-forwarded-for")?.split(",")[0]?.trim() ?? "unknown";
  const limited = await limiter.checkAsync(ip, req);
  if (limited) return limited;

  // ── Auth guard ──
  const authResult = await withAuth(req);
  if (authResult instanceof Response) return authResult;
  const userId = authResult;

  // Kill switch: `/admin/feature-flags` com `integration.firecrawl` = false desliga o
  // scraping sem deploy. Flag ausente mantem ligada (fail-open).
  if (!(await integrationEnabled("firecrawl"))) {
    return jsonError("Scraping desligado por feature flag", 503, req);
  }

  try {
    const { body: rawBody, error: bodyError } = await guardBody(req);
    if (bodyError) return bodyError;

    const parsed = bodySchema.safeParse(rawBody);
    if (!parsed.success) {
      return jsonError(parsed.error.issues[0]?.message ?? "Invalid request body", 400, req);
    }
    const { url, entityId, entityType, options } = parsed.data;

    const apiKey = Deno.env.get('FIRECRAWL_API_KEY');
    if (!apiKey) {
      return jsonError('Firecrawl connector not configured', 500, req);
    }

    const response = await withRetry(() => fetchScrape('https://api.firecrawl.dev/v1/scrape', {
      method: 'POST',
      headers: {
        'Authorization': `Bearer ${apiKey}`,
        'Content-Type': 'application/json',
      },
      body: JSON.stringify({
        url,
        formats: options?.formats || ['markdown', 'html'],
        onlyMainContent: options?.onlyMainContent ?? true,
        waitFor: options?.waitFor || 3000,
        location: options?.location,
      }),
    }));

    const data = await response.json();

    if (!response.ok) {
      return jsonError(data.error || `Request failed with status ${response.status}`, response.status, req);
    }

    // Persiste o resultado: sem isso o botao "Dados coletados do site" (toast de
    // sucesso em useEdgeFunctionActions) nao deixava rastro nenhum no sistema.
    let persisted = false;
    let persistError: string | null = null;
    if (entityId && entityType) {
      try {
        const supabaseClient = createClient(
          Deno.env.get("SUPABASE_URL")!,
          Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!,
        );
        const metadata = data?.data?.metadata ?? {};
        const titulo = typeof metadata.title === "string" ? metadata.title.slice(0, 500) : null;
        const markdown = typeof data?.data?.markdown === "string" ? data.data.markdown : null;

        if (entityType === "contact") {
          const { data: contato, error: contatoError } = await supabaseClient
            .from("contacts").select("id").eq("id", entityId).is("deleted_at", null).maybeSingle();
          if (contatoError) throw contatoError;
          if (!contato) throw new Error("Contato nao encontrado");

          const { error } = await supabaseClient.from("website_scrapes").upsert({
            contact_id: entityId,
            user_id: userId,
            url,
            title: titulo,
            description: typeof metadata.description === "string" ? metadata.description.slice(0, 2000) : null,
            status_code: typeof metadata.statusCode === "number" ? metadata.statusCode : null,
            markdown,
            metadata,
            last_scraped_at: new Date().toISOString(),
          }, { onConflict: "contact_id,url" });
          if (error) throw error;
        } else {
          const { error } = await supabaseClient.from("company_website_scrapes").upsert({
            user_id: userId,
            company_id: entityId,
            url,
            title: titulo,
            description: typeof metadata.description === "string" ? metadata.description.slice(0, 2000) : null,
            status_code: typeof metadata.statusCode === "number" ? metadata.statusCode : null,
            markdown,
            metadata,
            last_scraped_at: new Date().toISOString(),
          }, { onConflict: "company_id,url" });
          if (error) throw error;
        }
        persisted = true;
      } catch (e) {
        // A coleta ja aconteceu: devolve o conteudo e informa que nao gravou, em vez
        // de transformar falha de persistencia em "erro no scrape".
        persistError = e instanceof Error ? e.message : String(e);
        console.error("firecrawl-scrape persist error:", persistError);
      }
    }

    return jsonOk({ ...data, persisted, ...(persistError ? { persistError } : {}) }, req);
  } catch (error) {
    console.error("firecrawl-scrape error:", error);
    return jsonError("Internal server error", 500, req);
  }
});