import { describe, expect, it } from 'vitest';
import { ErroDeRegra } from '../erroDeRegra';

describe('ErroDeRegra', () => {
  it('é um Error com nome próprio e mensagem pronta para o usuário', () => {
    const e = new ErroDeRegra('Informe o título.');
    expect(e).toBeInstanceOf(Error);
    expect(e).toBeInstanceOf(ErroDeRegra);
    expect(e.name).toBe('ErroDeRegra');
    expect(e.message).toBe('Informe o título.');
  });
});
