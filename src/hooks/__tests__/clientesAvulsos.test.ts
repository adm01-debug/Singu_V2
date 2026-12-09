import { describe, expect, it } from 'vitest';
import { paraLinha, validarCliente, validarMotivoExclusao } from '../useClientesAvulsos';

const ok = { name: 'Ana Souza', email: '', phone: '', company: '', total_value: '' };

describe('clientes avulsos', () => {
  it('nome entre 2 e 120 caracteres', () => {
    expect(validarCliente({ ...ok, name: ' A ' })).toMatch(/ao menos 2/);
    expect(validarCliente({ ...ok, name: 'x'.repeat(121) })).toMatch(/máximo 120/);
    expect(validarCliente(ok)).toBeNull();
  });
  it('e-mail opcional mas válido quando informado', () => {
    expect(validarCliente({ ...ok, email: 'ana@empresa.com' })).toBeNull();
    expect(validarCliente({ ...ok, email: 'ana@empresa' })).toMatch(/E-mail inválido/);
  });
  it('telefone de 8 a 15 dígitos', () => {
    expect(validarCliente({ ...ok, phone: '11987654321' })).toBeNull();
    expect(validarCliente({ ...ok, phone: '(11) 9876-5432' })).toBeNull();
    expect(validarCliente({ ...ok, phone: '123' })).toMatch(/entre 8 e 15/);
    expect(validarCliente({ ...ok, phone: '1'.repeat(16) })).toMatch(/entre 8 e 15/);
  });
  it('valor total não negativo e numérico', () => {
    expect(validarCliente({ ...ok, total_value: '1500,50' })).toBeNull();
    expect(validarCliente({ ...ok, total_value: 'abc' })).toMatch(/Valor total inválido/);
    expect(validarCliente({ ...ok, total_value: '-1' })).toMatch(/não pode ser negativo/);
  });
  it('motivo da exclusão com ao menos 3 caracteres', () => {
    expect(validarMotivoExclusao('  ')).toMatch(/ao menos 3/);
    expect(validarMotivoExclusao('duplicado')).toBeNull();
  });
  it('paraLinha normaliza vazios para null e valor para número', () => {
    expect(paraLinha({ name: ' Ana ', email: ' ', phone: '', company: 'ACME', total_value: '10,5' })).toEqual({
      name: 'Ana', email: null, phone: null, company: 'ACME', total_value: 10.5,
    });
    expect(paraLinha(ok).total_value).toBe(0);
  });
});
