import { assertEquals, assertStrictEquals } from "https://deno.land/std@0.224.0/assert/mod.ts";
import {
  normalizeWhatsAppNumber,
  parseProviderBase,
  whatsappProviderFromEnv,
  zappConfigFromEnv,
  zappSendBody,
} from "./whatsapp-channel.ts";

const SEGREDO = "0123456789abcdef0123456789abcdef";
const URL_ZAPP = "https://tnnnlkbymytvtqngbbqh.supabase.co/functions/v1/external-send-message";

function envDe(pares: Record<string, string>) {
  return (nome: string) => pares[nome];
}

Deno.test("parseProviderBase aceita https e remove barra final", () => {
  assertEquals(parseProviderBase(`${URL_ZAPP}/`), URL_ZAPP);
  assertEquals(parseProviderBase(URL_ZAPP), URL_ZAPP);
});

Deno.test("parseProviderBase aceita http apenas no loopback dos testes locais", () => {
  assertEquals(parseProviderBase("http://127.0.0.1:8123/funcao"), "http://127.0.0.1:8123/funcao");
  assertEquals(parseProviderBase("http://localhost:8123/funcao"), "http://localhost:8123/funcao");
  assertEquals(parseProviderBase("http://127.0.0.1:8123/funcao?token=1"), null);
});

Deno.test("parseProviderBase recusa http, credencial, query e hash", () => {
  // eslint-disable-next-line sonarjs/no-clear-text-protocols -- entrada invalida de proposito: http e recusado
  assertEquals(parseProviderBase("http://zapp.teste/funcao"), null);
  assertEquals(parseProviderBase("https://user:senha@zapp.teste/funcao"), null);
  assertEquals(parseProviderBase("https://zapp.teste/funcao?token=1"), null);
  assertEquals(parseProviderBase("https://zapp.teste/funcao#x"), null);
  assertEquals(parseProviderBase(undefined), null);
});

Deno.test("normalizeWhatsAppNumber poe o pais em numero nacional", () => {
  assertEquals(normalizeWhatsAppNumber("64 98445-0900"), "5564984450900");
  assertEquals(normalizeWhatsAppNumber("64984450900"), "5564984450900");
  assertEquals(normalizeWhatsAppNumber("+55 (64) 98445-0900"), "5564984450900");
  assertEquals(normalizeWhatsAppNumber("120363040012621461@g.us"), "120363040012621461@g.us");
});

Deno.test("zappSendBody manda colaborador por recipients", () => {
  const corpo = zappSendBody("64984450900", "Ola", "req-1");
  assertEquals(corpo, {
    action: "send",
    project: "singu",
    text: "Ola",
    request_id: "req-1",
    audience: "collaborator",
    recipients: [{ phone: "5564984450900" }],
  });
});

Deno.test("zappSendBody manda grupo por group_jids", () => {
  const corpo = zappSendBody("120363040012621461@g.us", "Ola equipe", "req-2");
  assertEquals(corpo, {
    action: "send",
    project: "singu",
    text: "Ola equipe",
    request_id: "req-2",
    audience: "group",
    group_jids: ["120363040012621461@g.us"],
  });
});

Deno.test("zappConfigFromEnv le ZAPP_MENSAGENS_* e o alias do arquivo de credenciais", () => {
  const principal = zappConfigFromEnv(envDe({ ZAPP_MENSAGENS_URL: URL_ZAPP, ZAPP_MENSAGENS_SECRET: SEGREDO }));
  assertEquals(principal, { url: URL_ZAPP, secret: SEGREDO });

  const alias = zappConfigFromEnv(envDe({ ZAPP_ENVIO_URL: `${URL_ZAPP}/`, EXTERNAL_SEND_SECRET: SEGREDO }));
  assertEquals(alias, { url: URL_ZAPP, secret: SEGREDO });
});

Deno.test("zappConfigFromEnv exige url https e segredo longo", () => {
  // eslint-disable-next-line sonarjs/no-clear-text-protocols -- entrada invalida de proposito: http e recusado
  assertEquals(zappConfigFromEnv(envDe({ ZAPP_MENSAGENS_URL: "http://zapp.teste/f", ZAPP_MENSAGENS_SECRET: SEGREDO })), null);
  assertEquals(zappConfigFromEnv(envDe({ ZAPP_MENSAGENS_URL: URL_ZAPP, ZAPP_MENSAGENS_SECRET: "curto" })), null);
  assertEquals(zappConfigFromEnv(envDe({ ZAPP_MENSAGENS_URL: URL_ZAPP })), null);
});

Deno.test("sem configuracao nao existe provedor", () => {
  assertStrictEquals(whatsappProviderFromEnv(envDe({})), null);
});

Deno.test("provedor manda no contrato da porta do Zapp", async () => {
  const original = globalThis.fetch;
  const chamadas: Array<{ url: string; init: RequestInit }> = [];
  globalThis.fetch = ((entrada: string | URL | Request, init?: RequestInit) => {
    chamadas.push({ url: String(entrada), init: init ?? {} });
    return Promise.resolve(Response.json({ delivered: 1, duplicate: 0, failed: 0, results: [] }));
  }) as typeof fetch;

  try {
    const provedor = whatsappProviderFromEnv(envDe({ ZAPP_MENSAGENS_URL: URL_ZAPP, ZAPP_MENSAGENS_SECRET: SEGREDO }));
    if (provedor === null) throw new Error("provedor deveria existir");
    assertEquals(provedor.name, "zapp");

    const resposta = await provedor.send("64984450900", "Ola colaborador");
    assertEquals(resposta.status, 200);
    assertEquals(chamadas.length, 1);

    const { url, init } = chamadas[0];
    assertEquals(url, URL_ZAPP);
    assertEquals(init.method, "POST");

    const cabecalhos = init.headers as Record<string, string>;
    assertEquals(cabecalhos["x-cron-secret"], SEGREDO);
    assertStrictEquals(Object.keys(cabecalhos).some((nome) => nome.toLowerCase() === "authorization"), false);

    const corpo = JSON.parse(String(init.body));
    assertEquals(corpo.action, "send");
    assertEquals(corpo.project, "singu");
    assertEquals(corpo.text, "Ola colaborador");
    assertEquals(corpo.audience, "collaborator");
    assertEquals(corpo.recipients, [{ phone: "5564984450900" }]);
    assertEquals(typeof corpo.request_id, "string");
  } finally {
    globalThis.fetch = original;
  }
});