import { describe, expect, it } from 'vitest';
import {
  camposDescartados, lerFiltros, lerObjetoJson, mensagemErroConsole, validarIdentificador, validarLinhas,
  validarPosicaoInicial, validarTabelaPermitida, validarUuid,
} from '@/hooks/consoleDados.regras';
import { validarConsulta, type ConsultaConsole } from '@/hooks/useConsoleDados';

const base: ConsultaConsole = { tabela: 'contacts', filtros: '', ordem: 'created_at', direcao: 'desc', linhas: '50', inicio: '0' };

describe('console de dados — regras', () => {
  it('só aceita tabela da lista liberada', () => {
    expect(validarTabelaPermitida('contacts', ['contacts'])).toBeNull();
    expect(validarTabelaPermitida('auth_users', ['contacts'])).toMatch(/não permitida/);
    expect(validarTabelaPermitida('', ['contacts'])).toMatch(/Escolha/);
  });
  it('valida identificadores, linhas e início', () => {
    expect(validarIdentificador('created_at', 'Campo')).toBeNull();
    expect(validarIdentificador('a; drop table x', 'Campo')).not.toBeNull();
    expect(validarIdentificador('Nome', 'Campo')).not.toBeNull();
    expect(validarLinhas('200')).toBeNull();
    expect(validarLinhas('201')).not.toBeNull();
    expect(validarLinhas('0')).not.toBeNull();
    expect(validarLinhas('1.5')).not.toBeNull();
    expect(validarPosicaoInicial('')).toBeNull();
    expect(validarPosicaoInicial('-1')).not.toBeNull();
    expect(validarPosicaoInicial('2000000')).not.toBeNull();
  });
  it('valida uuid', () => {
    expect(validarUuid('3f2b1c4e-1111-4222-8333-444455556666')).toBeNull();
    expect(validarUuid('123')).not.toBeNull();
  });
  it('lê filtros campo=valor', () => {
    expect(lerFiltros('')).toEqual({ filtros: {} });
    expect(lerFiltros('status=ativo\n cidade = São Paulo ')).toEqual({ filtros: { status: 'ativo', cidade: 'São Paulo' } });
    expect(lerFiltros('semigual')).toHaveProperty('erro');
    expect(lerFiltros('Bad Field=1')).toHaveProperty('erro');
    expect(lerFiltros('user_id=abc')).toHaveProperty('erro');
    expect(lerFiltros(Array.from({ length: 11 }, (_, i) => `c${i}=1`).join('\n'))).toHaveProperty('erro');
    expect(lerFiltros('url=a=b')).toEqual({ filtros: { url: 'a=b' } });
  });
  it('lê objeto JSON', () => {
    expect(lerObjetoJson('{"nome":"x","n":1}')).toEqual({ dados: { nome: 'x', n: 1 } });
    expect(lerObjetoJson('{')).toEqual({ erro: 'JSON inválido.' });
    expect(lerObjetoJson('[1]')).toHaveProperty('erro');
    expect(lerObjetoJson('null')).toHaveProperty('erro');
    expect(lerObjetoJson('{}')).toHaveProperty('erro');
    expect(lerObjetoJson('{"Nome Ruim":1}')).toHaveProperty('erro');
  });
  it('avisa sobre campos protegidos', () => {
    expect(camposDescartados({ id: 1, nome: 'x', user_id: 2 })).toEqual(['id', 'user_id']);
    expect(camposDescartados({ nome: 'x' })).toEqual([]);
  });
  it('traduz erros do banco', () => {
    expect(mensagemErroConsole({ message: 'Table foo not allowed' })).toMatch(/não permitida/);
    expect(mensagemErroConsole({ message: 'column "x" does not exist' })).toMatch(/não existe/);
    expect(mensagemErroConsole({ message: 'null value violates not-null constraint' })).toMatch(/recusou/);
    expect(mensagemErroConsole({ message: 'invalid input syntax for type uuid' })).toMatch(/formato/);
    expect(mensagemErroConsole(new Error('boom'))).toMatch(/Não foi possível/);
  });
  it('valida a consulta inteira', () => {
    expect(validarConsulta(base, ['contacts'])).toEqual({ filtros: {} });
    expect(validarConsulta({ ...base, tabela: 'x' }, ['contacts'])).toHaveProperty('erro');
    expect(validarConsulta({ ...base, ordem: 'a b' }, ['contacts'])).toHaveProperty('erro');
    expect(validarConsulta({ ...base, filtros: 'ruim' }, ['contacts'])).toHaveProperty('erro');
  });
});
