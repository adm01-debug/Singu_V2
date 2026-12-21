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
  assertEquals(AcaoSchema.safeParse({ acao: "criar_grupo_economico", nome: "Grupo Alfa" }).success, false); // tipo é obrigatório
  assertEquals(AcaoSchema.safeParse({ acao: "criar_grupo_economico", nome: "Grupo Alfa", tipo: "Outros" }).success, false);
  assertEquals(AcaoSchema.safeParse({ acao: "criar_grupo_economico", nome: "Grupo Alfa", tipo: "HOLDING" }).success, true);
  assertEquals(AcaoSchema.safeParse({ acao: "encerrar_vinculo_sdr_closer", sdr_id: 3_000_000_000, closer_id: 1 }).success, false);
});

Deno.test("campo personalizado: seleção exige opções e nome técnico válido", () => {
  const base = { acao: "criar_campo_personalizado", entidade: "company", rotulo: "Segmento", nome_campo: "segmento" };
  assertEquals(AcaoSchema.safeParse({ ...base, tipo: "select" }).success, false);
  assertEquals(AcaoSchema.safeParse({ ...base, tipo: "select", opcoes: ["A", "B"] }).success, true);
  assertEquals(AcaoSchema.safeParse({ ...base, tipo: "text", opcoes: ["A", "B"] }).success, false);
  assertEquals(AcaoSchema.safeParse({ ...base, tipo: "text", nome_campo: "Meu Campo" }).success, false);
});

Deno.test("modelo de mensagem: tipo e tamanho do conteúdo", () => {
  assertEquals(AcaoSchema.safeParse({ acao: "criar_modelo_mensagem", nome: "Boas-vindas", conteudo: "Olá, tudo bem?", tipo: "whatsapp" }).success, true);
  assertEquals(AcaoSchema.safeParse({ acao: "criar_modelo_mensagem", nome: "Boas-vindas", conteudo: "Olá", tipo: "sms" }).success, false);
});

Deno.test("materializar empresas sem cadastro não aceita payload extra", () => {
  assertEquals(AcaoSchema.safeParse({ acao: "materializar_empresas_sem_cadastro" }).success, true);
  assertEquals(AcaoSchema.safeParse({ acao: "materializar_empresas_sem_cadastro", limite: 10 }).success, false);
});
