import { describe, expect, it } from 'vitest';
import { ErroDeRegra, exigirAlteracao } from '@/lib/erroDeRegra';

describe('exigirAlteracao', () => {
  it('nenhuma linha alterada é recusa, com a mensagem para a pessoa', () => {
    expect(() => exigirAlteracao([])).toThrow(ErroDeRegra);
    expect(() => exigirAlteracao(null, 'Só a gestão remove.')).toThrow('Só a gestão remove.');
    expect(() => exigirAlteracao([{ id: '1' }])).not.toThrow();
  });
});
