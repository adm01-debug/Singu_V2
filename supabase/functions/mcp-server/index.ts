import { bestEffortWrite } from "../_shared/best-effort-write.ts";
import { createClient, type SupabaseClient } from "npm:@supabase/supabase-js@2";
import { z } from "npm:zod@3.23.8";
import { rateLimit } from "../_shared/rate-limit.ts";
import { guardBody, scopedCorsHeaders } from "../_shared/auth.ts";

/**
 * MCP Server v1.2.0 (Streamable HTTP, JSON-RPC 2.0).
 * Auth: X-MCP-Token validado por verify_mcp_connection() contra o segredo cifrado
 * de connection_configs.mcp_claude (config.token fica mascarado como '***' no banco).
 * Rate limit: 120 req/min por token. Log de cada tool call em mcp_tool_calls.
 */

const limiter = rateLimit({ windowMs: 60_000, max: 120, message: "Limite MCP atingido." });

const JsonRpcSchema = z.object({
  jsonrpc: z.literal("2.0"),
  id: z.union([z.string(), z.number(), z.null()]).optional(),
  method: z.string().min(1).max(64),
  params: z.record(z.unknown()).optional(),
});

const ToolsCallSchema = z.object({
  name: z.string().min(1).max(64),
  arguments: z.record(z.unknown()).optional().default({}),
});

const TOOLS = [
  { name: "search_contacts", description: "Busca contatos por nome ou email", inputSchema: { type: "object", properties: { query: { type: "string" }, limit: { type: "number", default: 10 } }, required: ["query"] } },
  { name: "search_companies", description: "Busca empresas por nome", inputSchema: { type: "object", properties: { query: { type: "string" }, limit: { type: "number", default: 10 } }, required: ["query"] } },
  { name: "list_deals", description: "Lista oportunidades em aberto", inputSchema: { type: "object", properties: { stage: { type: "string" }, limit: { type: "number", default: 20 } } } },
  { name: "create_contact", description: "Cria contato (first_name, last_name, email, phone)", inputSchema: { type: "object", properties: { first_name: { type: "string" }, last_name: { type: "string" }, email: { type: "string" }, phone: { type: "string" } }, required: ["first_name", "last_name"] } },
  { name: "update_deal_stage", description: "Atualiza estágio de uma oportunidade", inputSchema: { type: "object", properties: { deal_id: { type: "string" }, stage: { type: "string" } }, required: ["deal_id", "stage"] } },
  { name: "add_interaction", description: "Registra interação com contato", inputSchema: { type: "object", properties: { contact_id: { type: "string" }, type: { type: "string" }, summary: { type: "string" } }, required: ["contact_id", "type", "summary"] } },
  { name: "search_companies_by_intent", description: "Empresas com intent score acima do limiar", inputSchema: { type: "object", properties: { min_score: { type: "number", default: 70 }, limit: { type: "number", default: 10 } } } },
  { name: "get_pipeline_summary", description: "Resumo do pipeline (count e valor por estágio)", inputSchema: { type: "object", properties: {} } },
];

type Admin = SupabaseClient;

/**
 * Escapa um valor para operando ilike: a barra invertida sai primeiro, porque as regras
 * seguintes se enxergam em sequência e precisam continuar válidas.
 */
function escaparIlike(valor: string): string {
  let saida = valor.slice(0, 200).split(String.fromCharCode(0)).join("");
  for (const [de, para] of [["\\", "\\\\"], ["%", "\\%"], ["_", "\\_"], ["*", "\\*"]] as const) {
    saida = saida.split(de).join(para);
  }
  return saida;
}

/**
 * Busca contatos por nome, sobrenome ou e-mail sem montar `.or()` com texto do usuário
 * (vírgula e parêntese viram sintaxe): três ilike parametrizados + união local.
 */
async function buscarContatos(admin: Admin, ownerUserId: string, termo: string, limit: number) {
  const padrao = `%${escaparIlike(termo)}%`;
  const consultas = ["first_name", "last_name", "email"].map((campo) =>
    admin.from("contacts")
      .select("id,first_name,last_name,email,phone")
      .eq("user_id", ownerUserId)
      .ilike(campo, padrao)
      .limit(limit)
  );
  const respostas = await Promise.all(consultas);
  const vistos = new Set<string>();
  const data: Array<{ id: string } & Record<string, unknown>> = [];
  for (const resposta of respostas) {
    for (const linha of resposta.data ?? []) {
      if (vistos.has(linha.id) || data.length >= limit) continue;
      vistos.add(linha.id);
      data.push(linha);
    }
  }
  return data;
}

async function callTool(name: string, args: Record<string, unknown>, admin: Admin, ownerUserId: string) {
  const limit = Math.min(Number(args.limit ?? 10), 100);

  if (name === "search_contacts") {
    const data = await buscarContatos(admin, ownerUserId, String(args.query ?? ""), limit);
    return { content: [{ type: "text", text: JSON.stringify(data, null, 2) }] };
  }
  if (name === "search_companies") {
    const q = escaparIlike(String(args.query ?? ""));
    const { data } = await admin.from("companies")
      .select("id,nome_crm,cnpj,industry")
      .eq("user_id", ownerUserId)
      .ilike("nome_crm", `%${q}%`)
      .limit(limit);
    return { content: [{ type: "text", text: JSON.stringify(data ?? [], null, 2) }] };
  }
  if (name === "list_deals") {
    const stage = args.stage ? String(args.stage).slice(0, 64) : null;
    let q = admin.from("deals").select("id,titulo,valor,pipeline_stage,company_id")
      .eq("user_id", ownerUserId)
      .limit(limit);
    if (stage) q = q.eq("pipeline_stage", stage);
    const { data } = await q;
    return { content: [{ type: "text", text: JSON.stringify(data ?? [], null, 2) }] };
  }
  if (name === "create_contact") {
    const payload = {
      first_name: String(args.first_name ?? "").slice(0, 100),
      last_name: String(args.last_name ?? "").slice(0, 100),
      email: args.email ? String(args.email).slice(0, 200) : null,
      phone: args.phone ? String(args.phone).slice(0, 50) : null,
      user_id: ownerUserId,
    };
    // O agente repete a chamada (retry do cliente MCP, reconexao, contexto reenviado):
    // sem esta checagem cada retry virava outra ficha do mesmo contato.
    const emailKey = payload.email?.trim().toLowerCase() || null;
    const phoneDigits = payload.phone?.replace(/\D/g, "") || null;
    if (emailKey || phoneDigits) {
      let existente = admin.from("contacts")
        .select("id,first_name,last_name,email,phone")
        .eq("user_id", ownerUserId)
        .is("deleted_at", null)
        .limit(1);
      existente = emailKey
        ? existente.ilike("email", emailKey)
        : existente.eq("phone", payload.phone);
      const { data: jaExiste } = await existente.maybeSingle();
      if (jaExiste) {
        return { content: [{ type: "text", text: JSON.stringify({ ...jaExiste, reused: true }, null, 2) }] };
      }
    }
    const { data, error } = await admin.from("contacts").insert(payload).select("id,first_name,last_name").maybeSingle();
    if (error) throw new Error(error.message);
    return { content: [{ type: "text", text: JSON.stringify(data, null, 2) }] };
  }
  if (name === "update_deal_stage") {
    const { data, error } = await admin.from("deals")
      .update({ pipeline_stage: String(args.stage).slice(0, 64) })
      .eq("id", String(args.deal_id))
      .eq("user_id", ownerUserId) // prevent cross-tenant mutation
      .select("id,pipeline_stage").maybeSingle();
    if (error) throw new Error(error.message);
    return { content: [{ type: "text", text: JSON.stringify(data, null, 2) }] };
  }
  if (name === "add_interaction") {
    const contactId = String(args.contact_id);
    // Verify contact ownership to prevent cross-tenant interaction writes
    const { data: ownedContact } = await admin.from("contacts")
      .select("id").eq("id", contactId).eq("user_id", ownerUserId).maybeSingle();
    if (!ownedContact) throw new Error("Contact not found or access denied");
    const payload = {
      contact_id: contactId,
      type: String(args.type).slice(0, 32),
      title: String(args.summary).slice(0, 4000),
      conteudo: String(args.summary).slice(0, 4000),
      user_id: ownerUserId,
    };
    const { data, error } = await admin.from("interactions").insert(payload).select("id,type").maybeSingle();
    if (error) throw new Error(error.message);
    return { content: [{ type: "text", text: JSON.stringify(data, null, 2) }] };
  }
  if (name === "search_companies_by_intent") {
    const min = Math.min(Math.max(Number(args.min_score ?? 70), 0), 100);
    // intent_score vive em intent_scores (scope 'account', scope_id = company id),
    // nao em companies: a coluna companies.intent_score nao existe em producao.
    const { data: scores, error } = await admin.from("intent_scores")
      .select("scope_id,intent_score,score_trend,signal_count_30d")
      .eq("user_id", ownerUserId)
      .eq("scope", "account")
      .gte("intent_score", min)
      .order("intent_score", { ascending: false })
      .limit(limit);
    if (error) throw new Error(error.message);
    const ids = (scores ?? []).map((s) => s.scope_id);
    const byId = new Map<string, { nome_crm: string | null; industry: string | null }>();
    if (ids.length) {
      const { data: companies } = await admin.from("companies")
        .select("id,nome_crm,industry")
        .eq("user_id", ownerUserId)
        .in("id", ids);
      for (const c of companies ?? []) byId.set(c.id, c);
    }
    const results = (scores ?? []).map((s) => ({
      company_id: s.scope_id,
      nome_crm: byId.get(s.scope_id)?.nome_crm ?? null,
      industry: byId.get(s.scope_id)?.industry ?? null,
      intent_score: s.intent_score,
      score_trend: s.score_trend,
      signal_count_30d: s.signal_count_30d,
    }));
    return { content: [{ type: "text", text: JSON.stringify({ min_score: min, results }, null, 2) }] };
  }
  if (name === "get_pipeline_summary") {
    // status vazio (negocio antigo) continua contando como aberto.
    const { data } = await admin.from("deals")
      .select("pipeline_stage,valor,status")
      .eq("user_id", ownerUserId);
    const summary: Record<string, { count: number; total_value: number }> = {};
    const fechados = { ganhos: 0, perdidos: 0, arquivados: 0 };
    for (const d of (data ?? []) as { pipeline_stage: string | null; valor: number | null; status: string | null }[]) {
      const status = (d.status ?? "").toLowerCase();
      if (status === "ganho" || status === "won") { fechados.ganhos += Number(d.valor ?? 0); continue; }
      if (status === "perdido" || status === "lost") { fechados.perdidos += Number(d.valor ?? 0); continue; }
      if (status === "arquivado") { fechados.arquivados += Number(d.valor ?? 0); continue; }
      const s = d.pipeline_stage ?? "unknown";
      summary[s] = summary[s] ?? { count: 0, total_value: 0 };
      summary[s].count += 1;
      summary[s].total_value += Number(d.valor ?? 0);
    }
    return { content: [{ type: "text", text: JSON.stringify({ abertos_por_estagio: summary, fechados }, null, 2) }] };
  }
  throw new Error(`Tool desconhecida: ${name}`);
}

Deno.serve(async (req) => {
  const cors = scopedCorsHeaders(req);
  if (req.method === "OPTIONS") return new Response(null, { headers: cors });

  const token = req.headers.get("x-mcp-token");
  if (!token) {
    return new Response(JSON.stringify({ jsonrpc: "2.0", error: { code: -32001, message: "Missing X-MCP-Token" }, id: null }), {
      status: 401, headers: { ...cors, "Content-Type": "application/json" },
    });
  }

  const limited = await limiter.checkAsync(`mcp:${token}`, req);
  if (limited) return limited;

  const admin = createClient(Deno.env.get("SUPABASE_URL")!, Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!);

  // O trigger de criptografia mascara config.token como '***': autenticar por config->>token
  // aceitaria o literal '***'. O segredo real só é comparado dentro do banco.
  if (token.trim() === "" || token === "***") {
    return new Response(JSON.stringify({ jsonrpc: "2.0", error: { code: -32001, message: "Token MCP inválido" }, id: null }), {
      status: 403, headers: { ...cors, "Content-Type": "application/json" },
    });
  }

  const { data: verified, error: verifyError } = await admin.rpc("verify_mcp_connection", { p_token: token });
  if (verifyError) {
    console.error("[mcp-server] verify_mcp_connection error:", verifyError.message);
    return new Response(JSON.stringify({ jsonrpc: "2.0", error: { code: -32000, message: "Falha ao validar token MCP" }, id: null }), {
      status: 500, headers: { ...cors, "Content-Type": "application/json" },
    });
  }
  const match = (Array.isArray(verified) ? verified[0] : verified) as
    | { id?: string; created_by?: string | null; allowed_tools?: string[] | null }
    | null
    | undefined;

  if (!match?.id) {
    return new Response(JSON.stringify({ jsonrpc: "2.0", error: { code: -32001, message: "Token MCP inválido" }, id: null }), {
      status: 403, headers: { ...cors, "Content-Type": "application/json" },
    });
  }

  // Null guard: created_by must exist — system-created configs without an owner cannot execute tools
  if (!match.created_by) {
    return new Response(JSON.stringify({ jsonrpc: "2.0", error: { code: -32001, message: "Token configuration invalid" }, id: null }), {
      status: 403, headers: { ...cors, "Content-Type": "application/json" },
    });
  }

  const conn = { id: match.id, created_by: match.created_by };

  // Optional per-connection tool allowlist from config (null = all tools permitted)
  const allowedTools: string[] | null = Array.isArray(match.allowed_tools) && match.allowed_tools.length > 0
    ? match.allowed_tools
    : null;

  const { body: rawBody, error: bodyError } = await guardBody(req, 128 * 1024);
  if (bodyError) return bodyError;

  const parsed = JsonRpcSchema.safeParse(rawBody);
  if (!parsed.success) {
    return new Response(JSON.stringify({
      jsonrpc: "2.0", id: null,
      error: { code: -32600, message: "Invalid Request", data: parsed.error.flatten() },
    }), { status: 400, headers: { ...cors, "Content-Type": "application/json" } });
  }
  const body = parsed.data;

  try {
    let result: unknown;
    switch (body.method) {
      case "initialize":
        result = { protocolVersion: "2024-11-05", capabilities: { tools: {} }, serverInfo: { name: "singu-crm-mcp", version: "1.2.0" } };
        break;
      case "tools/list":
        result = { tools: TOOLS };
        break;
      case "tools/call": {
        const callParsed = ToolsCallSchema.safeParse(body.params ?? {});
        if (!callParsed.success) {
          return new Response(JSON.stringify({
            jsonrpc: "2.0", id: body.id ?? null,
            error: { code: -32602, message: "Invalid params", data: callParsed.error.flatten() },
          }), { headers: { ...cors, "Content-Type": "application/json" } });
        }
        // Enforce per-connection tool allowlist
        if (allowedTools !== null && !allowedTools.includes(callParsed.data.name)) {
          return new Response(JSON.stringify({
            jsonrpc: "2.0", id: body.id ?? null,
            error: { code: -32601, message: "Tool not permitted for this connection" },
          }), { status: 403, headers: { ...cors, "Content-Type": "application/json" } });
        }
        const startedAt = Date.now();
        try {
          result = await callTool(callParsed.data.name, callParsed.data.arguments, admin, conn.created_by);
          await bestEffortWrite(admin.from("mcp_tool_calls").insert({
            connection_id: conn.id,
            tool_name: callParsed.data.name,
            arguments_summary: { keys: Object.keys(callParsed.data.arguments) },
            status: "success",
            latency_ms: Date.now() - startedAt,
          }), "mcp_tool_calls insert error:");
        } catch (toolErr) {
          const message = toolErr instanceof Error ? toolErr.message : "Erro";
          await bestEffortWrite(admin.from("mcp_tool_calls").insert({
            connection_id: conn.id,
            tool_name: callParsed.data.name,
            arguments_summary: { keys: Object.keys(callParsed.data.arguments) },
            status: "error",
            error_message: message.slice(0, 500),
            latency_ms: Date.now() - startedAt,
          }), "mcp_tool_calls error insert error:");
          throw toolErr;
        }
        break;
      }
      case "ping":
        result = {};
        break;
      default:
        return new Response(JSON.stringify({ jsonrpc: "2.0", error: { code: -32601, message: `Método ${body.method} não suportado` }, id: body.id ?? null }), {
          headers: { ...cors, "Content-Type": "application/json" },
        });
    }
    return new Response(JSON.stringify({ jsonrpc: "2.0", id: body.id ?? null, result }), {
      headers: { ...cors, "Content-Type": "application/json" },
    });
  } catch (err) {
    const message = err instanceof Error ? err.message : "Erro";
    return new Response(JSON.stringify({ jsonrpc: "2.0", id: body.id ?? null, error: { code: -32000, message } }), {
      headers: { ...cors, "Content-Type": "application/json" },
    });
  }
});
