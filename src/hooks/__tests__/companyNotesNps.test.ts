import { describe, expect, it } from 'vitest';
import { calcularNps, categoriaNps, validarNota, validarNps } from '../useCompanyNotesNps';

describe('notas rápidas e NPS da empresa', () => {
  it('nota: 3 a 2000 caracteres', () => {
    expect(validarNota('  a ')).toMatch(/3 caracteres/);
    expect(validarNota('x'.repeat(2001))).toMatch(/2000/);
    expect(validarNota('Cliente pediu desconto')).toBeNull();
  });
  it('NPS: inteiro de 0 a 10 (o banco não valida)', () => {
    expect(validarNps('', '')).toMatch(/Escolha/);
    expect(validarNps('11', '')).toMatch(/0 a 10/);
    expect(validarNps('-1', '')).toMatch(/0 a 10/);
    expect(validarNps('7.5', '')).toMatch(/0 a 10/);
    expect(validarNps('abc', '')).toMatch(/0 a 10/);
    expect(validarNps('0', '')).toBeNull();
    expect(validarNps('10', 'Ótimo')).toBeNull();
    expect(validarNps('9', 'x'.repeat(1001))).toMatch(/1000/);
  });
  it('categorias seguem a regra do banco (9+ promotor, 7–8 neutro, até 6 detrator)', () => {
    expect(categoriaNps(10)).toBe('promotor');
    expect(categoriaNps(9)).toBe('promotor');
    expect(categoriaNps(8)).toBe('neutro');
    expect(categoriaNps(7)).toBe('neutro');
    expect(categoriaNps(6)).toBe('detrator');
  });
  it('NPS geral = % promotores − % detratores', () => {
    expect(calcularNps([])).toBeNull();
    expect(calcularNps([10, 9, 8, 3])).toBe(25);
    expect(calcularNps([10, 10])).toBe(100);
    expect(calcularNps([0, 5])).toBe(-100);
  });
});
