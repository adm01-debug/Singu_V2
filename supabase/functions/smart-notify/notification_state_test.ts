import { assertEquals, assertRejects } from "https://deno.land/std@0.224.0/assert/mod.ts";
import { createClient } from "npm:@supabase/supabase-js@2";
import { sendTrackedNotification } from "../_shared/notification-delivery.ts";
import { withHandler } from "../_shared/edge-test-harness.ts";

type Handler = (request: Request) => Response | Promise<Response>;

Deno.test("reservas ativas ficam em processamento e órfãs exigem reconciliação sem reenvio", async () => {
  const serveDescriptor = Object.getOwnPropertyDescriptor(Deno, "serve");
  const envDescriptor = Object.getOwnPropertyDescriptor(Deno.env, "get");
  const originalFetch = globalThis.fetch;
  const originalError = console.error;
  const user = "11111111-1111-4111-8111-111111111111";
  const contact = "22222222-2222-4222-8222-222222222222";
  const environment: Record<string, string> = {
    SUPABASE_URL: "https://supabase.example.test", SUPABASE_SERVICE_ROLE_KEY: "service-test",
    CRON_SECRET: "cron-test", ZAPP_MENSAGENS_URL: "https://provider.example.test",
    ZAPP_MENSAGENS_SECRET: "0123456789abcdef0123456789abcdef",
  };
  let handler: Handler | undefined;
  let state = "pending";
  let expired = false;
  let claims = 0;
  let sends = 0;
  Object.defineProperty(Deno, "serve", { configurable: true, value: (callback: Handler) => { handler = callback; } });
  Object.defineProperty(Deno.env, "get", { configurable: true, value: (name: string) => environment[name] });
  console.error = () => {};
  globalThis.fetch = (input, options) => {
    const url = new URL(input instanceof Request ? input.url : String(input));
    if (url.hostname === "provider.example.test") { sends++; return Promise.resolve(new Response("{}")); }
    const table = url.pathname.split("/").at(-1);
    if (table === "notification_logs" && options?.method === "PATCH") {
      assertEquals(url.searchParams.get("delivery_status"), "eq.pending");
      assertEquals(url.searchParams.get("claim_expires_at")?.startsWith("lte."), true);
      if (expired && state === "pending") state = "unknown";
      return Promise.resolve(new Response(null, { status: 204 }));
    }
    if (table === "notification_logs" && options?.method === "POST") {
      claims++; return Promise.resolve(new Response(null, { status: 201 }));
    }
    const rows = table === "profiles" ? [{ id: user, first_name: "Teste", email: null, phone: "5511999999999" }]
      : table === "contact_next_actions" ? [{ id: "action-test", action: "Retomar", urgency: "high", contact_id: contact,
        user_id: user, generated_at: new Date().toISOString(), contacts: { first_name: "Pessoa", last_name: "Teste" } }]
      : table === "contact_automation_settings" ? [{ contact_id: contact, escalation_enabled: false, reminder_enabled: true, delay_hours: 24 }]
      : [{ reminder_id: "nba-rem-action-test", channel: "whatsapp", delivery_status: state }];
    return Promise.resolve(new Response(JSON.stringify(rows), { headers: { "Content-Type": "application/json" } }));
  };
  try {
    await import("./index.ts?notification-state");
    if (!handler) throw new Error("Handler não capturado");
    const request = () => new Request("https://edge.example.test/smart-notify", {
      method: "POST", headers: { "x-cron-secret": "cron-test" },
    });
    const active = await handler(request());
    assertEquals(active.status, 202);
    const activeBody = await active.json();
    assertEquals(activeBody.success, false);
    assertEquals(activeBody.status, "processing");
    assertEquals(activeBody.stats.notificationsFailed, 0);
    expired = true;
    assertEquals((await handler(request())).status, 502);
    assertEquals(state, "unknown");
    state = "sent";
    assertEquals((await handler(request())).status, 200);
    assertEquals({ claims, sends }, { claims: 0, sends: 0 });
  } finally {
    globalThis.fetch = originalFetch;
    console.error = originalError;
    if (serveDescriptor) Object.defineProperty(Deno, "serve", serveDescriptor);
    if (envDescriptor) Object.defineProperty(Deno.env, "get", envDescriptor);
  }
});

Deno.test("405, 413 e 415 liberam somente a reserva rejeitada para uma nova tentativa", async () => {
  for (const status of [405, 413, 415]) {
    let state: "pending" | "rejected" | "sent" | null = null;
    let expiry: unknown;
    let token: string | null = null;
    let sends = 0;
    const methods: string[] = [];
    const client = createClient("https://supabase.example.test", "service-test", { auth: { persistSession: false, autoRefreshToken: false }, global: { fetch: (input, init) => {
      const url = new URL(input instanceof Request ? input.url : String(input));
      methods.push(init?.method ?? "GET");
      if (init?.method === "GET") {
        return Promise.resolve(new Response(JSON.stringify([{ delivery_status: state }]), {
          headers: { "Content-Type": "application/json" },
        }));
      }
      const body = JSON.parse(String(init?.body)) as {
        delivery_status: "pending" | "rejected" | "sent";
        claim_expires_at?: string;
        claim_token?: string;
      };
      if (init?.method === "POST") {
        if (state) return Promise.resolve(new Response(JSON.stringify({ code: "23505" }), { status: 409 }));
        state = "pending";
        expiry = body.claim_expires_at;
        token = body.claim_token ?? null;
        return Promise.resolve(new Response(null, { status: 201 }));
      }
      assertEquals(init?.method, "PATCH");
      assertEquals(url.searchParams.get("user_id"), "eq.user");
      if (body.delivery_status === "pending") {
        assertEquals(url.searchParams.get("delivery_status"), "eq.rejected");
        if (state !== "rejected") return Promise.resolve(new Response("[]"));
        token = body.claim_token ?? null;
        expiry = body.claim_expires_at;
      } else {
        assertEquals(url.searchParams.get("claim_token"), `eq.${token}`);
      }
      state = body.delivery_status;
      return Promise.resolve(new Response(JSON.stringify({ id: "notification-test" }), {
        headers: { "Content-Type": "application/json" },
      }));
    } } });
    const delivery = { reminder_id: "local", user_id: "user", contact_id: "contact", channel: "whatsapp" as const };
    await assertRejects(() => sendTrackedNotification(client, delivery, () => {
      sends++;
      return Promise.resolve(new Response(null, { status }));
    }), Error, `Entrega rejeitada: HTTP ${status}`);
    assertEquals(state, "rejected");
    assertEquals(typeof expiry, "string");
    const rejectedToken = token;
    assertEquals(await sendTrackedNotification(client, delivery, () => {
      sends++;
      assertEquals(token === rejectedToken, false);
      return Promise.resolve(new Response());
    }), "sent");
    assertEquals(state, "sent");
    assertEquals(await sendTrackedNotification(client, delivery, () => {
      sends++;
      return Promise.resolve(new Response());
    }), "skipped");
    assertEquals(sends, 2);
    assertEquals(methods.includes("DELETE"), false);
  }
});

const responsavel = "11111111-1111-4111-8111-111111111111";
const gestor = "33333333-3333-4333-8333-333333333333";
const contato = "22222222-2222-4222-8222-222222222222";

/** Escalonamento de uma acao atrasada: quem recebe e o gestor, entao valem as preferencias dele. */
async function rodar(canaisDoGestor: string[]) {
  const envios: string[] = [];
  let reservas = 0;
  let silenciados = -1;
  await withHandler("smart-notify", async (req) => {
    const path = new URL(req.url).pathname;
    if (path === "/zapp") {
      const corpo = await req.json() as { recipients: Array<{ phone: string }> };
      envios.push(corpo.recipients[0].phone);
      return Response.json({});
    }
    if (path === "/rest/v1/notification_logs") {
      if (req.method === "POST") {
        reservas++;
        return new Response(null, { status: 201 });
      }
      if (req.method === "PATCH") return Response.json([{ id: "log-1" }]);
      return Response.json([]);
    }
    if (path === "/rest/v1/profiles") {
      return Response.json([
        { id: responsavel, first_name: "Ana", phone: "5511911111111" },
        { id: gestor, first_name: "Bia", phone: "5511922222222" },
      ]);
    }
    if (path === "/rest/v1/user_roles") return Response.json([{ user_id: gestor, role: "admin" }]);
    if (path === "/rest/v1/notification_preferences") {
      return Response.json([
        // O responsavel desligou o WhatsApp: nao interfere no aviso que vai ao gestor.
        { user_id: responsavel, enabled_channels: ["in_app"], quiet_hours_start: 0, quiet_hours_end: 0, weekend_silence: false },
        { user_id: gestor, enabled_channels: canaisDoGestor, quiet_hours_start: 0, quiet_hours_end: 0, weekend_silence: false },
      ]);
    }
    if (path === "/rest/v1/contact_next_actions") {
      return Response.json([{ id: "acao-1", action: "Retomar", urgency: "high", contact_id: contato, user_id: responsavel,
        generated_at: new Date(Date.now() - 48 * 3600 * 1000).toISOString(), contacts: { first_name: "Pessoa", last_name: "Teste" } }]);
    }
    if (path === "/rest/v1/contact_automation_settings") {
      return Response.json([{ contact_id: contato, escalation_enabled: true, escalation_role: "admin", reminder_enabled: false, delay_hours: 24 }]);
    }
    return Response.json([]);
  }, async (submit) => {
    const resposta = await submit({}, { "x-cron-secret": "cron-teste" });
    assertEquals(resposta.status, 200);
    silenciados = (await resposta.json()).stats.notificationsSilenced;
  }, false, (base) => ({ ZAPP_MENSAGENS_URL: `${base}/zapp`, ZAPP_MENSAGENS_SECRET: "0123456789abcdef0123456789abcdef" }));
  return { envios, reservas, silenciados };
}

Deno.test("smart-notify não envia nem reserva quando o destinatário desligou o WhatsApp", async () => {
  assertEquals(await rodar(["in_app"]), { envios: [], reservas: 0, silenciados: 1 });
});

Deno.test("smart-notify envia quando o destinatário mantém o WhatsApp ligado", async () => {
  assertEquals(await rodar(["whatsapp"]), { envios: ["5511922222222"], reservas: 1, silenciados: 0 });
});
