import { describe, expect, it } from 'vitest';
import { normalizeCity, validateCity } from '../useCityWhitelist';

const vazia: { country_code: string; city_name: string }[] = [];

describe('lista de cidades permitidas', () => {
  it('país precisa de 2 letras', () => {
    expect(validateCity({ country_code: 'BRA', city_name: 'Recife', region: '' }, vazia)).toMatch(/2 letras/);
    expect(validateCity({ country_code: 'B', city_name: 'Recife', region: '' }, vazia)).toMatch(/2 letras/);
    expect(validateCity({ country_code: 'br', city_name: 'Recife', region: '' }, vazia)).toBeNull();
  });
  it('cidade entre 2 e 120 caracteres', () => {
    expect(validateCity({ country_code: 'BR', city_name: ' a ', region: '' }, vazia)).toMatch(/entre 2 e 120/);
    expect(validateCity({ country_code: 'BR', city_name: 'x'.repeat(121), region: '' }, vazia)).toMatch(/entre 2 e 120/);
  });
  it('duplicidade ignora acento e caixa', () => {
    const existentes = [{ country_code: 'BR', city_name: 'São Paulo' }];
    expect(validateCity({ country_code: 'br', city_name: 'sao paulo', region: '' }, existentes)).toMatch(/já está/);
    expect(validateCity({ country_code: 'PT', city_name: 'Sao Paulo', region: '' }, existentes)).toBeNull();
  });
  it('normalizeCity remove acento, espaço das pontas e caixa', () => {
    expect(normalizeCity('  São   Paulo ')).toBe('sao   paulo');
    expect(normalizeCity('BRASÍLIA')).toBe('brasilia');
  });
});
