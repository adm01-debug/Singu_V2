// Guarda de regressao (MARK-087): o CRM registra o desfecho do negocio como
// "ganho"/"perdido". Se o scorer so reconhecer closed_won/closed_lost, um negocio
// ganho continua somando como aberto e infla o score da conta.
import { assertEquals } from "jsr:@std/assert@1";
import { negocioAberto } from "./index.ts";

Deno.test("negocioAberto trata ganho e perdido como desfechos", () => {
  assertEquals(negocioAberto("ganho"), false);
  assertEquals(negocioAberto("perdido"), false);
});

Deno.test("negocioAberto mantem os vocabularios historicos", () => {
  assertEquals(negocioAberto("closed_won"), false);
  assertEquals(negocioAberto("closed_lost"), false);
  assertEquals(negocioAberto("fechado"), false);
});

Deno.test("negocioAberto considera aberto o que nao e desfecho", () => {
  assertEquals(negocioAberto("proposta"), true);
  assertEquals(negocioAberto("em_andamento"), true);
  assertEquals(negocioAberto(null), true);
  assertEquals(negocioAberto(undefined), true);
  assertEquals(negocioAberto("GANHO"), true);
});
