import { assertEquals } from "https://deno.land/std@0.224.0/assert/mod.ts";
import { AcaoSistemaSchema } from "./sistema-admin-schema.ts";

Deno.test("limpezas destrutivas exigem confirmação explícita", () => {
  assertEquals(AcaoSistemaSchema.safeParse({ acao: "limpar_orfaos", confirmar: false }).success, false);
  assertEquals(AcaoSistemaSchema.safeParse({ acao: "limpar_orfaos", confirmar: true }).success, true);
  assertEquals(AcaoSistemaSchema.safeParse({ acao: "limpar_notificacoes", dias: 10, confirmar: true }).success, false);
  assertEquals(AcaoSistemaSchema.safeParse({ acao: "limpar_auditoria", dias: 365, confirmar: true }).success, true);
});

Deno.test("normalizar CNPJ: simulação livre, gravação só confirmada", () => {
  assertEquals(AcaoSistemaSchema.safeParse({ acao: "normalizar_cnpj", simular: true }).success, true);
  assertEquals(AcaoSistemaSchema.safeParse({ acao: "normalizar_cnpj", simular: false }).success, false);
  assertEquals(AcaoSistemaSchema.safeParse({ acao: "normalizar_cnpj", simular: false, confirmar: true }).success, true);
});

Deno.test("estoque: variação diferente de zero e motivo", () => {
  const base = { acao: "ajustar_estoque", produto_id: "3f6c8d3e-5b1a-4c8e-9a52-1f0c2d4e6a7b" };
  assertEquals(AcaoSistemaSchema.safeParse({ ...base, variacao: 0, motivo: "Inventário" }).success, false);
  assertEquals(AcaoSistemaSchema.safeParse({ ...base, variacao: 5, motivo: "abc" }).success, false);
  assertEquals(AcaoSistemaSchema.safeParse({ ...base, variacao: -5, motivo: "Inventário" }).success, true);
});

Deno.test("verificação de parceiros: só parceiro e etapa conhecidos", () => {
  assertEquals(AcaoSistemaSchema.safeParse({ acao: "verificacao_parceiros", parceiro: "fornecedor", etapa: "scores" }).success, true);
  assertEquals(AcaoSistemaSchema.safeParse({ acao: "verificacao_parceiros", parceiro: "cliente", etapa: "scores" }).success, false);
  assertEquals(AcaoSistemaSchema.safeParse({ acao: "verificacao_parceiros", parceiro: "fornecedor", etapa: "tudo" }).success, false);
});

Deno.test("rejeita ação desconhecida e limites fora da faixa", () => {
  assertEquals(AcaoSistemaSchema.safeParse({ acao: "apagar_tudo" }).success, false);
  assertEquals(AcaoSistemaSchema.safeParse({ acao: "alertas_inatividade", dias: 3 }).success, false);
  assertEquals(AcaoSistemaSchema.safeParse({ acao: "oportunidades_upsell", limite: 501 }).success, false);
});
