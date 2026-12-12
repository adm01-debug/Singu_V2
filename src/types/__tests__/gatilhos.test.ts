import { describe, expect, it } from 'vitest';
import {
  RESULTADOS_GATILHO,
  descricaoDoGatilho,
  efetividadeMedida,
  exemploDoGatilho,
  nomeDoGatilho,
  resultadoDerivado,
} from '@/types/gatilhos';

describe('efetividadeMedida', () => {
  it('devolve null sem nenhum uso — ausência de dado não é zero', () => {
    expect(efetividadeMedida([])).toBeNull();
  });

  it('conversão vale 100', () => {
    expect(efetividadeMedida([{ response_received: true, led_to_conversion: true }])).toBe(100);
  });

  it('resposta sem conversão vale 60', () => {
    expect(efetividadeMedida([{ response_received: true, led_to_conversion: false }])).toBe(60);
  });

  it('sem resposta vale 0 — usado e não funcionou', () => {
    expect(efetividadeMedida([{ response_received: false, led_to_conversion: false }])).toBe(0);
  });

  it('conversão sem resposta registrada ainda vale 100: fechar é o que importa', () => {
    expect(efetividadeMedida([{ response_received: false, led_to_conversion: true }])).toBe(100);
  });

  it('média dos usos, arredondada — mesma conta do banco', () => {
    // 100 + 60 + 0 = 160 / 3 = 53,33 -> 53
    expect(
      efetividadeMedida([
        { response_received: true, led_to_conversion: true },
        { response_received: true, led_to_conversion: false },
        { response_received: false, led_to_conversion: false },
      ]),
    ).toBe(53);
  });

  it('trata null como não aconteceu', () => {
    expect(efetividadeMedida([{ response_received: null, led_to_conversion: null }])).toBe(0);
  });
});

describe('resultadoDerivado', () => {
  it('converteu é positivo, mesmo sem resposta marcada', () => {
    expect(resultadoDerivado({ respondeu: false, converteu: true })).toBe('positive');
  });

  it('respondeu sem converter é neutro', () => {
    expect(resultadoDerivado({ respondeu: true, converteu: false })).toBe('neutral');
  });

  it('nada é "não respondeu"', () => {
    expect(resultadoDerivado({ respondeu: false, converteu: false })).toBe('no_response');
  });

  it('só devolve valor aceito pelo CHECK da tabela', () => {
    for (const respondeu of [true, false]) {
      for (const converteu of [true, false]) {
        expect(RESULTADOS_GATILHO).toContain(resultadoDerivado({ respondeu, converteu }));
      }
    }
  });
});

describe('rótulos do catálogo', () => {
  const base = {
    name: 'Scarcity', name_pt: 'Escassez', code: 'scarcity',
    description: 'Limited', description_pt: 'Limitado',
    examples: ['only three left'], examples_pt: ['restam três'],
  };

  it('prefere o português', () => {
    expect(nomeDoGatilho(base)).toBe('Escassez');
    expect(descricaoDoGatilho(base)).toBe('Limitado');
    expect(exemploDoGatilho(base)).toBe('restam três');
  });

  it('cai para o inglês quando não há português', () => {
    expect(nomeDoGatilho({ ...base, name_pt: null })).toBe('Scarcity');
    expect(descricaoDoGatilho({ ...base, description_pt: null })).toBe('Limited');
    expect(exemploDoGatilho({ ...base, examples_pt: null })).toBe('only three left');
  });

  it('cai para o código quando não há nome nenhum', () => {
    expect(nomeDoGatilho({ ...base, name: null, name_pt: null })).toBe('scarcity');
    expect(descricaoDoGatilho({ ...base, description: null, description_pt: null })).toBeNull();
    expect(exemploDoGatilho({ ...base, examples: null, examples_pt: null })).toBeNull();
  });

  it('array vazio não vira exemplo em branco', () => {
    expect(exemploDoGatilho({ examples: [], examples_pt: [] })).toBeNull();
  });
});
