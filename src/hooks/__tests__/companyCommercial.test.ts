import { describe, expect, it } from 'vitest';
import { validarCompra, validarFeedback } from '../useCompanyCommercialActions';

describe('ações comerciais da empresa', () => {
  it('valida valor da compra', () => {
    expect(validarCompra('')).toMatch(/Informe/);
    expect(validarCompra('abc')).toMatch(/Informe/);
    expect(validarCompra('0')).toMatch(/maior que zero/);
    expect(validarCompra('-10')).toMatch(/maior que zero/);
    expect(validarCompra('200000000')).toMatch(/confira/);
    expect(validarCompra('1500,50')).toBeNull();
  });
  it('valida feedback', () => {
    expect(validarFeedback(null, '')).toMatch(/nota ou escreva/);
    expect(validarFeedback(6, 'x')).toMatch(/1 a 5/);
    expect(validarFeedback(4, '')).toBeNull();
    expect(validarFeedback(null, 'Gostou do prazo')).toBeNull();
    expect(validarFeedback(null, 'x'.repeat(2001))).toMatch(/2000/);
  });
});
