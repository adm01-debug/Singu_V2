import { describe, expect, it } from 'vitest';
<<<<<<< HEAD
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
=======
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
>>>>>>> 818007355 (fix(time): painel do time somava negocios por colunas que nao existem)
  { user_id: 'u1', valor: null, status: 'aberto' },
];

describe('negócios do painel do time', () => {
<<<<<<< HEAD
  it('pipeline soma todo negócio em jogo: aberto, negociando e proposta', () => {
    expect(somarValor(linhas.filter(emAberto))).toBe(22_000);
    expect(linhas.filter(emAberto)).toHaveLength(4);
=======
  it('pipeline soma só o que está em jogo (aberto e suspenso)', () => {
    expect(somarValor(linhas.filter(emAberto))).toBe(15_000);
>>>>>>> 818007355 (fix(time): painel do time somava negocios por colunas que nao existem)
  });

  it('ganho soma só status ganho', () => {
    expect(somarValor(linhas.filter(ganho))).toBe(30_000);
  });

<<<<<<< HEAD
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
=======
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
>>>>>>> 818007355 (fix(time): painel do time somava negocios por colunas que nao existem)
    expect(somarValor([])).toBe(0);
  });
});
