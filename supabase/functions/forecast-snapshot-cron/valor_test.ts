import { assertEquals } from "https://deno.land/std@0.224.0/assert/mod.ts";

// EDGE-065: Number("abc") e NaN e contaminava a soma do periodo inteiro.
// A guarda usada no index.ts.
const valor = (v: unknown): number => {
  const n = Number(v);
  return Number.isFinite(n) ? n : 0;
};

Deno.test("valor: null e undefined viram 0", () => {
  assertEquals(valor(null), 0);
  assertEquals(valor(undefined), 0);
});

Deno.test("valor: texto invalido vira 0 em vez de NaN", () => {
  assertEquals(valor("abc"), 0);
  assertEquals(valor(""), 0);
  assertEquals(Number.isNaN(valor("abc")), false);
});

Deno.test("valor: numero e texto numerico sao convertidos", () => {
  assertEquals(valor(1234.56), 1234.56);
  assertEquals(valor("1000"), 1000);
});

Deno.test("valor: Infinity nao passa", () => {
  assertEquals(valor(Infinity), 0);
});
