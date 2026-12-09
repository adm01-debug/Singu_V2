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

Deno.test("status do WhatsApp: só status conhecido e id não vazio", () => {
  assertEquals(AcaoSistemaSchema.safeParse({ acao: "atualizar_status_whatsapp", whatsapp_id: "wamid.ABC", status: "read" }).success, true);
  assertEquals(AcaoSistemaSchema.safeParse({ acao: "atualizar_status_whatsapp", whatsapp_id: "wamid.ABC", status: "lido" }).success, false);
  assertEquals(AcaoSistemaSchema.safeParse({ acao: "atualizar_status_whatsapp", whatsapp_id: "ab", status: "read" }).success, false);
});

Deno.test("execução de automação: regra e registro precisam ser UUID", () => {
  const u = "3f6c8d3e-5b1a-4c8e-9a52-1f0c2d4e6a7b";
  assertEquals(AcaoSistemaSchema.safeParse({ acao: "executar_automacao", regra_id: u, entidade_tipo: "company", entidade_id: u }).success, true);
  assertEquals(AcaoSistemaSchema.safeParse({ acao: "executar_automacao", regra_id: "x", entidade_tipo: "company", entidade_id: u }).success, false);
  assertEquals(AcaoSistemaSchema.safeParse({ acao: "executar_automacao", regra_id: u, entidade_tipo: "tabela", entidade_id: u }).success, false);
});

Deno.test("retenção: gravar exige confirmação, simular não", () => {
  assertEquals(AcaoSistemaSchema.safeParse({ acao: "retencao_dados", simular: true }).success, true);
  assertEquals(AcaoSistemaSchema.safeParse({ acao: "retencao_dados", simular: false }).success, false);
  assertEquals(AcaoSistemaSchema.safeParse({ acao: "retencao_dados", simular: false, confirmar: true }).success, true);
});

Deno.test("LGPD: exportar pede só a empresa; anonimizar exige motivo e confirmação", () => {
  const u = "3f6c8d3e-5b1a-4c8e-9a52-1f0c2d4e6a7b";
  assertEquals(AcaoSistemaSchema.safeParse({ acao: "lgpd_exportar", empresa_id: u }).success, true);
  assertEquals(AcaoSistemaSchema.safeParse({ acao: "lgpd_exportar", empresa_id: "x" }).success, false);
  assertEquals(AcaoSistemaSchema.safeParse({ acao: "lgpd_anonimizar", empresa_id: u, motivo: "Pedido do titular", confirmar: false }).success, false);
  assertEquals(AcaoSistemaSchema.safeParse({ acao: "lgpd_anonimizar", empresa_id: u, motivo: "abc", confirmar: true }).success, false);
  assertEquals(AcaoSistemaSchema.safeParse({ acao: "lgpd_anonimizar", empresa_id: u, motivo: "Pedido do titular", confirmar: true }).success, true);
});

Deno.test("rejeita ação desconhecida e limites fora da faixa", () => {
  assertEquals(AcaoSistemaSchema.safeParse({ acao: "apagar_tudo" }).success, false);
  assertEquals(AcaoSistemaSchema.safeParse({ acao: "alertas_inatividade", dias: 3 }).success, false);
  assertEquals(AcaoSistemaSchema.safeParse({ acao: "oportunidades_upsell", limite: 501 }).success, false);
});
