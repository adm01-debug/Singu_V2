import { describe, expect, it } from 'vitest';
import { mensagemErroCarteira, seloSaida, selosSituacao, VEREDITO_TEXTO } from '@/lib/carteiraTextos';
import type { CarteiraSelo } from '@/types/carteira';

const base: Omit<CarteiraSelo, 'company_id' | 'customer_id'> = {
  eh_sua: true,
  situacao: 'PROSPECT',
  dias_sem_compra: null,
  dias_na_carteira: 40,
  protegida: false,
  protecao_expira_em: null,
  saida_em: '2027-01-10',
  dias_para_sair: 25,
  saida_tipo: 'RODIZIO',
  rodizio_trava: null,
};

describe('selosSituacao', () => {
  it('prospect conta os dias na carteira', () => {
    expect(selosSituacao(base).map((s) => s.texto)).toEqual(['Na sua carteira há 40 dias']);
  });
  it('ex-cliente e ativo contam desde a última compra', () => {
    expect(selosSituacao({ ...base, situacao: 'EX_CLIENTE', dias_sem_compra: 200 })[0].texto).toBe('Ex-cliente há 200 dias');
    expect(selosSituacao({ ...base, situacao: 'ATIVO', dias_sem_compra: 1 })[0].texto).toBe('Última compra há 1 dia');
  });
  it('sem compras no Singu não inventa número: diz "sem dados de compra"', () => {
    const textos = selosSituacao({ ...base, situacao: 'SEM_DADOS_COMPRA' }).map((s) => s.texto);
    expect(textos).toEqual(['Sem dados de compra', 'Na sua carteira há 40 dias']);
    expect(textos.join(' ')).not.toMatch(/Ex-cliente|Última compra/);
  });
  it('para o gestor não fala "sua carteira"', () => {
    expect(selosSituacao({ ...base, eh_sua: false })[0].texto).toBe('Na carteira há 40 dias');
  });
});

describe('seloSaida', () => {
  it('conta os dias até sair', () => {
    expect(seloSaida(base)?.texto).toBe('Sai da sua carteira em 25 dias');
    expect(seloSaida(base)?.tom).toBe('perigo');
  });
  it('protegida não tem contagem de saída', () => {
    const s = seloSaida({ ...base, protegida: true, protecao_expira_em: '2027-06-06' });
    expect(s?.texto).toBe('Protegida até 06/06/2027');
  });
  it('rodízio travado avisa que a saída está suspensa', () => {
    expect(seloSaida({ ...base, rodizio_trava: 'SEM_COMPRAS' })?.texto).toBe('Sai da sua carteira em 25 dias (rodízio suspenso)');
    expect(seloSaida({ ...base, dias_para_sair: -3, rodizio_trava: 'RODIZIO_NAO_LIBERADO' })?.texto)
      .toBe('Sai da sua carteira na próxima rodada (rodízio suspenso)');
  });
  it('empresa nova do vendedor vai para a validação da IC', () => {
    expect(seloSaida({ ...base, saida_tipo: 'VALIDACAO_IC', dias_para_sair: 10 })?.texto).toBe('Vai para a validação da IC em 10 dias');
    expect(seloSaida({ ...base, saida_tipo: 'VALIDACAO_IC', dias_para_sair: -1 })?.texto).toBe('Em validação da Inteligência Comercial');
  });
  it('sem data de saída não mostra nada', () => {
    expect(seloSaida({ ...base, saida_tipo: null, dias_para_sair: null })).toBeNull();
  });
});

describe('textos de veredito e erro', () => {
  it('fora do perfil manda falar com o gestor', () => {
    expect(VEREDITO_TEXTO.FORA_DO_PERFIL.descricao).toBe('Já cadastrada, fora do perfil. Fale com o gestor.');
  });
  it('códigos das RPCs viram mensagem em português', () => {
    expect(mensagemErroCarteira('LIMITE_ATINGIDO')).toMatch(/máximo de empresas protegidas/);
    expect(mensagemErroCarteira('JA_FOI_PROTEGIDA')).toMatch(/neste ciclo/);
    expect(mensagemErroCarteira('CODIGO_NOVO', 'msg do banco')).toBe('msg do banco');
  });
});
