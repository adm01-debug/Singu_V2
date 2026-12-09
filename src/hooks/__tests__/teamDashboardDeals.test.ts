import { describe, expect, it } from 'vitest';
import { emAberto, ganho, somarValor, type DealRow } from '@/hooks/useTeamDashboard';

/**
 * O painel do time consultava `from('deals' as never).select('user_id, value, stage')`.
 * public.deals tem `valor` e `status` (enum deal_status: aberto | ganho | perdido |
 * cancelado | suspenso), então o PostgREST respondia 400 e todo vendedor aparecia com
 * 0 negócios e R$ 0 de pipeline. Estes testes travam a regra de soma por status.
 */
const linhas: DealRow[] = [
  { user_id: 'u1', valor: 10_000, status: 'aberto' },
  { user_id: 'u1', valor: 5_000, status: 'suspenso' },
  { user_id: 'u1', valor: 30_000, status: 'ganho' },
  { user_id: 'u1', valor: 7_000, status: 'perdido' },
  { user_id: 'u1', valor: 2_000, status: 'cancelado' },
  { user_id: 'u1', valor: null, status: 'aberto' },
];

describe('negócios do painel do time', () => {
  it('pipeline soma só o que está em jogo (aberto e suspenso)', () => {
    expect(somarValor(linhas.filter(emAberto))).toBe(15_000);
  });

  it('ganho soma só status ganho', () => {
    expect(somarValor(linhas.filter(ganho))).toBe(30_000);
  });

  it('perdido, cancelado e valor nulo não entram em nenhuma das somas', () => {
    expect(somarValor(linhas.filter(emAberto))).not.toBe(22_000);
    expect(linhas.filter(emAberto)).toHaveLength(3);
    expect(somarValor([{ valor: null }])).toBe(0);
  });

  it('status desconhecido ou nulo fica fora das duas somas', () => {
    expect(emAberto({ status: null })).toBe(false);
    expect(ganho({ status: null })).toBe(false);
    expect(emAberto({ status: 'won' })).toBe(false);
    expect(ganho({ status: 'won' })).toBe(false);
  });

  it('lista vazia soma zero', () => {
    expect(somarValor([])).toBe(0);
  });
});
