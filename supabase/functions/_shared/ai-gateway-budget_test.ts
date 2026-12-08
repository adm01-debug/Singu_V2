import { assertEquals } from "https://deno.land/std@0.224.0/assert/mod.ts";
import { checkAiGatewayBudget } from "./aiGatewayBudget.ts";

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