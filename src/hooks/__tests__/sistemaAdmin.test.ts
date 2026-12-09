import { describe, expect, it } from 'vitest';
import { PALAVRA_CONFIRMACAO, confirmouLimpeza, validarEstoque, validarInteiro } from '../useSistemaAdmin';

describe('rotinas do sistema (admin)', () => {
  it('inteiro dentro da faixa', () => {
    expect(validarInteiro('', 'Dias', 7, 365)).toMatch(/inteiro/);
    expect(validarInteiro('7.5', 'Dias', 7, 365)).toMatch(/inteiro/);
    expect(validarInteiro('3', 'Dias', 7, 365)).toMatch(/7 a 365/);
    expect(validarInteiro('366', 'Dias', 7, 365)).toMatch(/7 a 365/);
    expect(validarInteiro('30', 'Dias', 7, 365)).toBeNull();
  });
  it('limpeza só com a palavra de confirmação', () => {
    expect(confirmouLimpeza('')).toBe(false);
    expect(confirmouLimpeza('apagar tudo')).toBe(false);
    expect(confirmouLimpeza(' apagar ')).toBe(true);
    expect(confirmouLimpeza(PALAVRA_CONFIRMACAO)).toBe(true);
  });
  it('estoque: produto, variação diferente de zero e motivo', () => {
    const ok = { produtoId: 'p1', variacao: '-5', motivo: 'Inventário de dezembro' };
    expect(validarEstoque(ok)).toBeNull();
    expect(validarEstoque({ ...ok, produtoId: '' })).toMatch(/produto/);
    expect(validarEstoque({ ...ok, variacao: '0' })).toMatch(/zero/);
    expect(validarEstoque({ ...ok, variacao: '1.5' })).toMatch(/inteiro/);
    expect(validarEstoque({ ...ok, variacao: '100001' })).toMatch(/100000/);
    expect(validarEstoque({ ...ok, motivo: 'abc' })).toMatch(/motivo/);
  });
});

import { ETAPAS_VERIFICACAO, PARCEIROS_VERIFICACAO, ehEtapaVerificacao, ehParceiroVerificacao } from '@/hooks/useSistemaAdmin';

describe('verificação de parceiros', () => {
  it('reconhece só parceiros e etapas do catálogo', () => {
    for (const k of Object.keys(PARCEIROS_VERIFICACAO)) expect(ehParceiroVerificacao(k)).toBe(true);
    for (const k of Object.keys(ETAPAS_VERIFICACAO)) expect(ehEtapaVerificacao(k)).toBe(true);
    for (const k of ['cliente', '', 'toString', '__proto__']) expect(ehParceiroVerificacao(k)).toBe(false);
    for (const k of ['tudo', '', 'constructor']) expect(ehEtapaVerificacao(k)).toBe(false);
  });
});

describe('sistema-admin — WhatsApp e automações', () => {
  it('valida o id da mensagem', async () => {
    const { validarIdWhatsapp } = await import('@/hooks/sistemaAdmin.regras');
    expect(validarIdWhatsapp('wamid.123')).toBeNull();
    expect(validarIdWhatsapp(' ab ')).not.toBeNull();
    expect(validarIdWhatsapp('x'.repeat(201))).not.toBeNull();
  });
  it('valida a execução de automação', async () => {
    const { validarExecucaoAutomacao } = await import('@/hooks/sistemaAdmin.regras');
    const u = '3f6c8d3e-5b1a-4c8e-9a52-1f0c2d4e6a7b';
    expect(validarExecucaoAutomacao(u, u)).toBeNull();
    expect(validarExecucaoAutomacao('', u)).toMatch(/regra/);
    expect(validarExecucaoAutomacao(u, '123')).toMatch(/UUID/);
  });
  it('interpreta os retornos', async () => {
    const r = await import('@/hooks/sistemaAdmin.regras');
    expect(r.resumoStatusWhatsapp(true, 'read')).toMatch(/Lida/);
    expect(r.resumoStatusWhatsapp(false, 'read')).toMatch(/Nenhuma mensagem/);
    expect(r.resumoExecucaoAutomacao({ success: true, rule_name: 'Boas-vindas' })).toEqual({ ok: true, texto: 'Execução da regra "Boas-vindas" registrada.' });
    expect(r.resumoExecucaoAutomacao({ success: false, error: 'Regra não encontrada ou inativa' })).toEqual({ ok: false, texto: 'Regra não encontrada ou inativa' });
    expect(r.resumoExecucaoAutomacao(null).ok).toBe(false);
    expect(r.ehStatusWhatsapp('read')).toBe(true);
    expect(r.ehStatusWhatsapp('lido')).toBe(false);
    expect(r.ehEntidadeAutomacao('deal')).toBe(true);
  });
});

describe('sistema-admin — LGPD', () => {
  it('exige empresa, motivo e a palavra de confirmação para anonimizar', async () => {
    const r = await import('@/hooks/sistemaAdmin.regras');
    const u = '3f6c8d3e-5b1a-4c8e-9a52-1f0c2d4e6a7b';
    expect(r.validarAnonimizacao(u, 'Pedido do titular', 'anonimizar')).toBeNull();
    expect(r.validarAnonimizacao('', 'Pedido do titular', 'ANONIMIZAR')).toMatch(/empresa/);
    expect(r.validarAnonimizacao(u, 'abc', 'ANONIMIZAR')).toMatch(/motivo/);
    expect(r.validarAnonimizacao(u, 'Pedido do titular', 'sim')).toMatch(/ANONIMIZAR/);
    expect(r.validarEmpresaLgpd(u)).toBeNull();
    expect(r.validarEmpresaLgpd('x')).not.toBeNull();
    expect(r.nomeArquivoLgpd(u, new Date('2026-12-09T10:00:00Z'))).toBe('lgpd-empresa-3f6c8d3e-2026-12-09.json');
  });
});
