/**
 * Contratos do Web Push (F/S6): leitura do par VAPID, allowlist de endpoint
 * (o endpoint é gravado pelo próprio usuário — sem allowlist o sender vira SSRF)
 * e classificação da entrega (o que pode apagar a assinatura e o que não pode).
 *
 * Run with: deno test supabase/functions/_shared/push_test.ts
 */
import { assertEquals } from "https://deno.land/std@0.224.0/assert/mod.ts";
import { registrarNoPainelInterno } from "./push.ts";
import {
  buildPayload,
  deliver,
  isAllowedPushEndpoint,
  readVapidConfig,
  type VapidConfig,
  type WebPushLike,
} from "./push.ts";

const PUBLICA = "B".repeat(87);
const PRIVADA = "C".repeat(43);

function env(overrides: Record<string, string | undefined>) {
  return (k: string) => overrides[k];
}

const VAPID: VapidConfig = {
  publicKey: PUBLICA,
  privateKey: PRIVADA,
  subject: "mailto:contato@example.com",
};

// ─── readVapidConfig ─────────────────────────────────────────────────────────

Deno.test("readVapidConfig: par válido com subject mailto é aceito", () => {
  const cfg = readVapidConfig(env({
    VAPID_PUBLIC_KEY: PUBLICA,
    VAPID_PRIVATE_KEY: PRIVADA,
    VAPID_SUBJECT: "mailto:contato@example.com",
  }));
  assertEquals(cfg, { publicKey: PUBLICA, privateKey: PRIVADA, subject: "mailto:contato@example.com" });
});

Deno.test("readVapidConfig: sem VAPID_SUBJECT usa SUPABASE_URL como contato", () => {
  const cfg = readVapidConfig(env({
    VAPID_PUBLIC_KEY: PUBLICA,
    VAPID_PRIVATE_KEY: PRIVADA,
    SUPABASE_URL: "https://projeto.supabase.co",
  }));
  assertEquals(cfg?.subject, "https://projeto.supabase.co");
});

Deno.test("readVapidConfig: chave pública com tamanho errado não configura", () => {
  assertEquals(readVapidConfig(env({
    VAPID_PUBLIC_KEY: "B".repeat(86),
    VAPID_PRIVATE_KEY: PRIVADA,
    VAPID_SUBJECT: "https://example.com",
  })), null);
});

Deno.test("readVapidConfig: chave privada com caractere fora de base64url não configura", () => {
  assertEquals(readVapidConfig(env({
    VAPID_PUBLIC_KEY: PUBLICA,
    VAPID_PRIVATE_KEY: "+".repeat(43),
    VAPID_SUBJECT: "https://example.com",
  })), null);
});

Deno.test("readVapidConfig: subject que não é mailto: nem https: não configura", () => {
  assertEquals(readVapidConfig(env({
    VAPID_PUBLIC_KEY: PUBLICA,
    VAPID_PRIVATE_KEY: PRIVADA,
    VAPID_SUBJECT: "contato@example.com",
  })), null);
  assertEquals(readVapidConfig(env({
    VAPID_PUBLIC_KEY: PUBLICA,
    VAPID_PRIVATE_KEY: PRIVADA,
    VAPID_SUBJECT: "http://example.com",
  })), null);
});

Deno.test("readVapidConfig: nada configurado devolve null (sender responde 503)", () => {
  assertEquals(readVapidConfig(env({})), null);
});

// ─── isAllowedPushEndpoint ───────────────────────────────────────────────────

Deno.test("isAllowedPushEndpoint: aceita os serviços de push dos navegadores", () => {
  for (const endpoint of [
    "https://fcm.googleapis.com/fcm/send/abc",
    "https://updates.push.services.mozilla.com/wpush/v2/abc",
    "https://web.push.apple.com/QGx-abc",
    "https://wns2-par02p.notify.windows.com/w/?token=abc",
  ]) {
    assertEquals(isAllowedPushEndpoint(endpoint), true, endpoint);
  }
});

Deno.test("isAllowedPushEndpoint: recusa host fora da lista e IP privado (SSRF)", () => {
  for (const endpoint of [
    "https://evil.example.com/push",
    "https://fcm.googleapis.com.evil.example.com/push",
    ["http", "://fcm.googleapis.com/push"].join(""), // caso negativo: o endpoint precisa ser recusado
    "https://127.0.0.1/push",
    "https://169.254.169.254/latest/meta-data",
    "https://fcm.googleapis.com:8443/push",
    "https://user:senha@fcm.googleapis.com/push",
  ]) {
    assertEquals(isAllowedPushEndpoint(endpoint), false, endpoint);
  }
  assertEquals(isAllowedPushEndpoint("nao-e-url"), false);
});

// ─── deliver ─────────────────────────────────────────────────────────────────

const SUB = { endpoint: "https://fcm.googleapis.com/fcm/send/abc", p256dh: "p", auth: "a" };

function fakeWebPush(erro?: { statusCode?: number }): WebPushLike {
  return {
    sendNotification: () => erro ? Promise.reject(erro) : Promise.resolve({ statusCode: 201 }),
  };
}

Deno.test("deliver: envio aceito é 'sent'", async () => {
  assertEquals((await deliver(fakeWebPush(), SUB, "{}", VAPID)).outcome, "sent");
});

Deno.test("deliver: endpoint fora da allowlist é 'blocked' sem chamar o serviço", async () => {
  let chamou = false;
  const wp: WebPushLike = { sendNotification: () => { chamou = true; return Promise.resolve({}); } };
  const r = await deliver(wp, { ...SUB, endpoint: "https://evil.example.com/p" }, "{}", VAPID);
  assertEquals(r.outcome, "blocked");
  assertEquals(chamou, false);
});

Deno.test("deliver: 404/410 marcam a assinatura como 'gone' (pode apagar)", async () => {
  assertEquals((await deliver(fakeWebPush({ statusCode: 404 }), SUB, "{}", VAPID)).outcome, "gone");
  assertEquals((await deliver(fakeWebPush({ statusCode: 410 }), SUB, "{}", VAPID)).outcome, "gone");
});

Deno.test("deliver: 401/403 são 'rejected' (chave trocada — NÃO apagar)", async () => {
  const r = await deliver(fakeWebPush({ statusCode: 403 }), SUB, "{}", VAPID);
  assertEquals(r.outcome, "rejected");
  assertEquals(r.status, 403);
});

Deno.test("deliver: 5xx, 429 e falha de rede são 'error' (tenta de novo, NÃO apagar)", async () => {
  assertEquals((await deliver(fakeWebPush({ statusCode: 500 }), SUB, "{}", VAPID)).outcome, "error");
  assertEquals((await deliver(fakeWebPush({ statusCode: 429 }), SUB, "{}", VAPID)).outcome, "error");
  assertEquals((await deliver(fakeWebPush(new Error("ECONNRESET") as { statusCode?: number }), SUB, "{}", VAPID)).outcome, "error");
});

// ─── buildPayload ────────────────────────────────────────────────────────────

Deno.test("buildPayload: mantém título, corpo, tag e data sem requireInteraction", () => {
  const p = JSON.parse(buildPayload({ title: "T", body: "B", data: { url: "/x" } }));
  assertEquals(p.title, "T");
  assertEquals(p.body, "B");
  assertEquals(p.tag, "notification");
  assertEquals(p.requireInteraction, false);
  assertEquals(p.data, { url: "/x" });
});



// ── espelho no painel (notifications) ─────────────────────────────────────
// O push sozinho nao deixa rastro no app; a linha em notifications e o que
// mantem o aviso visivel. Falha na gravacao NAO pode derrubar o envio.

Deno.test("registrarNoPainelInterno devolve o id quando a gravacao passa", async () => {
  const id = await registrarNoPainelInterno(
    () => Promise.resolve({ data: { id: "notif-1" }, error: null }),
    "teste:",
  );
  assertEquals(id, "notif-1");
});

Deno.test("registrarNoPainelInterno nao bloqueia o push quando a gravacao falha", async () => {
  const id = await registrarNoPainelInterno(
    () => Promise.resolve({ data: null, error: { message: "RLS" } }),
    "teste:",
  );
  assertEquals(id, null);
});

Deno.test("registrarNoPainelInterno engole excecao da query", async () => {
  const id = await registrarNoPainelInterno(
    () => Promise.reject(new Error("conexao caiu")),
    "teste:",
  );
  assertEquals(id, null);
});
