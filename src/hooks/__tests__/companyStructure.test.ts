import { describe, expect, it } from 'vitest';
import { validarGrupo, validarMatriz } from '../useCompanyStructure';

describe('estrutura da empresa', () => {
  it('matriz: obrigatória e diferente da própria empresa', () => {
    expect(validarMatriz('a', '')).toMatch(/Escolha/);
    expect(validarMatriz('a', 'a')).toMatch(/de si mesma/);
    expect(validarMatriz('a', 'b')).toBeNull();
  });
  it('grupo: obrigatório e diferente do atual', () => {
    expect(validarGrupo('', null)).toMatch(/Escolha/);
    expect(validarGrupo('g1', 'g1')).toMatch(/já pertence/);
    expect(validarGrupo('g2', 'g1')).toBeNull();
    expect(validarGrupo('g1', null)).toBeNull();
  });
});
