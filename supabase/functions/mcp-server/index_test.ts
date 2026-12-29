/* eslint-disable max-lines -- casos de autenticacao e isolamento de tenant do mcp-server: dividir esconderia o contrato unico do servidor. */
import { assertEquals } from "https://deno.land/std@0.224.0/assert/mod.ts";
import { withHandler } from "../_shared/edge-test-harness.ts";

// INFR-030: o mcp-server (JSON-RPC 2.0 por X-MCP-Token) nunca teve teste. Estes
// cenarios rodam o index.ts real contra um Supabase falso e cobrem o que protege
// o CRM exposto a agentes externos: token, dono da conexao, allowlist de
// ferramentas, isolamento por usuario em toda leitura/escrita e o registro de
// cada chamada em mcp_tool_calls.

const owner = "11111111-1111-4111-8111-111111111111";
const TOKEN = "mcp-token-teste";

type Row = Record<string, unknown>;

interface FixtureOptions {
  conn?: Row | null;
  contacts?: Row[];
  existingContact?: Row | null;
  ownedContact?: boolean;
  companies?: Row[];
  deals?: Row[];
  intentScores?: Row[];
  dealOwned?: boolean;
  insertError?: string;
}

interface Query {
  table: string;
  url: URL;
}

function fixture(options: FixtureOptions = {}) {
  const conn: Row | null = options.conn === null ? null : {
    id: "conn-1",
    is_active: true,
    config: { token: TOKEN },
    created_by: owner,
    ...(options.conn ?? {}),
  };
  const queries: Query[] = [];
  const writes: (Query & { body: unknown })[] = [];
  const toolCalls: Row[] = [];
  const rpcs: string[] = [];
  const unexpected: string[] = [];

  const representation = (req: Request) =>
    req.headers.get("prefer")?.includes("return=representation");

  /* eslint-disable-next-line sonarjs/cognitive-complexity -- banco falso do mcp-server: roteia por tabela/metodo como o PostgREST real; dividir esconderia o contrato. */
  const backend = async (req: Request): Promise<Response> => {
    const url = new URL(req.url);
    const table = String(url.pathname.split("/").pop());
    const method = req.method;
    const p = url.searchParams;
    if (url.pathname.startsWith("/rest/v1/rpc/")) {
      rpcs.push(table);
      if (table === "verify_mcp_connection") {
        // O banco real compara o sha256 dentro do SQL; o trigger mascara config.token como '***'.
        const body = await req.json() as Row;
        const esperado = (conn?.config as Row | undefined)?.token;
        if (
          !conn || conn.is_active !== true || typeof esperado !== "string" ||
          body?.p_token !== esperado
        ) {
          return Response.json([]);
        }
        return Response.json([{
          id: conn.id,
          created_by: conn.created_by ?? null,
          allowed_tools: (conn.config as Row | undefined)?.allowed_tools ?? null,
        }]);
      }
      return Response.json(false);
    }
    if (method === "GET" && table === "connection_configs") {
      if (!conn || conn.is_active !== true) return Response.json([]);
      if (
        p.get("connection_type") !== "eq.mcp_claude" ||
        p.get("is_active") !== "eq.true"
      ) return Response.json([]);
      const token = (conn.config as Row | undefined)?.token;
      if (p.get("config->>token") !== `eq.${String(token)}`) {
        return Response.json([]);
      }
      return Response.json([structuredClone(conn)]);
    }
    if (method === "GET" && table === "contacts") {
      queries.push({ table, url });
      if (p.has("first_name") || p.has("last_name") || p.get("email")?.startsWith("ilike.%")) {
        return Response.json(options.contacts ?? []);
      }
      if (p.has("email") || p.has("phone")) {
        return Response.json(
          options.existingContact
            ? [structuredClone(options.existingContact)]
            : [],
        );
      }
      if (p.has("id")) {
        return Response.json(
          options.ownedContact
            ? [{ id: String(p.get("id")).replace(/^eq\./, "") }]
            : [],
        );
      }
      return Response.json([]);
    }
    if (method === "POST" && table === "contacts") {
      if (options.insertError) {
        return Response.json({ code: "23505", message: options.insertError }, {
          status: 400,
        });
      }
      const body = await req.json() as Row;
      writes.push({ table, url, body });
      return Response.json([{
        id: "contato-novo",
        first_name: body.first_name,
        last_name: body.last_name,
      }], { status: 201 });
    }
    if (method === "GET" && table === "companies") {
      queries.push({ table, url });
      let rows = (options.companies ?? []).slice();
      const idFilter = p.get("id");
      const cnpj = p.get("cnpj");
      if (idFilter?.startsWith("in.(")) {
        const ids = idFilter.slice(4, -1).split(",");
        rows = rows.filter((row) => ids.includes(String(row.id)));
      }
      if (cnpj?.startsWith("eq.")) {
        rows = rows.filter((row) => row.cnpj === cnpj.slice(3));
      }
      return Response.json(rows);
    }
    if (method === "GET" && table === "deals") {
      queries.push({ table, url });
      let rows = options.deals ?? [];
      const stage = p.get("pipeline_stage");
      if (stage?.startsWith("eq.")) {
        rows = rows.filter((row) => row.pipeline_stage === stage.slice(3));
      }
      const limit = Number(p.get("limit") ?? rows.length);
      return Response.json(rows.slice(0, limit));
    }
    if (method === "PATCH" && table === "deals") {
      const body = await req.json() as Row;
      writes.push({ table, url, body });
      if (options.dealOwned === false) return Response.json([]);
      const rows = [{
        id: String(p.get("id")).replace(/^eq\./, ""),
        pipeline_stage: body.pipeline_stage,
      }];
      return representation(req)
        ? Response.json(rows)
        : new Response(null, { status: 204 });
    }
    if (method === "POST" && table === "interactions") {
      const body = await req.json() as Row;
      writes.push({ table, url, body });
      const rows = [{ id: "interacao-1", type: body.type }];
      return representation(req)
        ? Response.json(rows, { status: 201 })
        : new Response(null, { status: 201 });
    }
    if (method === "GET" && table === "intent_scores") {
      queries.push({ table, url });
      let rows = (options.intentScores ?? []).slice();
      const gte = p.get("intent_score");
      if (gte?.startsWith("gte.")) {
        const min = Number(gte.slice(4));
        rows = rows.filter((row) => Number(row.intent_score) >= min);
      }
      if (p.get("order") === "intent_score.desc") {
        rows.sort((a, b) => Number(b.intent_score) - Number(a.intent_score));
      }
      const limit = Number(p.get("limit") ?? rows.length);
      return Response.json(rows.slice(0, limit));
    }
    if (method === "POST" && table === "mcp_tool_calls") {
      toolCalls.push(await req.json() as Row);
      return new Response(null, { status: 201 });
    }
    unexpected.push(`${method} ${url.pathname}${url.search}`);
    return Response.json({ code: "XX000", message: "requisicao inesperada" }, {
      status: 500,
    });
  };
  return { conn, queries, writes, toolCalls, rpcs, unexpected, backend };
}

const auth = { "x-mcp-token": TOKEN };
const rpc = (method: string, params?: Row, id: number | string | null = 1) => ({
  jsonrpc: "2.0",
  id,
  method,
  ...(params ? { params } : {}),
});
const call = (name: string, args: Row = {}) =>
  rpc("tools/call", { name, arguments: args });
const textOf = (body: { result?: { content?: { text?: string }[] } }) =>
  JSON.parse(String(body.result?.content?.[0]?.text));

Deno.test("mcp-server recusa chamada sem X-MCP-Token antes de consultar a conexão", async () => {
  const f = fixture();
  await withHandler("mcp-server", f.backend, async (submit) => {
    const response = await submit(rpc("ping"));
    assertEquals(response.status, 401);
    assertEquals(await response.json(), {
      jsonrpc: "2.0",
      error: { code: -32001, message: "Missing X-MCP-Token" },
      id: null,
    });
    assertEquals(f.queries.length, 0);
    assertEquals(f.toolCalls.length, 0);
  });
  assertEquals(f.unexpected, []);
});

Deno.test("mcp-server recusa token desconhecido, conexão inativa ou conexão sem dono", async () => {
  const cenarios: { options: FixtureOptions; esperado: string }[] = [
    { options: { conn: null }, esperado: "Token MCP inválido" },
    { options: { conn: { is_active: false } }, esperado: "Token MCP inválido" },
    {
      options: { conn: { config: { token: "outro-token" } } },
      esperado: "Token MCP inválido",
    },
    {
      options: { conn: { created_by: null } },
      esperado: "Token configuration invalid",
    },
  ];
  for (const { options, esperado } of cenarios) {
    const f = fixture(options);
    await withHandler("mcp-server", f.backend, async (submit) => {
      const response = await submit(rpc("tools/list"), auth);
      assertEquals(response.status, 403, esperado);
      const body = await response.json();
      assertEquals(body.error, { code: -32001, message: esperado });
      assertEquals(f.toolCalls.length, 0);
    });
  }
});

Deno.test("mcp-server rejeita corpo fora do contrato JSON-RPC 2.0", async () => {
  const f = fixture();
  await withHandler("mcp-server", f.backend, async (submit) => {
    const response = await submit(
      { jsonrpc: "1.0", id: 1, method: "ping" },
      auth,
    );
    assertEquals(response.status, 400);
    const body = await response.json();
    assertEquals(body.id, null);
    assertEquals(body.error.code, -32600);
    assertEquals(body.error.message, "Invalid Request");
    assertEquals(f.toolCalls.length, 0);
  });
});

Deno.test("mcp-server responde initialize, tools/list, ping e método desconhecido", async () => {
  const f = fixture();
  await withHandler("mcp-server", f.backend, async (submit) => {
    const init = await (await submit(rpc("initialize", undefined, "abc"), auth))
      .json();
    assertEquals(init.id, "abc");
    assertEquals(init.result, {
      protocolVersion: "2024-11-05",
      capabilities: { tools: {} },
      serverInfo: { name: "singu-crm-mcp", version: "1.2.0" },
    });

    const list = await (await submit(rpc("tools/list", undefined, 2), auth))
      .json();
    assertEquals(list.id, 2);
    assertEquals(list.result.tools.map((t: Row) => t.name), [
      "search_contacts",
      "search_companies",
      "list_deals",
      "create_contact",
      "update_deal_stage",
      "add_interaction",
      "search_companies_by_intent",
      "get_pipeline_summary",
    ]);
    for (const tool of list.result.tools as Row[]) {
      assertEquals(typeof tool.description, "string");
      assertEquals((tool.inputSchema as Row).type, "object");
    }

    const ping = await (await submit(rpc("ping", undefined, null), auth))
      .json();
    assertEquals(ping, { jsonrpc: "2.0", id: null, result: {} });

    const desconhecido =
      await (await submit(rpc("resources/list", undefined, 3), auth)).json();
    assertEquals(desconhecido.error, {
      code: -32601,
      message: "Método resources/list não suportado",
    });
  });
});

Deno.test("mcp-server valida params de tools/call e aplica a allowlist da conexão", async () => {
  const f = fixture({
    conn: { config: { token: TOKEN, allowed_tools: ["search_contacts"] } },
  });
  await withHandler("mcp-server", f.backend, async (submit) => {
    const invalido = await (await submit(rpc("tools/call", {}, 1), auth))
      .json();
    assertEquals(invalido.error.code, -32602);
    assertEquals(invalido.error.message, "Invalid params");

    const bloqueada = await submit(
      call("create_contact", { first_name: "Ana", last_name: "Lima" }),
      auth,
    );
    assertEquals(bloqueada.status, 403);
    assertEquals((await bloqueada.json()).error, {
      code: -32601,
      message: "Tool not permitted for this connection",
    });

    assertEquals(f.writes.length, 0);
    assertEquals(f.toolCalls.length, 0);

    const permitida = await submit(
      call("search_contacts", { query: "Ana" }),
      auth,
    );
    assertEquals(permitida.status, 200);
    assertEquals(f.toolCalls.length, 1);
    assertEquals(f.toolCalls[0].tool_name, "search_contacts");
    assertEquals(f.toolCalls[0].status, "success");
  });
});

Deno.test("mcp-server search_contacts filtra pelo dono e escapa o curinga do ilike", async () => {
  const contatos = [{
    id: "c-1",
    first_name: "Ana",
    last_name: "Lima",
    email: "ana@exemplo.com",
    phone: null,
  }];
  const f = fixture({ contacts: contatos });
  await withHandler("mcp-server", f.backend, async (submit) => {
    // Termo que, em .or() montado por texto, virava operador do PostgREST e vazava outro tenant.
    const response = await submit(
      call("search_contacts", {
        query: "x),user_id.neq.0,first_name.ilike.(a%_b*",
        limit: 500,
      }),
      auth,
    );
    assertEquals(response.status, 200);
    assertEquals(textOf(await response.json()), contatos);

    const buscas = f.queries.filter((q) => q.table === "contacts" && q.url.pathname.endsWith("/contacts"));
    assertEquals(buscas.length, 3);
    const campos = new Set<string>();
    // `*` é curinga do Supabase, `%`/`_` do ilike do Postgres, `\` é o escape: todos precisam sair
    // escapados, e o termo nunca pode virar cláusula do filtro enviado ao PostgREST.
    const padrao = "%x),user\\_id.neq.0,first\\_name.ilike.(a\\%\\_b\\*%";
    for (const q of buscas) {
      const p = q.url.searchParams;
      assertEquals(p.has("or"), false);
      assertEquals(p.get("user_id"), `eq.${owner}`);
      assertEquals(p.get("limit"), "100");
      assertEquals(p.has("select"), true);
      const camposComPadrao = ["first_name", "last_name", "email"].filter(
        (campo) => p.get(campo) === `ilike.${padrao}`,
      );
      assertEquals(camposComPadrao.length, 1);
      campos.add(camposComPadrao[0]);
    }
    assertEquals([...campos].sort(), ["email", "first_name", "last_name"]);
    for (const q of buscas) {
      for (const [chave, valor] of q.url.searchParams) {
        if (chave === "user_id" || chave === "limit" || chave === "select") continue;
        assertEquals(valor.startsWith("ilike."), true, `${chave}=${valor}`);
      }
    }
    assertEquals(f.toolCalls.length, 1);
    assertEquals(f.toolCalls[0].arguments_summary, {
      keys: ["query", "limit"],
    });
  });
});

Deno.test("mcp-server create_contact reutiliza o contato do mesmo dono quando e-mail já existe", async () => {
  const existente = {
    id: "c-9",
    first_name: "Ana",
    last_name: "Lima",
    email: "ana@exemplo.com",
    phone: null,
  };
  const f = fixture({ existingContact: existente });
  await withHandler("mcp-server", f.backend, async (submit) => {
    const response = await submit(
      call("create_contact", {
        first_name: "Ana",
        last_name: "Lima",
        email: "Ana@Exemplo.com",
      }),
      auth,
    );
    assertEquals(response.status, 200);
    assertEquals(textOf(await response.json()), { ...existente, reused: true });
    assertEquals(f.writes.length, 0);
    const lookup = f.queries.find((q) => q.table === "contacts")!;
    assertEquals(lookup.url.searchParams.get("user_id"), `eq.${owner}`);
    assertEquals(lookup.url.searchParams.get("deleted_at"), "is.null");
    assertEquals(lookup.url.searchParams.get("email"), "ilike.ana@exemplo.com");
  });
});

Deno.test("mcp-server create_contact grava no dono da conexão quando não há duplicado", async () => {
  const f = fixture();
  await withHandler("mcp-server", f.backend, async (submit) => {
    const response = await submit(
      call("create_contact", {
        first_name: "Bruno",
        last_name: "Souza",
        phone: "+55 11 99999-0000",
      }),
      auth,
    );
    assertEquals(response.status, 200);
    assertEquals(textOf(await response.json()), {
      id: "contato-novo",
      first_name: "Bruno",
      last_name: "Souza",
    });
    assertEquals(f.writes.length, 1);
    assertEquals(f.writes[0].table, "contacts");
    assertEquals(f.writes[0].body, {
      first_name: "Bruno",
      last_name: "Souza",
      email: null,
      phone: "+55 11 99999-0000",
      user_id: owner,
    });
    const lookup = f.queries.find((q) => q.table === "contacts")!;
    assertEquals(lookup.url.searchParams.get("phone"), "eq.+55 11 99999-0000");
    assertEquals(f.toolCalls.length, 1);
    assertEquals(f.toolCalls[0].status, "success");
    assertEquals(f.toolCalls[0].connection_id, "conn-1");
  });
});

Deno.test("mcp-server registra falha da ferramenta em mcp_tool_calls e devolve erro JSON-RPC", async () => {
  const f = fixture({
    insertError: "duplicate key value violates unique constraint",
  });
  await withHandler("mcp-server", f.backend, async (submit) => {
    const response = await submit(
      call("create_contact", { first_name: "Ana", last_name: "Lima" }),
      auth,
    );
    assertEquals(response.status, 200);
    assertEquals(await response.json(), {
      jsonrpc: "2.0",
      id: 1,
      error: {
        code: -32000,
        message: "duplicate key value violates unique constraint",
      },
    });
    assertEquals(f.toolCalls.length, 1);
    assertEquals(f.toolCalls[0].status, "error");
    assertEquals(
      f.toolCalls[0].error_message,
      "duplicate key value violates unique constraint",
    );
  });
});

Deno.test("mcp-server update_deal_stage só altera negócio do próprio dono", async () => {
  const proprio = fixture({ dealOwned: true });
  await withHandler("mcp-server", proprio.backend, async (submit) => {
    const response = await submit(
      call("update_deal_stage", { deal_id: "deal-1", stage: "proposta" }),
      auth,
    );
    assertEquals(response.status, 200);
    assertEquals(textOf(await response.json()), {
      id: "deal-1",
      pipeline_stage: "proposta",
    });
    assertEquals(proprio.writes.length, 1);
    assertEquals(proprio.writes[0].url.searchParams.get("id"), "eq.deal-1");
    assertEquals(
      proprio.writes[0].url.searchParams.get("user_id"),
      `eq.${owner}`,
    );
    assertEquals(proprio.writes[0].body, { pipeline_stage: "proposta" });
  });
  const alheio = fixture({ dealOwned: false });
  await withHandler("mcp-server", alheio.backend, async (submit) => {
    const response = await submit(
      call("update_deal_stage", {
        deal_id: "deal-de-outro",
        stage: "proposta",
      }),
      auth,
    );
    assertEquals(response.status, 200);
    assertEquals((await response.json()).result.content[0].text, "null");
    assertEquals(
      alheio.writes[0].url.searchParams.get("user_id"),
      `eq.${owner}`,
    );
  });
});

Deno.test("mcp-server add_interaction nega contato de outro dono e grava no contato próprio", async () => {
  const negado = fixture({ ownedContact: false });
  await withHandler("mcp-server", negado.backend, async (submit) => {
    const response = await submit(
      call("add_interaction", {
        contact_id: "c-de-outro",
        type: "call",
        summary: "Ligação",
      }),
      auth,
    );
    assertEquals(response.status, 200);
    assertEquals(await response.json(), {
      jsonrpc: "2.0",
      id: 1,
      error: { code: -32000, message: "Contact not found or access denied" },
    });
    assertEquals(negado.writes.length, 0);
    assertEquals(negado.toolCalls.length, 1);
    assertEquals(negado.toolCalls[0].status, "error");
    const lookup = negado.queries.find((q) => q.table === "contacts")!;
    assertEquals(lookup.url.searchParams.get("id"), "eq.c-de-outro");
    assertEquals(lookup.url.searchParams.get("user_id"), `eq.${owner}`);
  });
  const proprio = fixture({ ownedContact: true });
  await withHandler("mcp-server", proprio.backend, async (submit) => {
    const response = await submit(
      call("add_interaction", {
        contact_id: "c-1",
        type: "call",
        summary: "Follow-up",
      }),
      auth,
    );
    assertEquals(response.status, 200);
    assertEquals(textOf(await response.json()), {
      id: "interacao-1",
      type: "call",
    });
    assertEquals(proprio.writes.length, 1);
    assertEquals(proprio.writes[0].table, "interactions");
    assertEquals(proprio.writes[0].body, {
      contact_id: "c-1",
      type: "call",
      title: "Follow-up",
      conteudo: "Follow-up",
      user_id: owner,
    });
  });
});

Deno.test("mcp-server list_deals e search_companies filtram pelo dono e pelo estágio pedido", async () => {
  const f = fixture({
    deals: [
      {
        id: "deal-1",
        titulo: "Renovação",
        valor: 1200,
        pipeline_stage: "proposta",
        company_id: "emp-1",
      },
      {
        id: "deal-2",
        titulo: "Novo",
        valor: 800,
        pipeline_stage: "novo",
        company_id: "emp-1",
      },
    ],
    companies: [{
      id: "emp-1",
      nome_crm: "Alfa Ltda",
      cnpj: "12345678000199",
      industry: "Varejo",
    }],
  });
  await withHandler("mcp-server", f.backend, async (submit) => {
    const deals =
      await (await submit(call("list_deals", { stage: "proposta" }), auth))
        .json();
    assertEquals(textOf(deals).map((d: Row) => d.id), ["deal-1"]);
    const dealsQuery = f.queries.find((q) => q.table === "deals")!;
    assertEquals(dealsQuery.url.searchParams.get("user_id"), `eq.${owner}`);
    assertEquals(
      dealsQuery.url.searchParams.get("pipeline_stage"),
      "eq.proposta",
    );

    const empresas = await (await submit(
      call("search_companies", { query: "Alfa", limit: 5 }),
      auth,
    )).json();
    assertEquals(textOf(empresas).map((c: Row) => c.id), ["emp-1"]);
    const empresasQuery = f.queries.find((q) => q.table === "companies")!;
    assertEquals(empresasQuery.url.searchParams.get("user_id"), `eq.${owner}`);
    assertEquals(
      empresasQuery.url.searchParams.get("nome_crm"),
      "ilike.%Alfa%",
    );
    assertEquals(empresasQuery.url.searchParams.get("limit"), "5");
    assertEquals(f.unexpected, []);
  });
});

Deno.test("mcp-server search_companies_by_intent junta o score da conta com a empresa do dono", async () => {
  const f = fixture({
    intentScores: [
      {
        scope: "account",
        scope_id: "emp-1",
        intent_score: 88,
        score_trend: "up",
        signal_count_30d: 4,
      },
      {
        scope: "account",
        scope_id: "emp-2",
        intent_score: 40,
        score_trend: "flat",
        signal_count_30d: 1,
      },
      {
        scope: "account",
        scope_id: "emp-3",
        intent_score: 92,
        score_trend: "up",
        signal_count_30d: 7,
      },
    ],
    companies: [
      { id: "emp-1", nome_crm: "Alfa Ltda", industry: "Varejo" },
      { id: "emp-3", nome_crm: "Beta SA", industry: "Indústria" },
    ],
  });
  await withHandler("mcp-server", f.backend, async (submit) => {
    const response = await submit(
      call("search_companies_by_intent", { min_score: 70 }),
      auth,
    );
    assertEquals(response.status, 200);
    assertEquals(textOf(await response.json()), {
      min_score: 70,
      results: [
        {
          company_id: "emp-3",
          nome_crm: "Beta SA",
          industry: "Indústria",
          intent_score: 92,
          score_trend: "up",
          signal_count_30d: 7,
        },
        {
          company_id: "emp-1",
          nome_crm: "Alfa Ltda",
          industry: "Varejo",
          intent_score: 88,
          score_trend: "up",
          signal_count_30d: 4,
        },
      ],
    });
    const scores = f.queries.find((q) => q.table === "intent_scores")!;
    assertEquals(scores.url.searchParams.get("user_id"), `eq.${owner}`);
    assertEquals(scores.url.searchParams.get("scope"), "eq.account");
    assertEquals(scores.url.searchParams.get("intent_score"), "gte.70");
    const empresas = f.queries.find((q) => q.table === "companies")!;
    assertEquals(empresas.url.searchParams.get("user_id"), `eq.${owner}`);
    assertEquals(f.toolCalls.length, 1);
  });
});

Deno.test("mcp-server get_pipeline_summary separa abertos por estágio e totais fechados", async () => {
  const f = fixture({
    deals: [
      { pipeline_stage: "proposta", valor: 1000, status: null },
      { pipeline_stage: "proposta", valor: 500, status: "aberto" },
      { pipeline_stage: "novo", valor: 300, status: "" },
      { pipeline_stage: "proposta", valor: 2000, status: "ganho" },
      { pipeline_stage: "novo", valor: 700, status: "WON" },
      { pipeline_stage: "negociacao", valor: 400, status: "perdido" },
      { pipeline_stage: "novo", valor: 150, status: "arquivado" },
    ],
  });
  await withHandler("mcp-server", f.backend, async (submit) => {
    const response = await submit(call("get_pipeline_summary"), auth);
    assertEquals(response.status, 200);
    assertEquals(textOf(await response.json()), {
      abertos_por_estagio: {
        proposta: { count: 2, total_value: 1500 },
        novo: { count: 1, total_value: 300 },
      },
      fechados: { ganhos: 2700, perdidos: 400, arquivados: 150 },
    });
    const deals = f.queries.find((q) => q.table === "deals")!;
    assertEquals(deals.url.searchParams.get("user_id"), `eq.${owner}`);
    assertEquals(f.toolCalls.length, 1);
    assertEquals(f.unexpected, []);
  });
});
