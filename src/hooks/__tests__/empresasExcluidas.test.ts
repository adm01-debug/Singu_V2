import { describe, expect, it } from 'vitest';
import { PRAZO_RECUPERACAO_DIAS, diasRestantes, rotuloPrazo } from '../useEmpresasExcluidas';

describe('lixeira de empresas', () => {
  it('prazo de recuperação de 90 dias', () => {
    expect(PRAZO_RECUPERACAO_DIAS).toBe(90);
    expect(diasRestantes(0)).toBe(90);
    expect(diasRestantes(89)).toBe(1);
    expect(diasRestantes(90)).toBe(0);
    expect(diasRestantes(120)).toBe(0);
    expect(diasRestantes(-5)).toBe(90);
  });
  it('rótulo do prazo', () => {
    expect(rotuloPrazo(90)).toMatch(/encerrado/);
    expect(rotuloPrazo(89)).toBe('1 dia restante');
    expect(rotuloPrazo(0)).toBe('90 dias restantes');
  });
});
