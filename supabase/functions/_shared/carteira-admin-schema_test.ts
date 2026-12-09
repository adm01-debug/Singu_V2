import { assertEquals } from "https://deno.land/std@0.224.0/assert/mod.ts";
import { AcaoSchema } from "./carteira-admin-schema.ts";

Deno.test("transferir_carteira exige vendedores diferentes", () => {
  const r = AcaoSchema.safeParse({ acao: "transferir_carteira", de_vendedor_id: 1, para_vendedor_id: 1, company_ids: ["3f6c8d3e-5b1a-4c8e-9a52-1f0c2d4e6a7b"] });
  assertEquals(r.success, false);
});

Deno.test("transferir_carteira inteira só com confirmação", () => {
  assertEquals(AcaoSchema.safeParse({ acao: "transferir_carteira", de_vendedor_id: 1, para_vendedor_id: 2 }).success, false);
  assertEquals(AcaoSchema.safeParse({ acao: "transferir_carteira", de_vendedor_id: 1, para_vendedor_id: 2, confirmar_carteira_inteira: true }).success, true);
});

Deno.test("rejeita ação desconhecida e nome curto", () => {
  assertEquals(AcaoSchema.safeParse({ acao: "apagar_tudo" }).success, false);
  assertEquals(AcaoSchema.safeParse({ acao: "criar_grupo_economico", nome: "a" }).success, false);
  assertEquals(AcaoSchema.safeParse({ acao: "criar_grupo_economico", nome: "Grupo Alfa" }).success, true);
});
