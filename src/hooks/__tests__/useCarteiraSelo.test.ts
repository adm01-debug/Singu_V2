import { afterEach, describe, expect, it, vi } from 'vitest';

const rpc = vi.fn();
vi.mock('@/lib/carteiraRpc', () => ({ callCarteiraRpc: (...args: unknown[]) => rpc(...args) }));

import { carregarSeloEmLote } from '@/hooks/useCarteiraSelo';

const linha = (companyId: string) => ({
  company_id: companyId, customer_id: `cu-${companyId}`, eh_sua: true, situacao: 'SEM_DADOS_COMPRA',
  dias_sem_compra: null, dias_na_carteira: 3, protegida: false, protecao_expira_em: null,
  saida_em: null, dias_para_sair: null, saida_tipo: null, rodizio_trava: null,
});

afterEach(() => rpc.mockReset());

describe('carregarSeloEmLote', () => {
  it('junta os pedidos do mesmo momento numa chamada só', async () => {
    rpc.mockResolvedValueOnce([linha('a'), linha('b')]);
    const [a, b, c] = await Promise.all([carregarSeloEmLote('a'), carregarSeloEmLote('b'), carregarSeloEmLote('c')]);
    expect(rpc).toHaveBeenCalledTimes(1);
    expect(rpc).toHaveBeenCalledWith('carteira_selos', { p_company_ids: ['a', 'b', 'c'] });
    expect(a?.customer_id).toBe('cu-a');
    expect(b?.customer_id).toBe('cu-b');
    expect(c).toBeNull(); // fora da carteira de quem vê: nada
  });

  it('erro da RPC chega a todos do lote', async () => {
    rpc.mockRejectedValueOnce(new Error('falhou'));
    await expect(carregarSeloEmLote('x')).rejects.toThrow('falhou');
  });
});
