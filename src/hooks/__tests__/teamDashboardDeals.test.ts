import { describe, expect, it } from 'vitest';
import {
  STATUS_EM_JOGO,
  STATUS_ENCERRADO,
  STATUS_GANHO,
  emAberto,
  encerrado,
  ganho,
  somarValor,
  type DealRow,
} from '@/hooks/useTeamDashboard';

/**
 * O painel do time consultava `from('deals' as never).select('user_id, value, stage')`.
 * public.deals tem `valor` e `status`, então o PostgREST respondia 400 e todo vendedor
 * aparecia com 0 negócios e R$ 0 de pipeline.
 *
 * O vocabulário de status veio da constraint `deals_status_check` medida em produção —
 * aberto | negociando | proposta | ganho | perdido | arquivado. O enum `deal_status`
 * (que tem `suspenso` e `cancelado`) é de `_dormant.deals`, outra geração do modelo,
 * vazia e sem escritor. Estes testes travam o vocabulário certo.
 */
const linhas: DealRow[] = [
  { user_id: 'u1', valor: 10_000, status: 'aberto' },
  { user_id: 'u1', valor: 8_000, status: 'negociando' },
  { user_id: 'u1', valor: 4_000, status: 'proposta' },
  { user_id: 'u1', valor: 30_000, status: 'ganho' },
  { user_id: 'u1', valor: 7_000, status: 'perdido' },
  { user_id: 'u1', valor: 2_000, status: 'arquivado' },
  { user_id: 'u1', valor: null, status: 'aberto' },
];

describe('negócios do painel do time', () => {
  it('pipeline soma todo negócio em jogo: aberto, negociando e proposta', () => {
    expect(somarValor(linhas.filter(emAberto))).toBe(22_000);
    expect(linhas.filter(emAberto)).toHaveLength(4);
  });

  it('ganho soma só status ganho', () => {
    expect(somarValor(linhas.filter(ganho))).toBe(30_000);
  });

  it('perdido e arquivado ficam fora das duas somas', () => {
    expect(linhas.filter(encerrado)).toHaveLength(2);
    for (const d of linhas.filter(encerrado)) {
      expect(emAberto(d)).toBe(false);
      expect(ganho(d)).toBe(false);
    }
  });

  it('as três classes cobrem o CHECK inteiro, sem sobreposição', () => {
    const todos = [...STATUS_EM_JOGO, STATUS_GANHO, ...STATUS_ENCERRADO];
    expect([...todos].sort()).toEqual(
      ['aberto', 'arquivado', 'ganho', 'negociando', 'perdido', 'proposta'],
    );
    for (const status of todos) {
      const classes = [emAberto({ status }), ganho({ status }), encerrado({ status })];
      expect(classes.filter(Boolean)).toHaveLength(1);
    }
  });

  it('status de _dormant.deals não conta como em jogo na tabela viva', () => {
    expect(emAberto({ status: 'suspenso' })).toBe(false);
    expect(emAberto({ status: 'cancelado' })).toBe(false);
    expect(ganho({ status: 'won' })).toBe(false);
  });

  it('status desconhecido ou nulo fica fora das três classes', () => {
    for (const status of [null, '', 'won', 'open']) {
      expect(emAberto({ status })).toBe(false);
      expect(ganho({ status })).toBe(false);
      expect(encerrado({ status })).toBe(false);
    }
  });

  it('valor nulo soma zero e lista vazia soma zero', () => {
    expect(somarValor([{ valor: null }])).toBe(0);
    expect(somarValor([])).toBe(0);
  });
});
