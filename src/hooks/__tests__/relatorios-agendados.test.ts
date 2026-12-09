import { describe, expect, it } from 'vitest';
import {
  ErroDeRegra,
  LIMITES,
  analisarCsv,
  datetimeLocalParaIso,
  sugerirMapeamento,
  validarCron,
  validarDestinatarios,
  validarEmailEmMassa,
  validarImportacao,
  validarNome,
  validarReativacao,
  validarRelatorioAgendado,
  validarRelatorioSalvo,
} from '../relatoriosAgendadosRegras';
import { limparBusca } from '../useCampanhasERelatorios';

const agora = new Date('2026-06-01T12:00:00');

describe('validarNome', () => {
  it('aceita e apara', () => expect(validarNome('  Vendas  ')).toBe('Vendas'));
  it('rejeita vazio e acima do limite', () => {
    expect(() => validarNome('   ')).toThrow(ErroDeRegra);
    expect(() => validarNome('a'.repeat(LIMITES.nome + 1))).toThrow(/no máximo/);
    expect(validarNome('a'.repeat(LIMITES.nome))).toHaveLength(LIMITES.nome);
  });
});

describe('validarCron', () => {
  it.each(['0 8 * * *', '*/15 9-17 * * 1-5', '0 8 1,15 * *', '30 23 31 12 7'])('aceita %s', (c) => {
    expect(validarCron(c)).toBe(c);
  });
  it('normaliza espaços', () => expect(validarCron('  0   8 * * * ')).toBe('0 8 * * *'));
  it.each(['', '0 8 * *', '0 8 * * * *', '60 8 * * *', '0 24 * * *', '0 8 0 * *', '0 8 * 13 *', '0 8 * * 8', '5-1 * * * *', '*/0 * * * *', 'a b c d e'])(
    'rejeita "%s"',
    (c) => expect(() => validarCron(c)).toThrow(ErroDeRegra),
  );
});

describe('validarDestinatarios', () => {
  it('separa, normaliza e remove duplicados', () => {
    expect(validarDestinatarios('A@x.com; b@x.com, a@x.com\nc@x.com')).toEqual(['a@x.com', 'b@x.com', 'c@x.com']);
  });
  it.each(['a@b', 'a@.com', 'a@b.', '@x.com', 'a@@x.com', 'a b@x.com'])('rejeita e-mail malformado %s', (e) => {
    expect(() => validarDestinatarios(e.replace(' ', ' '))).toThrow(ErroDeRegra);
  });
  it('rejeita vazio, inválido e excesso', () => {
    expect(() => validarDestinatarios('  ')).toThrow(/ao menos um/);
    expect(() => validarDestinatarios('ok@x.com, ruim')).toThrow(/ruim/);
    const muitos = Array.from({ length: LIMITES.destinatarios + 1 }, (_, i) => `u${i}@x.com`).join(',');
    expect(() => validarDestinatarios(muitos)).toThrow(/No máximo/);
    const limite = Array.from({ length: LIMITES.destinatarios }, (_, i) => `u${i}@x.com`).join(',');
    expect(validarDestinatarios(limite)).toHaveLength(LIMITES.destinatarios);
  });
});

describe('validarRelatorioAgendado', () => {
  const base = { nome: 'Semanal', tipo: 'deals', cron: '0 8 * * 1', destinatarios: 'a@x.com', formato: 'xlsx' };
  it('valida entrada completa', () => {
    expect(validarRelatorioAgendado(base)).toEqual({
      nome: 'Semanal', tipo: 'deals', cron: '0 8 * * 1', destinatarios: ['a@x.com'], formato: 'xlsx',
    });
  });
  it('rejeita formato fora do CHECK do banco e tipo vazio', () => {
    expect(() => validarRelatorioAgendado({ ...base, formato: 'docx' })).toThrow(/Formato/);
    expect(() => validarRelatorioAgendado({ ...base, tipo: ' ' })).toThrow(/tipo/);
  });
});

describe('validarRelatorioSalvo', () => {
  it('remove colunas repetidas e descrição vazia vira undefined', () => {
    expect(validarRelatorioSalvo({ nome: 'R', descricao: ' ', tipo: 'table', colunas: ['a', 'a', 'b'] })).toEqual({
      nome: 'R', descricao: undefined, tipo: 'table', colunas: ['a', 'b'],
    });
  });
  it('rejeita sem colunas, tipo inválido e descrição longa', () => {
    expect(() => validarRelatorioSalvo({ nome: 'R', descricao: '', tipo: 'table', colunas: [] })).toThrow(/coluna/);
    expect(() => validarRelatorioSalvo({ nome: 'R', descricao: '', tipo: 'pizza', colunas: ['a'] })).toThrow(/Tipo/);
    expect(() => validarRelatorioSalvo({ nome: 'R', descricao: 'x'.repeat(LIMITES.descricao + 1), tipo: 'table', colunas: ['a'] }))
      .toThrow(/descrição/);
  });
});

describe('datetimeLocalParaIso', () => {
  it('converte hora local para ISO', () => {
    expect(datetimeLocalParaIso('2026-06-02T09:30')).toBe(new Date('2026-06-02T09:30').toISOString());
  });
  it('rejeita vazio e inválido', () => {
    expect(() => datetimeLocalParaIso('')).toThrow(ErroDeRegra);
    expect(() => datetimeLocalParaIso('nada')).toThrow(/inválidas/);
  });
});

describe('validarEmailEmMassa', () => {
  const base = { templateId: 't1', idsEmpresas: ['a', 'b', 'a'], quando: '2026-06-02T09:00' };
  it('deduplica empresas (o banco insere uma linha por item repetido)', () => {
    const r = validarEmailEmMassa(base, agora);
    expect(r.idsEmpresas).toEqual(['a', 'b']);
    expect(r.quandoIso).toBe(new Date('2026-06-02T09:00').toISOString());
  });
  it('rejeita sem modelo, sem empresas e excesso', () => {
    expect(() => validarEmailEmMassa({ ...base, templateId: '' }, agora)).toThrow(/modelo/);
    expect(() => validarEmailEmMassa({ ...base, idsEmpresas: [] }, agora)).toThrow(/empresa/);
    const muitas = Array.from({ length: LIMITES.empresasEmMassa + 1 }, (_, i) => `e${i}`);
    expect(() => validarEmailEmMassa({ ...base, idsEmpresas: muitas }, agora)).toThrow(/No máximo/);
  });
  it('exige data futura (mín. 1 min) e até 1 ano', () => {
    expect(() => validarEmailEmMassa({ ...base, quando: '2026-05-31T09:00' }, agora)).toThrow(/futuro/);
    expect(() => validarEmailEmMassa({ ...base, quando: '2026-06-01T12:00' }, agora)).toThrow(/futuro/);
    expect(validarEmailEmMassa({ ...base, quando: '2026-06-01T12:01' }, agora).idsEmpresas).toHaveLength(2);
    expect(() => validarEmailEmMassa({ ...base, quando: '2028-01-01T09:00' }, agora)).toThrow(/1 ano/);
  });
});

describe('validarReativacao', () => {
  it('aceita limites 1 e máximo', () => {
    expect(validarReativacao({ nome: 'X', dias: '1' }).dias).toBe(1);
    expect(validarReativacao({ nome: 'X', dias: LIMITES.diasReativacaoMax }).dias).toBe(LIMITES.diasReativacaoMax);
  });
  it('rejeita 0, negativo, decimal, vazio, acima do máximo e nome vazio', () => {
    for (const dias of ['0', '-5', '1.5', '', 'abc', String(LIMITES.diasReativacaoMax + 1)]) {
      expect(() => validarReativacao({ nome: 'X', dias })).toThrow(/dias/);
    }
    expect(() => validarReativacao({ nome: ' ', dias: '30' })).toThrow(/campanha/);
  });
});

describe('analisarCsv', () => {
  it('lê cabeçalho e conta linhas (vírgula, BOM, linhas em branco)', () => {
    expect(analisarCsv('﻿nome,email\r\nA,a@x.com\r\n\r\nB,b@x.com\r\n')).toEqual({
      cabecalho: ['nome', 'email'], totalLinhas: 2,
    });
  });
  it('detecta ponto e vírgula e respeita aspas com quebra de linha', () => {
    const csv = 'nome;obs\n"Ana";"linha1\nlinha2; ainda"\nBia;ok';
    expect(analisarCsv(csv)).toEqual({ cabecalho: ['nome', 'obs'], totalLinhas: 2 });
  });
  it('só cabeçalho = 0 linhas; vazio e cabeçalho repetido falham', () => {
    expect(analisarCsv('a,b').totalLinhas).toBe(0);
    expect(() => analisarCsv('')).toThrow(/vazio/);
    expect(() => analisarCsv('a,A\n1,2')).toThrow(/repetido/);
  });
});

describe('sugerirMapeamento', () => {
  const campos = [{ key: 'email', label: 'Email' }, { key: 'first_name', label: 'Nome' }, { key: 'phone', label: 'Telefone' }];
  it('casa por chave ou rótulo, sem acento, e não repete campo', () => {
    expect(sugerirMapeamento(['E-mail', 'NOME', 'Telefone', 'Nome', 'x'], campos)).toEqual({
      NOME: 'first_name', Telefone: 'phone',
    });
    expect(sugerirMapeamento(['EMAIL'], campos)).toEqual({ EMAIL: 'email' });
  });
});

describe('validarImportacao', () => {
  const base = { nome: 'Carga', entidade: 'companies', arquivo: 'a.csv', totalLinhas: 10, mapeamento: { Nome: 'nome_crm', Obs: '' } };
  it('ignora colunas sem campo e valida', () => {
    expect(validarImportacao(base).mapeamento).toEqual({ Nome: 'nome_crm' });
  });
  it('rejeita entidade fora do CHECK, sem arquivo, 0 linhas e acima do limite', () => {
    expect(() => validarImportacao({ ...base, entidade: 'tickets' })).toThrow(/inválido/);
    expect(() => validarImportacao({ ...base, arquivo: ' ' })).toThrow(/arquivo CSV/);
    expect(() => validarImportacao({ ...base, totalLinhas: 0 })).toThrow(/linhas de dados/);
    expect(() => validarImportacao({ ...base, totalLinhas: LIMITES.linhasImportacao + 1 })).toThrow(/limite/);
    expect(validarImportacao({ ...base, totalLinhas: LIMITES.linhasImportacao }).totalLinhas).toBe(LIMITES.linhasImportacao);
  });
  it('rejeita mapeamento vazio e campo duplicado', () => {
    expect(() => validarImportacao({ ...base, mapeamento: { Obs: '' } })).toThrow(/ao menos uma coluna/);
    expect(() => validarImportacao({ ...base, mapeamento: { A: 'x', B: 'x' } })).toThrow(/mesmo campo/);
  });
});

describe('limparBusca', () => {
  it('remove caracteres de sintaxe do filtro', () => {
    expect(limparBusca(' ac%me,(ltda)* ')).toBe('ac me ltda');
  });
});
