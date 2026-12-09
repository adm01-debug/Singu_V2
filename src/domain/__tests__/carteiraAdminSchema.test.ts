import { describe, expect, it } from 'vitest';
import { AcaoSchema } from '../../../supabase/functions/_shared/carteira-admin-schema';

describe('carteira-admin: contrato das ações administrativas', () => {
  it('transferir_carteira exige vendedores diferentes', () => {
    const r = AcaoSchema.safeParse({ acao: 'transferir_carteira', de_vendedor_id: 1, para_vendedor_id: 1, company_ids: ['3f6c8d3e-5b1a-4c8e-9a52-1f0c2d4e6a7b'] });
    expect(r.success).toBe(false);
  });

  it('transferir_carteira inteira só com confirmação', () => {
    expect(AcaoSchema.safeParse({ acao: 'transferir_carteira', de_vendedor_id: 1, para_vendedor_id: 2 }).success).toBe(false);
    expect(AcaoSchema.safeParse({ acao: 'transferir_carteira', de_vendedor_id: 1, para_vendedor_id: 2, confirmar_carteira_inteira: true }).success).toBe(true);
  });

  it('rejeita ação desconhecida e nome curto', () => {
    expect(AcaoSchema.safeParse({ acao: 'apagar_tudo' }).success).toBe(false);
    expect(AcaoSchema.safeParse({ acao: 'criar_grupo_economico', nome: 'a', tipo: 'HOLDING' }).success).toBe(false);
    expect(AcaoSchema.safeParse({ acao: 'criar_grupo_economico', nome: 'Grupo Alfa', tipo: 'HOLDING' }).success).toBe(true);
    expect(AcaoSchema.safeParse({ acao: 'criar_grupo_economico', nome: 'Grupo Alfa', tipo: 'INVENTADO' }).success).toBe(false);
  });

  it('campo personalizado: seleção exige opções e nome técnico válido', () => {
    const base = { acao: 'criar_campo_personalizado', entidade: 'company', rotulo: 'Segmento', nome_campo: 'segmento' };
    expect(AcaoSchema.safeParse({ ...base, tipo: 'select' }).success).toBe(false);
    expect(AcaoSchema.safeParse({ ...base, tipo: 'select', opcoes: ['A', 'B'] }).success).toBe(true);
    expect(AcaoSchema.safeParse({ ...base, tipo: 'text', opcoes: ['A', 'B'] }).success).toBe(false);
    expect(AcaoSchema.safeParse({ ...base, tipo: 'text', nome_campo: 'Meu Campo' }).success).toBe(false);
  });

  it('modelo de mensagem: tipo e tamanho do conteúdo', () => {
    expect(AcaoSchema.safeParse({ acao: 'criar_modelo_mensagem', nome: 'Boas-vindas', conteudo: 'Olá, tudo bem?', tipo: 'whatsapp' }).success).toBe(true);
    expect(AcaoSchema.safeParse({ acao: 'criar_modelo_mensagem', nome: 'Boas-vindas', conteudo: 'Olá', tipo: 'sms' }).success).toBe(false);
  });
});