import { assertEquals } from "jsr:@std/assert@1";
import { buildOptOutConsentRow, detectOptOutKeyword, normalizeOptOutText } from "./consent-log.ts";

Deno.test("normaliza acento, caixa e pontuacao", () => {
  assertEquals(normalizeOptOutText("  NÃO  quero! "), "nao quero");
  assertEquals(normalizeOptOutText("PÁRAR."), "parar");
  assertEquals(normalizeOptOutText(null), "");
});

Deno.test("reconhece os termos de descadastro", () => {
  assertEquals(detectOptOutKeyword("PARAR"), "parar");
  assertEquals(detectOptOutKeyword("sair"), "sair");
  assertEquals(detectOptOutKeyword("Descadastrar!"), "descadastrar");
  assertEquals(detectOptOutKeyword(" remover "), "remover");
  assertEquals(detectOptOutKeyword("STOP"), "stop");
});

Deno.test("nao revoga por frase que apenas contem o termo", () => {
  assertEquals(detectOptOutKeyword("nao quero parar de receber as promocoes"), null);
  assertEquals(detectOptOutKeyword("vou cancelar meu pedido amanha"), null);
  assertEquals(detectOptOutKeyword(""), null);
  assertEquals(detectOptOutKeyword(null), null);
});

Deno.test("linha de revogacao reflete o schema e o vocabulario do log", () => {
  const row = buildOptOutConsentRow({
    userId: "u1",
    contactId: "c1",
    keyword: "parar",
    instance: "main",
    phone: "5511999999999",
  });
  assertEquals(row.consent_type, "marketing_whatsapp");
  assertEquals(row.status, "revoked");
  assertEquals(row.source, "whatsapp_optout");
  assertEquals(row.platform, "whatsapp");
  assertEquals(row.ip_address, null);
  assertEquals(row.metadata.palavra_chave, "parar");
  assertEquals(row.metadata.instancia, "main");
});
