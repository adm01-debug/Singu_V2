import { describe, expect, it } from 'vitest';
import { parseApiError } from './errorMessages';

const GENERICA = 'Ocorreu um erro inesperado. Tente novamente.';

describe('parseApiError: recusa de regra escrita pelo banco', () => {
  it.each([
    ['22023', 'barramento: status inválido (parado)'],
    ['22023', 'informe o link ou o arquivo da videochamada gravada'],
    ['55000', 'a gravação só é registrada em chave recém-cadastrada (estado atual: validada)'],
    ['P0002', 'empresa não encontrada ou não é fornecedor'],
  ])('mostra o motivo com código %s: %s', (code, message) => {
    expect(parseApiError({ code, message })).toBe(message);
  });

  it.each([
    ['22023', 'cannot extract elements from a scalar'],
    ['22023', 'invalid value for parameter "TimeZone": "x"'],
    ['22023', 'time zone "x" not recognized'],
    ['55000', 'record "new" is not assigned yet'],
    ['P0002', 'query returned no rows'],
    ['22023', 'chave_negocio_obrigatoria: pedido'],
    ['22023', 'janela_invalida'],
    ['22023', 'duplicate key value violates unique constraint "x"'],
  ])('esconde texto interno com código %s: %s', (code, message) => {
    expect(parseApiError({ code, message })).toBe(GENERICA);
  });

  it('não repassa minúscula de outros códigos', () => {
    expect(parseApiError({ code: 'XX000', message: 'falha no cache' })).toBe(GENERICA);
    expect(parseApiError({ message: 'falha no cache' })).toBe(GENERICA);
  });
});
