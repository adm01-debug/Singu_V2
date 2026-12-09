import { describe, expect, it } from 'vitest';
import { validarGrupoNovo, validarTransferencia, validarVinculo } from '../useCarteiraAdmin';

describe('carteira e estrutura (admin)', () => {
  it('transferência: origem/destino diferentes e confirmação da carteira inteira', () => {
    expect(validarTransferencia('', '2', true, true)).toMatch(/Escolha/);
    expect(validarTransferencia('1', '1', true, true)).toMatch(/diferentes/);
    expect(validarTransferencia('1', '2', true, false)).toMatch(/confirmação/);
    expect(validarTransferencia('1', '2', true, true)).toBeNull();
    expect(validarTransferencia('1', '2', false, false)).toBeNull();
  });
  it('vínculo SDR↔closer: pessoas diferentes', () => {
    expect(validarVinculo('', '2')).toMatch(/Escolha/);
    expect(validarVinculo('3', '3')).toMatch(/diferentes/);
    expect(validarVinculo('3', '4')).toBeNull();
  });
  it('grupo: nome de 2 a 120 caracteres', () => {
    expect(validarGrupoNovo(' a ')).toMatch(/ao menos 2/);
    expect(validarGrupoNovo('x'.repeat(121))).toMatch(/120/);
    expect(validarGrupoNovo('Grupo Alfa')).toBeNull();
  });
});
