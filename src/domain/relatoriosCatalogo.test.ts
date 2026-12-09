import { describe, expect, it } from 'vitest';
import { DOMINIOS, RELATORIOS, RELATORIOS_CURADOS, montarArgs, valorPadrao } from './relatoriosCatalogo';

describe('catálogo de relatórios', () => {
  it('não repete RPC e todo relatório tem domínio válido', () => {
    const rpcs = RELATORIOS.map((r) => r.rpc);
    expect(new Set(rpcs).size).toBe(rpcs.length);
    for (const r of RELATORIOS) expect(DOMINIOS).toContain(r.dominio);
  });
  it('os curados só contêm leitura (get_/list_/search_)', () => {
    for (const r of RELATORIOS_CURADOS) expect(r.rpc).toMatch(/^(get|list|search)_/);
  });
  it('os automáticos nunca têm nome de escrita', () => {
    const verbosEscrita = ['create', 'insert', 'update', 'delete', 'remove', 'set', 'add', 'register', 'record', 'resolve', 'restore', 'assign', 'apply', 'merge', 'import', 'enroll', 'log', 'upsert', 'bulk', 'complete', 'cancel', 'archive', 'activate', 'atribuir', 'atualizar', 'vincular', 'encerrar'];
    for (const r of RELATORIOS.filter((x) => x.automatico)) expect(verbosEscrita).not.toContain(r.rpc.split('_')[0]);
  });
  it('parâmetros começam com p_ e não se repetem dentro do relatório', () => {
    for (const r of RELATORIOS) {
      const nomes = r.params.map((p) => p.nome);
      expect(new Set(nomes).size).toBe(nomes.length);
      if (!r.automatico) for (const n of nomes) expect(n).toMatch(/^p_/);
    }
  });
});

describe('montarArgs', () => {
  const params = [
    { nome: 'p_days', rotulo: 'Dias', tipo: 'int' as const },
    { nome: 'p_min', rotulo: 'Mínimo', tipo: 'num' as const },
    { nome: 'p_uf', rotulo: 'UF', tipo: 'text' as const },
    { nome: 'p_company_id', rotulo: 'Empresa', tipo: 'empresa' as const, obrigatorio: true },
  ];
  it('omite vazios opcionais e converte tipos', () => {
    expect(montarArgs(params, { p_days: '30', p_min: '1,5', p_uf: ' SP ', p_company_id: 'abc' }))
      .toEqual({ p_days: 30, p_min: 1.5, p_uf: 'SP', p_company_id: 'abc' });
    expect(montarArgs(params, { p_company_id: 'abc' })).toEqual({ p_company_id: 'abc' });
  });
  it('exige obrigatório e rejeita número inválido', () => {
    expect(() => montarArgs(params, {})).toThrow('Empresa');
    expect(() => montarArgs(params, { p_company_id: 'x', p_days: '3.5' })).toThrow('inteiro');
    expect(() => montarArgs(params, { p_company_id: 'x', p_min: 'abc' })).toThrow('número');
  });
});

describe('valorPadrao', () => {
  it('resolve datas simbólicas', () => {
    const hoje = new Date(2026, 11, 9);
    expect(valorPadrao({ nome: 'd', rotulo: 'd', tipo: 'date', padrao: 'hoje' }, hoje)).toBe('2026-12-09');
    expect(valorPadrao({ nome: 'd', rotulo: 'd', tipo: 'date', padrao: 'inicio-mes' }, hoje)).toBe('2026-12-01');
    expect(valorPadrao({ nome: 'd', rotulo: 'd', tipo: 'int', padrao: '30' }, hoje)).toBe('30');
  });
});
