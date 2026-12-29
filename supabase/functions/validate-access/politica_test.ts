/* eslint-disable sonarjs/no-hardcoded-ip -- IPs de teste reservados para documentacao (RFC 5737) e rede privada. */
import { assertEquals } from "https://deno.land/std@0.224.0/assert/mod.ts";
import { avaliarAcesso, geolocalizacaoDoRequest, ipDoRequest, MENSAGENS_RECUSA } from "./politica.ts";

// FLX-16/N-6/AQ-4: antes, IP e pais vinham so do corpo da requisicao (opcional).
// O bloqueado omitia o campo e passava. Os casos abaixo cobrem o vetor.

const semRestricao = { enable_ip_restriction: false, enable_geo_blocking: false };

Deno.test("ipDoRequest usa o primeiro hop do X-Forwarded-For, nao o do proxy", () => {
  const h = new Headers({ "x-forwarded-for": "203.0.113.7, 10.0.0.1, 10.0.0.2" });
  assertEquals(ipDoRequest(h), "203.0.113.7");
});

Deno.test("ipDoRequest cai para x-real-ip, cf-connecting-ip e remoteAddr", () => {
  assertEquals(ipDoRequest(new Headers({ "x-real-ip": "198.51.100.4" })), "198.51.100.4");
  assertEquals(ipDoRequest(new Headers({ "cf-connecting-ip": "198.51.100.9" })), "198.51.100.9");
  assertEquals(ipDoRequest(new Headers(), "192.0.2.10"), "192.0.2.10");
  assertEquals(ipDoRequest(new Headers(), null), null);
});

Deno.test("geolocalizacaoDoRequest aceita so pais de 2 letras", () => {
  assertEquals(
    geolocalizacaoDoRequest(new Headers({ "x-sb-country": "br", "x-sb-city": "Sao Paulo" })),
    { country: "BR", city: "Sao Paulo" },
  );
  assertEquals(
    geolocalizacaoDoRequest(new Headers({ "x-sb-country": "0" })),
    { country: null, city: null },
  );
});

Deno.test("politica sem restricao libera", () => {
  assertEquals(avaliarAcesso(semRestricao, { ip: null, country: null }, [], []), { allowed: true });
});

Deno.test("IP fora da whitelist e negado; dentro, liberado", () => {
  const cfg = { enable_ip_restriction: true, enable_geo_blocking: false };
  assertEquals(
    avaliarAcesso(cfg, { ip: "203.0.113.7", country: null }, ["10.0.0.1"], []),
    { allowed: false, reason: "ip_blocked" },
  );
  assertEquals(
    avaliarAcesso(cfg, { ip: "10.0.0.1", country: null }, ["10.0.0.1"], []),
    { allowed: true },
  );
});

Deno.test("IPv6 liberado vale em maiusculas ou minusculas", () => {
  const cfg = { enable_ip_restriction: true, enable_geo_blocking: false };
  const entrada = { ip: "2001:db8::abcd", country: null };
  assertEquals(avaliarAcesso(cfg, entrada, ["2001:DB8::ABCD"], []), { allowed: true });
});

Deno.test("politica ligada sem IP recusa (omitir o campo nao fura o bloqueio)", () => {
  const cfg = { enable_ip_restriction: true, enable_geo_blocking: false };
  assertEquals(
    avaliarAcesso(cfg, { ip: null, country: null }, ["10.0.0.1"], []),
    { allowed: false, reason: "ip_indisponivel" },
  );
});

Deno.test("lista vazia nao bloqueia, mas politica ligada sem pais recusa", () => {
  const cfg = { enable_ip_restriction: false, enable_geo_blocking: true };
  assertEquals(avaliarAcesso(cfg, { ip: null, country: null }, [], []), {
    allowed: false,
    reason: "geo_indisponivel",
  });
  assertEquals(
    avaliarAcesso(cfg, { ip: null, country: "PT" }, [], ["BR", "PT"]),
    { allowed: true },
  );
  assertEquals(
    avaliarAcesso(cfg, { ip: null, country: "US" }, [], ["BR"]),
    { allowed: false, reason: "geo_blocked" },
  );
});

Deno.test("toda recusa tem mensagem para o usuario", () => {
  for (const motivo of ["ip_blocked", "geo_blocked", "ip_indisponivel", "geo_indisponivel"] as const) {
    assertEquals(typeof MENSAGENS_RECUSA[motivo], "string");
  }
});

Deno.test("ipDoRequest ignora X-Forwarded-For forjado quando ha cf-connecting-ip", () => {
  const h = new Headers({ "x-forwarded-for": "198.51.100.7, 203.0.113.9", "cf-connecting-ip": "203.0.113.9" });
  assertEquals(ipDoRequest(h), "203.0.113.9");
});

Deno.test("geolocalizacaoDoRequest le o pais do cf-ipcountry", () => {
  assertEquals(geolocalizacaoDoRequest(new Headers({ "cf-ipcountry": "BR" })).country, "BR");
});
