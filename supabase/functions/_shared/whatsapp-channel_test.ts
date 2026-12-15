import { assertEquals } from "https://deno.land/std@0.224.0/assert/mod.ts";
import { normalizeWhatsAppNumber, parseProviderBase, whatsappProviderFromEnv } from "./whatsapp-channel.ts";

/** Env falso: so devolve o que o teste configurou. */
function envFrom(values: Record<string, string>) {
  return (name: string) => values[name];
}

interface Capturada {
  url: string;
  init: RequestInit;
}

async function comFetchFalso<T>(fn: (capturadas: Capturada[]) => Promise<T>): Promise<T> {
  const original = globalThis.fetch;
  const capturadas: Capturada[] = [];
  globalThis.fetch = ((input: RequestInfo | URL, init?: RequestInit) => {
    capturadas.push({ url: String(input), init: init ?? {} });
    return Promise.resolve(new Response(JSON.stringify({ message_id: "z-1" }), {
      status: 202, headers: { "Content-Type": "application/json" },
    }));
  }) as typeof fetch;
  try {
    return await fn(capturadas);
  } finally {
    globalThis.fetch = original;
  }
}

Deno.test("canal: Zapp e o escolhido quando URL e chave do Zapp existem", async () => {
  const provider = whatsappProviderFromEnv(envFrom({
    ZAPP_API_URL: "https://zapp.example.test/functions/v1/integration-messages",
    ZAPP_API_KEY: "zapp-key",
    EVOLUTION_API_URL: "https://evolution.example.test",
    EVOLUTION_API_KEY: "evo-key",
  }));
  assertEquals(provider?.name, "zapp");

  await comFetchFalso(async (capturadas) => {
    const response = await provider!.send("(11) 99999-9999", "Bom dia");
    assertEquals(response.status, 202);
    assertEquals(capturadas.length, 1);
    assertEquals(capturadas[0].url, "https://zapp.example.test/functions/v1/integration-messages/messages/send-text");
    const headers = capturadas[0].init.headers as Record<string, string>;
    assertEquals(headers.Authorization, "Bearer zapp-key");
    assertEquals(JSON.parse(String(capturadas[0].init.body)), { number: "5511999999999", text: "Bom dia" });
  });
});

Deno.test("canal: sem o secret do Zapp o envio continua pelo Evolution (nada de aviso perdido)", async () => {
  const provider = whatsappProviderFromEnv(envFrom({
    EVOLUTION_API_URL: "https://evolution.example.test/",
    EVOLUTION_API_KEY: "evo-key",
    EVOLUTION_INSTANCE_NAME: "PRINCIPAL",
  }));
  assertEquals(provider?.name, "evolution");

  await comFetchFalso(async (capturadas) => {
    await provider!.send("5511999999999", "Bom dia");
    assertEquals(capturadas[0].url, "https://evolution.example.test/message/sendText/PRINCIPAL");
    const headers = capturadas[0].init.headers as Record<string, string>;
    assertEquals(headers.apikey, "evo-key");
    assertEquals(JSON.parse(String(capturadas[0].init.body)), { number: "5511999999999", text: "Bom dia" });
  });
});

Deno.test("canal: configuracao invalida nao vira provedor", async () => {
  assertEquals(whatsappProviderFromEnv(envFrom({})), null);
  assertEquals(whatsappProviderFromEnv(envFrom({ ZAPP_API_URL: "https://zapp.example.test" })), null);
  assertEquals(whatsappProviderFromEnv(envFrom({
    ZAPP_API_URL: "https://usuario:senha@zapp.example.test",
    ZAPP_API_KEY: "zapp-key",
  })), null);
  assertEquals(whatsappProviderFromEnv(envFrom({
    ZAPP_API_URL: "https://zapp.example.test?token=teste",
    ZAPP_API_KEY: "zapp-key",
  })), null);
  assertEquals(whatsappProviderFromEnv(envFrom({
    ZAPP_API_URL: "file:///arquivo",
    ZAPP_API_KEY: "zapp-key",
  })), null);
});

Deno.test("canal: numero nacional ganha 55 e o que ja tem pais passa intacto", () => {
  assertEquals(normalizeWhatsAppNumber("(11) 99999-9999"), "5511999999999");
  assertEquals(normalizeWhatsAppNumber("11 9999-9999"), "551199999999");
  assertEquals(normalizeWhatsAppNumber("+55 (11) 99999-9999"), "5511999999999");
  assertEquals(normalizeWhatsAppNumber("5511999999999"), "5511999999999");
  assertEquals(normalizeWhatsAppNumber("120363021234567890@g.us"), "120363021234567890@g.us");
  assertEquals(normalizeWhatsAppNumber(""), "");
});

Deno.test("canal: base valida perde a barra final e recusa credencial embutida", () => {
  assertEquals(parseProviderBase("https://zap.example.test///"), "https://zap.example.test");
  assertEquals(parseProviderBase("https://u:p@zap.example.test"), null);
  assertEquals(parseProviderBase("ftp://zap.example.test"), null);
  assertEquals(parseProviderBase(undefined), null);
});
