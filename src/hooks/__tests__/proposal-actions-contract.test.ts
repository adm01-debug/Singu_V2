import { describe, expect, it } from 'vitest';
import { montarArgsCriarProposta } from '../useProposalActions';
import { isAllowedRpc } from '../../../supabase/functions/external-data/tables';

/**
 * Contrato com as RPCs de produção (conferidas em pgxfvjmuubtbowutlide):
 * create_proposal(p_company_id uuid, p_titulo text, p_valor_total numeric DEFAULT 0,
 *   p_desconto_percentual numeric DEFAULT 0, p_validade_dias integer DEFAULT 30,
 *   p_itens jsonb DEFAULT '[]', p_deal_id uuid DEFAULT NULL, p_contact_id uuid DEFAULT NULL,
 *   p_user_id uuid DEFAULT auth.uid())
 */
const ARGS_DA_RPC = new Set([
  'p_company_id', 'p_titulo', 'p_valor_total', 'p_desconto_percentual',
  'p_validade_dias', 'p_itens', 'p_deal_id', 'p_contact_id', 'p_user_id',
]);

const base = {
  companyId: '11111111-1111-1111-1111-111111111111',
  titulo: 'Proposta de dezembro',
};

describe('montarArgsCriarProposta', () => {
  it('usa apenas nomes de argumento que a RPC aceita', () => {
    const args = montarArgsCriarProposta({ ...base, valorTotal: 1000, descontoPercentual: 10, validadeDias: 15, contactId: 'c', dealId: 'd' });
    for (const chave of Object.keys(args)) {
      expect(ARGS_DA_RPC.has(chave), `argumento inesperado: ${chave}`).toBe(true);
    }
  });

  it('nunca manda p_user_id — o default auth.uid() é o que a policy de insert exige', () => {
    expect(montarArgsCriarProposta(base)).not.toHaveProperty('p_user_id');
  });

  it('aplica os padrões da RPC quando o formulário vem vazio', () => {
    expect(montarArgsCriarProposta(base)).toMatchObject({
      p_valor_total: 0, p_desconto_percentual: 0, p_validade_dias: 30,
      p_contact_id: null, p_deal_id: null,
    });
  });

  it('corta espaços do título', () => {
    expect(montarArgsCriarProposta({ ...base, titulo: '  Proposta  ' }).p_titulo).toBe('Proposta');
  });

  it.each(['', '   '])('recusa título vazio (%s)', (titulo) => {
    expect(() => montarArgsCriarProposta({ ...base, titulo })).toThrow(/título/i);
  });

  it('recusa valor negativo', () => {
    expect(() => montarArgsCriarProposta({ ...base, valorTotal: -1 })).toThrow(/valor/i);
  });

  it.each([-1, 101])('recusa desconto fora de 0..100 (%s)', (descontoPercentual) => {
    expect(() => montarArgsCriarProposta({ ...base, descontoPercentual })).toThrow(/desconto/i);
  });

  it.each([0, -5, 1.5])('recusa validade inválida (%s)', (validadeDias) => {
    expect(() => montarArgsCriarProposta({ ...base, validadeDias })).toThrow(/validade/i);
  });
});

describe('allowlist do gateway external-data', () => {
  it.each(['create_proposal', 'send_proposal', 'respond_to_proposal'])('%s está liberada', (rpc) => {
    expect(isAllowedRpc(rpc)).toBe(true);
  });

  it.each(['update_proposal_status', 'get_proposal_metrics'])('%s segue fora (quebrada em produção)', (rpc) => {
    expect(isAllowedRpc(rpc)).toBe(false);
  });
});
