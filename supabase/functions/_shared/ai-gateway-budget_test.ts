import { assertEquals } from "https://deno.land/std@0.224.0/assert/mod.ts";
import { checkAiGatewayBudget, userIdFromAuthHeader } from "./aiGatewayBudget.ts";

// MEM-M05: a telemetria do AI Gateway registrava consumo mas nao barrava nada.
// O gate consulta public.check_ai_gateway_budget antes da chamada ao provedor.
//
// O stub abaixo sobe um HTTP local que responde a RPC e aponta SUPABASE_URL para
// ele, entao o helper real roda contra um PostgREST de mentira.
const OPTS = { sanitizeOps: false, sanitizeResources: false };

async function comRpc(resposta: (req: Request) => Response, run: () => Promise<void>) {
  const server = Deno.serve({ port: 0, hostname: "127.0.0.1", onListen() {} }, async req => {
    const url = new URL(req.url);
    if (url.pathname.endsWith("/rpc/check_ai_gateway_budget")) return resposta(req);
    await req.body?.cancel();
    return Response.json([]);
  });
  const urlAntes = Deno.env.get("SUPABASE_URL");
  const keyAntes = Deno.env.get("SUPABASE_SERVICE_ROLE_KEY");
  Deno.env.set("SUPABASE_URL", `http://127.0.0.1:${server.addr.port}`);
  Deno.env.set("SUPABASE_SERVICE_ROLE_KEY", "chave-de-teste");
  try {
    await run();
  } finally {
    if (urlAntes === undefined) Deno.env.delete("SUPABASE_URL");
    else Deno.env.set("SUPABASE_URL", urlAntes);
    if (keyAntes === undefined) Deno.env.delete("SUPABASE_SERVICE_ROLE_KEY");
    else Deno.env.set("SUPABASE_SERVICE_ROLE_KEY", keyAntes);
    await server.shutdown();
  }
}

Deno.test("aiGatewayBudget libera quando a RPC diz que ha saldo", OPTS, async () => {
  const corpo = { allowed: true, used: 2, max_calls: 10, window_minutes: 60 };
  await comRpc(() => Response.json(corpo), async () => {
    const r = await checkAiGatewayBudget("ask-crm");
    assertEquals(r.allowed, true);
    assertEquals(r.used, 2);
    assertEquals(r.maxCalls, 10);
    assertEquals(r.windowMinutes, 60);
  });
});

Deno.test("aiGatewayBudget bloqueia quando a janela estourou", OPTS, async () => {
  const corpo = { allowed: false, used: 10, max_calls: 10, window_minutes: 60 };
  await comRpc(() => Response.json(corpo), async () => {
    const r = await checkAiGatewayBudget("ask-crm");
    assertEquals(r.allowed, false);
    assertEquals(r.used, 10);
  });
});

Deno.test("aiGatewayBudget trata retorno em lista do PostgREST", OPTS, async () => {
  const corpo = [{ allowed: false, used: 5, max_calls: 5, window_minutes: 30 }];
  await comRpc(() => Response.json(corpo), async () => {
    const r = await checkAiGatewayBudget("ask-crm");
    assertEquals(r.allowed, false);
    assertEquals(r.maxCalls, 5);
  });
});

Deno.test("aiGatewayBudget falha aberto quando a RPC responde erro", OPTS, async () => {
  const erro = JSON.stringify({ message: "boom" });
  const cabecalho = { "Content-Type": "application/json" };
  await comRpc(() => new Response(erro, { status: 500, headers: cabecalho }), async () => {
    const r = await checkAiGatewayBudget("ask-crm");
    assertEquals(r.allowed, true);
    assertEquals(r.maxCalls, null);
  });
});
async function comRpcAsync(resposta: (req: Request) => Promise<Response>, run: () => Promise<void>) {
  const server = Deno.serve({ port: 0, hostname: "127.0.0.1", onListen() {} }, async req => {
    const url = new URL(req.url);
    if (url.pathname.endsWith("/rpc/check_ai_gateway_budget")) return resposta(req);
    await req.body?.cancel();
    return Response.json([]);
  });
  const urlAntes = Deno.env.get("SUPABASE_URL");
  const keyAntes = Deno.env.get("SUPABASE_SERVICE_ROLE_KEY");
  Deno.env.set("SUPABASE_URL", `http://127.0.0.1:${server.addr.port}`);
  Deno.env.set("SUPABASE_SERVICE_ROLE_KEY", "chave-de-teste");
  try {
    await run();
  } finally {
    if (urlAntes === undefined) Deno.env.delete("SUPABASE_URL");
    else Deno.env.set("SUPABASE_URL", urlAntes);
    if (keyAntes === undefined) Deno.env.delete("SUPABASE_SERVICE_ROLE_KEY");
    else Deno.env.set("SUPABASE_SERVICE_ROLE_KEY", keyAntes);
    await server.shutdown();
  }
}

Deno.test("aiGatewayBudget envia o usuario e devolve o teto diario", OPTS, async () => {
  const corpos: Record<string, unknown>[] = [];
  const uid = "11111111-1111-4111-8111-111111111111";
  const corpo = {
    allowed: false,
    used: 0,
    max_calls: null,
    window_minutes: null,
    user_used: 500,
    max_calls_per_user_day: 500,
    blocked_by: "user",
  };
  await comRpcAsync(async (req) => {
    corpos.push(await req.json());
    return Response.json([corpo]);
  }, async () => {
    const r = await checkAiGatewayBudget("ask-crm", uid);
    assertEquals(r.allowed, false);
    assertEquals(r.userUsed, 500);
    assertEquals(r.maxCallsPerUserDay, 500);
    assertEquals(r.blockedBy, "user");
    assertEquals(corpos[0]._function_name, "ask-crm");
    assertEquals(corpos[0]._user_id, uid);
  });
});

Deno.test("aiGatewayBudget cai para a assinatura antiga quando _user_id ainda nao existe", OPTS, async () => {
  const corpos: Record<string, unknown>[] = [];
  await comRpcAsync(async (req) => {
    const body = await req.json();
    corpos.push(body);
    if ("_user_id" in body) {
      return Response.json({ code: "PGRST202", message: "Could not find the function" }, { status: 404 });
    }
    return Response.json([{ allowed: true, used: 2, max_calls: 10, window_minutes: 60 }]);
  }, async () => {
    const r = await checkAiGatewayBudget("ask-crm", "11111111-1111-4111-8111-111111111111");
    assertEquals(r.allowed, true);
    assertEquals(r.maxCalls, 10);
    assertEquals(corpos.length, 2);
    assertEquals("_user_id" in corpos[1], false);
  });
});

Deno.test("userIdFromAuthHeader extrai o sub uuid de um JWT de usuario", () => {
  const uid = "22222222-2222-4222-8222-222222222222";
  const enc = (o: unknown) =>
    btoa(JSON.stringify(o)).replace(/\+/g, "-").replace(/\//g, "_").replace(/=+$/, "");
  const jwt = `${enc({ alg: "HS256" })}.${enc({ sub: uid, role: "authenticated" })}.assinatura`;
  assertEquals(userIdFromAuthHeader(`Bearer ${jwt}`), uid);
  assertEquals(userIdFromAuthHeader(`bearer ${jwt}`), uid);
});

Deno.test("userIdFromAuthHeader ignora service_role, anon, chave opaca e token invalido", () => {
  const enc = (o: unknown) =>
    btoa(JSON.stringify(o)).replace(/\+/g, "-").replace(/\//g, "_").replace(/=+$/, "");
  const jwt = (payload: unknown) => `${enc({ alg: "HS256" })}.${enc(payload)}.x`;
  const uid = "22222222-2222-4222-8222-222222222222";
  assertEquals(userIdFromAuthHeader(`Bearer ${jwt({ sub: uid, role: "service_role" })}`), null);
  assertEquals(userIdFromAuthHeader(`Bearer ${jwt({ sub: uid, role: "anon" })}`), null);
  assertEquals(userIdFromAuthHeader("Bearer sb_secret_abc123"), null);
  assertEquals(userIdFromAuthHeader("Bearer nao.e.jwt"), null);
  assertEquals(userIdFromAuthHeader(null), null);
});
