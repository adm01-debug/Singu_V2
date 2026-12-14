import { describe, expect, it } from 'vitest';
import { parseAiError } from './errorMessages';

// IA_I-109: erro de IA precisa dizer o que houve e que é passageiro.
describe('parseAiError (degradação graciosa da IA)', () => {
  it('crédito esgotado (402) pede recarga em vez de erro genérico', () => {
    expect(parseAiError({ context: new Response(null, { status: 402 }) })).toContain('créditos de IA');
  });

  it('limite de uso (429) manda tentar depois', () => {
    expect(parseAiError({ context: new Response(null, { status: 429 }) })).toContain('alguns minutos');
  });

  it('provedor fora do ar (503 e 500) é "IA indisponível"', () => {
    expect(parseAiError({ status: 503 })).toContain('indisponível');
    expect(parseAiError({ context: new Response(null, { status: 502 }) })).toContain('falhou ao responder');
  });

  it('erro sem status continua passando pelo saneador padrão', () => {
    expect(parseAiError(new Error('boom'))).toBe('Ocorreu um erro inesperado. Tente novamente.');
  });
});
