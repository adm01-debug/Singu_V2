import { describe, expect, it } from 'vitest';
import { resumirComercial, situacaoDoOrcamento, type CompraCliente, type OrcamentoCliente } from './useComprasOrcamentos';

const hoje = new Date('2026-12-17T10:00:00');
const compra = (p: Partial<CompraCliente>): CompraCliente => ({
  id: 'c', company_id: 'e', contact_id: null, origem: 'ERP', origem_pedido_id: 'P', data_pedido: '2026-12-01', valor: 100, ...p,
});
const orc = (p: Partial<OrcamentoCliente>): OrcamentoCliente => ({
  id: 'o', company_id: 'e', contact_id: null, origem: 'GIFTS', origem_orcamento_id: 'O', numero: null,
  enviado_em: '2026-12-10T12:00:00Z', validade: null, valor_total: 50, canais: [], pedido_id: null, convertido_em: null, ...p,
});

describe('situacaoDoOrcamento', () => {
  it('virou pedido vence qualquer validade', () => {
    expect(situacaoDoOrcamento({ pedido_id: 'P1', validade: '2026-01-01' }, hoje)).toBe('convertido');
  });
  it('vale até o fim do dia da validade', () => {
    expect(situacaoDoOrcamento({ pedido_id: null, validade: '2026-12-17' }, hoje)).toBe('aberto');
    expect(situacaoDoOrcamento({ pedido_id: null, validade: '2026-12-16' }, hoje)).toBe('vencido');
  });
  it('sem validade fica em aberto', () => {
    expect(situacaoDoOrcamento({ pedido_id: null, validade: null }, hoje)).toBe('aberto');
  });
});

describe('resumirComercial', () => {
  it('soma compras, acha a última e calcula a conversão', () => {
    const r = resumirComercial(
      [compra({ data_pedido: '2026-11-01', valor: 100 }), compra({ id: 'c2', data_pedido: '2026-12-05', valor: null })],
      [orc({ pedido_id: 'P' }), orc({ id: 'o2', validade: '2026-12-01' }), orc({ id: 'o3', validade: '2026-12-30' }), orc({ id: 'o4' })],
      hoje,
    );
    expect(r).toEqual({ totalCompras: 2, valorComprado: 100, ultimaCompra: '2026-12-05', orcamentosEnviados: 4, orcamentosAbertos: 2, conversao: 25 });
  });
  it('sem orçamento não inventa conversão', () => {
    expect(resumirComercial([], [], hoje)).toEqual({
      totalCompras: 0, valorComprado: 0, ultimaCompra: null, orcamentosEnviados: 0, orcamentosAbertos: 0, conversao: null,
    });
  });
});
