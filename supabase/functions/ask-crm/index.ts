import { createClient } from "npm:@supabase/supabase-js@2";
import { z } from "npm:zod@3.23.8";
import { scopedCorsHeaders, withAuth, jsonError, jsonOk, guardBody } from "../_shared/auth.ts";
import { fetchAI, aiModel } from "../_shared/fetch-utils.ts";
import { checkAiGatewayBudget } from "../_shared/aiGatewayBudget.ts";
import { rateLimit } from "../_shared/rate-limit.ts";
import { extractTraceId, tracedLogger } from "../_shared/tracing.ts";
import { validarSqlGerado, TABELAS_DE_INTEGRACAO } from "./sql-guard.ts";

const limiter = rateLimit({ windowMs: 60_000, max: 20, message: "Rate limit exceeded for ask-crm." });

const InputSchema = z.object({
  question: z.string().min(3).max(500),
});

// Fonte unica: a mesma allowlist que o guard usa para aceitar/recusar a consulta.
const CONNECTION_TABLES: readonly string[] = TABELAS_DE_INTEGRACAO;

const SYSTEM_PROMPT = `Você é o assistente inteligente do SINGU CRM. O usuário fará perguntas em linguagem natural sobre dados do CRM e integrações.

TABELAS DE CRM (filtrar SEMPRE por user_id = '{USER_ID}'):
- contacts, companies, interactions, deals, tasks (campos típicos de CRM B2B).

TABELAS DE INTEGRAÇÕES (admin — NÃO filtrar por user_id):
- connection_configs(name, connection_type, is_active, last_test_status, last_test_latency_ms, last_tested_at)
- connection_test_logs(connection_id, status, latency_ms, message, created_at)
- incoming_webhooks(name, target_entity, is_active, total_calls, total_errors, last_called_at)
- incoming_webhook_logs(webhook_id, status, http_status, latency_ms, error_message, created_at)
- connection_quotas(webhook_id, calls_used, calls_limit, period_start)
- connection_anomalies(webhook_id, anomaly_type, severity, explanation, detected_at, acknowledged_at)
- mcp_tool_calls(tool_name, status, latency_ms, created_at)

REGRAS:
1. Gere APENAS SELECT — nunca INSERT/UPDATE/DELETE/DDL.
2. CRM: SEMPRE filtre por user_id = '{USER_ID}'.
3. Integrações: NÃO adicione filtro user_id (são globais).
4. Use ILIKE %termo% para buscas textuais.
5. Limite a 20 rows.
5a. Nunca use subconsultas, UNION/INTERSECT/EXCEPT nem OR fora de parênteses — a consulta é recusada.
5b. Junte tabelas só com JOIN ou LEFT JOIN ... ON, sem vírgula no FROM e sem apelidos (escreva contacts.name).
5c. Em JOIN, filtre CADA tabela de CRM: contacts.user_id = '{USER_ID}' AND companies.user_id = '{USER_ID}'. No LEFT JOIN, o filtro da tabela juntada vai no ON.
6. Datas relativas: NOW() - INTERVAL.
7. Retorne JSON: {"sql":"...", "explanation":"...", "display_type":"table|number|list"}.
   Se não puder responder: {"sql":null, "explanation":"...", "display_type":"text"}.`;

Deno.serve(async (req) => {
  if (req.method === "OPTIONS") {
    return new Response(null, { headers: scopedCorsHeaders(req) });
  }

  const traceId = extractTraceId(req);
  const log = tracedLogger(traceId, "ask-crm");

  const authResult = await withAuth(req);
  if (authResult instanceof Response) return authResult;
  const userId = authResult;

  const limited = await limiter.checkAsync(userId, req);
  if (limited) return limited;

  log.info("request_received", { method: req.method, userId });

  const { body: rawBody, error: bodyError } = await guardBody(req, 32 * 1024); // 32 KB — question text only
  if (bodyError) return bodyError;

  try {
    const LOVABLE_API_KEY = Deno.env.get("DEEPSEEK_API_KEY");
    if (!LOVABLE_API_KEY) throw new Error("DEEPSEEK_API_KEY is not configured");

    const parsed = InputSchema.safeParse(rawBody);
    if (!parsed.success) {
      return jsonError(`Input inválido: ${JSON.stringify(parsed.error.flatten().fieldErrors)}`, 400, req);
    }

    const { question } = parsed.data;

    // MEM-M05: sem teto configurado nada muda; com teto, a chamada ao provedor
    // e barrada antes de consumir credito.
    const orcamento = await checkAiGatewayBudget("ask-crm");
    if (!orcamento.allowed) {
      return jsonError("Orcamento de IA esgotado para esta janela. Tente mais tarde.", 429, req);
    }
    const prompt = SYSTEM_PROMPT.replaceAll("{USER_ID}", userId);

    const model = aiModel();
    // Step 1: Generate SQL from question
    const aiResponse = await fetchAI("https://ai.gateway.lovable.dev/v1/chat/completions", {
      method: "POST",
      headers: {
        Authorization: `Bearer ${LOVABLE_API_KEY}`,
        "Content-Type": "application/json",
      },
      body: JSON.stringify({
        model,
        messages: [
          { role: "system", content: prompt },
          { role: "user", content: question },
        ],
        temperature: 0.1,
        max_tokens: 1000,
      }),
    });

    if (!aiResponse.ok) {
      if (aiResponse.status === 429) return jsonError("Limite de requisições excedido.", 429, req);
      if (aiResponse.status === 402) return jsonError("Créditos insuficientes.", 402, req);
      if (aiResponse.status === 503) return jsonError("IA indisponível no momento. Tente novamente em alguns minutos.", 503, req);
      log.error("AI gateway error", { status: aiResponse.status });
      return jsonError("Erro ao processar pergunta", 500, req);
    }

    const aiData = await aiResponse.json();
    const content = aiData.choices?.[0]?.message?.content || "";

    let parsed_ai: { sql: string | null; explanation: string; display_type: string };
    try {
      // eslint-disable-next-line sonarjs/super-linear-regex -- regex verified non-catastrophic (no nested ambiguous quantifiers / bounded)
      const jsonMatch = content.match(/\{[\s\S]*\}/);
      if (!jsonMatch) throw new Error("No JSON in response");
      parsed_ai = JSON.parse(jsonMatch[0]);
    } catch {
      return jsonOk({ answer: content, data: null, display_type: "text", sql: null }, req);
    }

    if (!parsed_ai.sql) {
      return jsonOk({ answer: parsed_ai.explanation, data: null, display_type: "text", sql: null }, req);
    }

    // Tabelas de integrações são globais: só administrador consulta
    const sqlLower = parsed_ai.sql.toLowerCase();
    const isAdminQuery = CONNECTION_TABLES.some(t => sqlLower.includes(t));

    const guard = validarSqlGerado(parsed_ai.sql, { userId });
    if (!guard.ok) {
      log.warn("sql_rejeitado_pelo_guard", { motivo: guard.motivo, sql: parsed_ai.sql });
      return jsonError(guard.motivo, guard.status, req);
    }

    // Se for query admin, valida papel
    if (isAdminQuery) {
      const supabaseAuth = createClient(
        Deno.env.get("SUPABASE_URL")!,
        Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!,
      );
      const { data: roleRow } = await supabaseAuth
        .from("user_roles").select("role").eq("user_id", userId).eq("role", "admin").maybeSingle();
      if (!roleRow) return jsonError("Apenas administradores podem consultar dados de integrações.", 403, req);
    }

    // Step 2: Execute the query
    const supabase = createClient(
      Deno.env.get("SUPABASE_URL")!,
      Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!,
    );

    const { data, error } = await supabase.rpc("execute_readonly_query", {
      query_text: parsed_ai.sql,
    });

    if (error) {
      log.error("Query execution failed", { error: error.message, sql: parsed_ai.sql });
      return jsonOk({
        answer: parsed_ai.explanation,
        data: null,
        display_type: "text",
        sql: parsed_ai.sql,
        error: "Não foi possível executar a consulta. Tente reformular.",
      }, req);
    }

    return jsonOk({
      answer: parsed_ai.explanation,
      data,
      display_type: parsed_ai.display_type,
      sql: parsed_ai.sql,
    }, req);
  } catch (error) {
    log.error("ask-crm uncaught error", { error: error instanceof Error ? error.message : String(error) });
    console.error("ask-crm error:", error);
    return jsonError("Internal server error", 500, req);
  }
});
