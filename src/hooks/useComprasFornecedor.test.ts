import { describe, expect, it, vi } from 'vitest';

vi.mock('@/integrations/supabase/client', () => ({ supabase: {} }));

import { resumirFornecedor, situacaoDoPagamento, type CompraFornecedor, type EventoDaCompra } from './useComprasFornecedor';

const evento = (p: Partial<EventoDaCompra>): EventoDaCompra => ({
  id: Math.random().toString(36), tipo: 'PAGAMENTO', ocorrido_em: '2026-12-10T12:00:00Z',
  valor: null, parcela_numero: null, quantidade: null, motivo: null, ...p,
});
const compra = (p: Partial<CompraFornecedor>): CompraFornecedor => ({
  id: Math.random().toString(36), company_id: 'f1', origem_compra_id: 'OC-1', numero: 'OC-0001',
  emitida_em: '2026-12-01T12:00:00Z', previsao_chegada: null, valor_total: 1000, qtd_itens: 1,
  pedidos_champions: [], supplier_purchase_events: [], ...p,
});

describe('situacaoDoPagamento', () => {
  it('sem pagamento avisado, a compra está a pagar', () => {
    expect(situacaoDoPagamento(compra({}))).toBe('a_pagar');
  });
  it('parcelas que não fecham o total deixam a compra parcial', () => {
    expect(situacaoDoPagamento(compra({ supplier_purchase_events: [evento({ valor: 400 })] }))).toBe('parcial');
  });
  it('parcelas que somam o total (com folga de centavo) quitam a compra', () => {
    const eventos = [evento({ valor: 333.33 }), evento({ valor: 333.33 }), evento({ valor: 333.33 })];
    expect(situacaoDoPagamento(compra({ supplier_purchase_events: eventos }))).toBe('pago');
  });
  it('ocorrência não conta como pagamento', () => {
    expect(situacaoDoPagamento(compra({ supplier_purchase_events: [evento({ tipo: 'OCORRENCIA', valor: 1000 })] }))).toBe('a_pagar');
  });
  it('compra sem valor não tem situação de pagamento', () => {
    expect(situacaoDoPagamento(compra({ valor_total: null }))).toBe('sem_valor');
  });
});

describe('resumirFornecedor', () => {
  it('soma comprado e pago, conta ocorrências e acha a última compra', () => {
    const r = resumirFornecedor([
      compra({ emitida_em: '2026-11-01T12:00:00Z', supplier_purchase_events: [evento({ valor: 1000 }), evento({ tipo: 'OCORRENCIA' })] }),
      compra({ emitida_em: '2026-12-05T12:00:00Z', valor_total: 500, supplier_purchase_events: [evento({ valor: 100 })] }),
    ]);
    expect(r).toEqual({
      totalCompras: 2, valorComprado: 1500, valorPago: 1100, ultimaCompra: '2026-12-05T12:00:00Z',
      ocorrencias: 1, comprasComOcorrencia: 50,
    });
  });
  it('sem compra, não inventa percentual', () => {
    expect(resumirFornecedor([])).toMatchObject({ totalCompras: 0, ultimaCompra: null, comprasComOcorrencia: null });
  });
});
