import { assertEquals } from "https://deno.land/std@0.224.0/assert/mod.ts";
import { httpStatusForHealth } from "./health-http.ts";

// INFR-253: degraded respondia 503, contradizendo o RUNBOOK ("200 OK se
// healthy/degraded"), e monitor externo marcava como fora do ar um serviço
// apenas lento.
Deno.test("health HTTP: healthy responde 200", () => {
  assertEquals(httpStatusForHealth("healthy"), 200);
});

Deno.test("health HTTP: degraded responde 200 (lento nao e fora do ar)", () => {
  assertEquals(httpStatusForHealth("degraded"), 200);
});

Deno.test("health HTTP: unhealthy responde 503", () => {
  assertEquals(httpStatusForHealth("unhealthy"), 503);
});
