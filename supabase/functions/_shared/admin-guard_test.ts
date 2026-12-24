/**
 * SEGU-176 — garante que o caminho JWT das edges de efeito global exige admin.
 *
 * Roda com:
 *   deno test --allow-net --allow-env supabase/functions/_shared/admin-guard_test.ts
 */
import { assertEquals } from "https://deno.land/std@0.224.0/assert/mod.ts";
import { assertInstanceOf } from "https://deno.land/std@0.224.0/assert/assert_instance_of.ts";
import { requireCronSecretOrAdmin } from "./admin-guard.ts";

const USUARIO = "11111111-1111-4111-8111-111111111111";

/** `sub` no token do chamador. A chave service_role nao e JWT de usuario: nao tem `sub`. */
function temSub(req: Request): boolean {
  const payload = (req.headers.get("authorization") ?? "").replace("Bearer ", "").split(".")[1];
  if (!payload) return false;
  try {
    return typeof (JSON.parse(atob(payload)) as { sub?: unknown }).sub === "string";
  } catch {
    return false;
  }
}

/**
 * Sobe um Supabase de mentira: /auth/v1/user devolve o usuário e as duas RPCs de papel
 * respondem como o banco responde de verdade (migration 20261204120000):
 * `has_role` é SECURITY INVOKER e só fala sobre o dono do JWT — sem claim `sub`
 * (service_role) auth.uid() é NULL e ela devolve false para qualquer alvo;
 * `has_role_interno` é SECURITY DEFINER e responde sobre o alvo.
 */
function supabaseFalso(ehAdmin: boolean) {
  const chamadas: string[] = [];
  const server = Deno.serve({ hostname: "127.0.0.1", port: 0, onListen: () => {} }, (req) => {
    const { pathname } = new URL(req.url);
    chamadas.push(pathname);
    if (pathname === "/auth/v1/user") return Response.json({ id: USUARIO });
    if (pathname === "/rest/v1/rpc/has_role") return Response.json(temSub(req) && ehAdmin);
    if (pathname === "/rest/v1/rpc/has_role_interno") return Response.json(ehAdmin);
    return new Response("not found", { status: 404 });
  });
  return { server, chamadas, base: `http://127.0.0.1:${server.addr.port}` };
}

async function comAmbiente(
  ehAdmin: boolean,
  corpo: (ctx: { chamadas: string[] }) => Promise<void>,
) {
  const anterior = {
    url: Deno.env.get("SUPABASE_URL"),
    anon: Deno.env.get("SUPABASE_ANON_KEY"),
    service: Deno.env.get("SUPABASE_SERVICE_ROLE_KEY"),
    cron: Deno.env.get("CRON_SECRET"),
  };
  const { server, chamadas, base } = supabaseFalso(ehAdmin);
  Deno.env.set("SUPABASE_URL", base);
  Deno.env.set("SUPABASE_ANON_KEY", "anon-de-teste");
  Deno.env.set("SUPABASE_SERVICE_ROLE_KEY", "service-de-teste");
  Deno.env.set("CRON_SECRET", "segredo-do-cron");
  try {
    await corpo({ chamadas });
  } finally {
    await server.shutdown();
    for (const [nome, valor] of [
      ["SUPABASE_URL", anterior.url],
      ["SUPABASE_ANON_KEY", anterior.anon],
      ["SUPABASE_SERVICE_ROLE_KEY", anterior.service],
      ["CRON_SECRET", anterior.cron],
    ] as const) {
      if (valor === undefined) Deno.env.delete(nome);
      else Deno.env.set(nome, valor);
    }
  }
}

function pedido(headers: Record<string, string>) {
  return new Request("https://edge.teste/run", { method: "POST", headers });
}

Deno.test("x-cron-secret válido passa sem userId (execução agendada)", async () => {
  await comAmbiente(false, async () => {
    const r = await requireCronSecretOrAdmin(pedido({ "x-cron-secret": "segredo-do-cron" }));
    assertEquals(r, { ok: true });
  });
});

Deno.test("JWT de admin passa e devolve o userId", async () => {
  await comAmbiente(true, async ({ chamadas }) => {
    const r = await requireCronSecretOrAdmin(pedido({ Authorization: "Bearer jwt-do-admin" }));
    assertEquals(r, { ok: true, userId: USUARIO });
    assertEquals(chamadas.includes("/rest/v1/rpc/has_role_interno"), true);
  });
});

Deno.test("JWT de usuário comum é recusado com 403", async () => {
  await comAmbiente(false, async () => {
    const r = await requireCronSecretOrAdmin(pedido({ Authorization: "Bearer jwt-comum" }));
    assertInstanceOf(r, Response);
    assertEquals(r.status, 403);
  });
});

Deno.test("sem credencial alguma é 401", async () => {
  await comAmbiente(true, async () => {
    const r = await requireCronSecretOrAdmin(pedido({}));
    assertInstanceOf(r, Response);
    assertEquals(r.status, 401);
  });
});

Deno.test("cron secret errado cai no caminho JWT e é recusado", async () => {
  await comAmbiente(false, async () => {
    const r = await requireCronSecretOrAdmin(pedido({ "x-cron-secret": "errado" }));
    assertInstanceOf(r, Response);
    assertEquals(r.status, 401);
  });
});
