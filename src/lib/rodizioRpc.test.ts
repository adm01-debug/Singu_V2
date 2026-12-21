import { beforeEach, describe, expect, it, vi } from 'vitest';

const mocks = vi.hoisted(() => ({ rpc: vi.fn() }));
vi.mock('@/integrations/supabase/client', () => ({ supabase: { rpc: mocks.rpc } }));

import { callRodizioRpc } from './rodizioRpc';

beforeEach(() => {
  mocks.rpc.mockReset();
  mocks.rpc.mockResolvedValue({ data: { status: 'success' }, error: null });
});

describe('callRodizioRpc valida a assinatura antes de chegar ao banco', () => {
  it('aceita os argumentos reais de cada RPC usada pelas telas', async () => {
    await callRodizioRpc('rodizio_closer_executar', { p_modo: 'DRY_RUN', p_limit: 10, p_executado_por_id: null });
    await callRodizioRpc('rodizio_sugerir_distribuicao', { p_onda: 1, p_filtros: {}, p_criado_por_id: 15 });
    await callRodizioRpc('rodizio_aplicar_onda', { p_onda: 2, p_modo: 'REAL', p_executado_por_id: null });
    await callRodizioRpc('rodizio_reverter_execucao', { p_execucao_id: '5b9d0e2b-c520-4501-ac66-b4ba85e08696', p_revertido_por_id: 15 });
    await callRodizioRpc('rodizio_sugerir_distribuicao_sem_dono', { p_onda: 1, p_limit: 5000, p_criado_por_id: null });
    await callRodizioRpc('carteira_sem_dono_resumo');
    expect(mocks.rpc).toHaveBeenCalledTimes(6);
    expect(mocks.rpc).toHaveBeenCalledWith('rodizio_closer_executar', { p_modo: 'DRY_RUN', p_limit: 10, p_executado_por_id: null });
  });

  it('recusa argumento em RPC que nao recebe parametro', async () => {
    await expect(callRodizioRpc('carteira_sem_dono_resumo', { p_onda: 1 })).rejects.toThrow();
    expect(mocks.rpc).not.toHaveBeenCalled();
  });

  it('recusa modo inexistente sem chamar o banco', async () => {
    await expect(callRodizioRpc('rodizio_aplicar_onda', { p_onda: 1, p_modo: 'DRY_RUM', p_executado_por_id: null }))
      .rejects.toThrow(/p_modo/);
    expect(mocks.rpc).not.toHaveBeenCalled();
  });

  it('recusa parâmetro com tipo errado ou faltando', async () => {
    await expect(callRodizioRpc('rodizio_reverter_execucao', { p_execucao_id: 'nao-e-uuid', p_revertido_por_id: 15 }))
      .rejects.toThrow(/p_execucao_id/);
    await expect(callRodizioRpc('rodizio_bloquear_cliente', { p_customer_id: '5b9d0e2b-c520-4501-ac66-b4ba85e08696', p_dias: 7, p_motivo: 'x' }))
      .rejects.toThrow(/p_solicitado_por_id/);
    expect(mocks.rpc).not.toHaveBeenCalled();
  });

  it('repassa o erro do banco como exceção', async () => {
    mocks.rpc.mockResolvedValue({ data: null, error: { message: 'sem permissao' } });
    await expect(callRodizioRpc('rodizio_sdr_executar', { p_modo: 'REAL', p_limit: 5 })).rejects.toThrow('sem permissao');
  });
});
