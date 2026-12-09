import { describe, expect, it } from 'vitest';
import {
  separarOpcoes, validarCampoPersonalizado, validarGrupoNovo, validarModeloMensagem, validarTransferencia, validarVinculo,
} from '../useCarteiraAdmin';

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
    expect(validarGrupoNovo(' a ', 'HOLDING')).toMatch(/ao menos 2/);
    expect(validarGrupoNovo('Grupo Alfa', '')).toMatch(/tipo/);
    expect(validarGrupoNovo('Grupo Alfa', 'Outros')).toMatch(/tipo/);
    expect(validarGrupoNovo('x'.repeat(121), 'HOLDING')).toMatch(/120/);
    expect(validarGrupoNovo('Grupo Alfa', 'HOLDING')).toBeNull();
  });
  it('campo personalizado: nome técnico, rótulo e opções coerentes com o tipo', () => {
    expect(validarCampoPersonalizado('Meu Campo', 'Segmento', 'text', [])).toMatch(/Nome técnico/);
    expect(validarCampoPersonalizado('segmento', 'S', 'text', [])).toMatch(/rótulo/);
    expect(validarCampoPersonalizado('segmento', 'R'.repeat(81), 'text', [])).toMatch(/rótulo/);
    expect(validarCampoPersonalizado('segmento', 'Segmento', 'select', Array.from({ length: 31 }, (_, i) => `o${i}`))).toMatch(/30 opções/);
    expect(validarCampoPersonalizado('segmento', 'Segmento', 'select', ['A'])).toMatch(/2 opções/);
    expect(validarCampoPersonalizado('segmento', 'Segmento', 'text', ['A', 'B'])).toMatch(/só valem/);
    expect(validarCampoPersonalizado('segmento', 'Segmento', 'select', ['A', 'B'])).toBeNull();
    expect(validarCampoPersonalizado('segmento', 'Segmento', 'text', [])).toBeNull();
  });
  it('modelo de mensagem: nome e texto', () => {
    expect(validarModeloMensagem('a', 'Olá, tudo bem?')).toMatch(/nome/);
    expect(validarModeloMensagem('Boas-vindas', 'oi')).toMatch(/5 caracteres/);
    expect(validarModeloMensagem('Boas-vindas', 'x'.repeat(4001))).toMatch(/4000/);
    expect(validarModeloMensagem('Boas-vindas', 'Olá, tudo bem?')).toBeNull();
  });
  it('separarOpcoes tira vazios e repetidos', () => {
    expect(separarOpcoes('A, B ;A\n C,,')).toEqual(['A', 'B', 'C']);
  });
});
