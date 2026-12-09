import { describe, expect, it } from 'vitest';
import {
  camposAlterados, celulaCsv, descreverAcaoAuditoria, linhasParaCsv, mensagemDeErroExportacao, nomeDoArquivo,
  resumoExportacao, validarDiasAuditoria, validarEmpresaEscolhida, validarInicio, validarPeriodoExportacao,
  validarQuantidade, validarRegistroAuditoria, validarSituacaoEmpresa, validarTabelaAuditoria, validarUf,
} from '@/hooks/exportacoes.regras';
import { EXPORTACOES, MAXIMO_EMPRESAS_LOTE, validarExportacao } from '@/hooks/exportacoesCatalogo';

const UUID = '3f2b8c1e-9a4d-4e6f-8b7a-1c2d3e4f5a6b';
const ex = (id: string) => EXPORTACOES.find((e) => e.id === id)!;

describe('validarQuantidade', () => {
  it('aceita inteiros dentro do limite', () => {
    expect(validarQuantidade('1')).toBeNull();
    expect(validarQuantidade(' 50000 ')).toBeNull();
  });
  it('recusa vazio, zero, negativo, decimal e acima do máximo', () => {
    for (const t of ['', '0', '-5', '1.5', 'abc', '50001']) expect(validarQuantidade(t)).not.toBeNull();
  });
  it('respeita máximo e rótulo próprios', () => {
    expect(validarQuantidade('1001', 1000, 'Linhas')).toContain('Linhas');
  });
});

describe('validarInicio / validarPeriodoExportacao / validarEmpresaEscolhida', () => {
  it('início vazio vale 0 e negativo é recusado', () => {
    expect(validarInicio('')).toBeNull();
    expect(validarInicio('-1')).not.toBeNull();
    expect(validarInicio('3000000')).not.toBeNull();
  });
  it('período: datas válidas e ordem', () => {
    expect(validarPeriodoExportacao('', '')).toBeNull();
    expect(validarPeriodoExportacao('2026-01-01', '2026-01-31')).toBeNull();
    expect(validarPeriodoExportacao('2026-02-01', '2026-01-31')).toContain('depois');
    expect(validarPeriodoExportacao('01/02/2026', '')).toContain('inicial');
    expect(validarPeriodoExportacao('', '2026-13-40')).toContain('final');
  });
  it('empresa exige UUID', () => {
    expect(validarEmpresaEscolhida(UUID)).toBeNull();
    expect(validarEmpresaEscolhida('')).not.toBeNull();
    expect(validarEmpresaEscolhida('1; drop table')).not.toBeNull();
  });
});

describe('CSV', () => {
  it('escapa aspas, vírgulas e quebras de linha', () => {
    expect(celulaCsv('a,b')).toBe('"a,b"');
    expect(celulaCsv('diz "oi"')).toBe('"diz ""oi"""');
    expect(celulaCsv('l1\nl2')).toBe('"l1\nl2"');
    expect(celulaCsv(null)).toBe('');
    expect(celulaCsv(0)).toBe('0');
  });
  it('neutraliza fórmulas mas preserva números negativos', () => {
    expect(celulaCsv('=SOMA(A1)')).toBe("'=SOMA(A1)");
    expect(celulaCsv('+55 11 9999')).toBe("'+55 11 9999");
    expect(celulaCsv('@cmd')).toBe("'@cmd");
    expect(celulaCsv('-12,5')).toBe('"-12,5"');
    expect(celulaCsv(-3)).toBe('-3');
  });
  it('serializa objetos como JSON', () => {
    expect(celulaCsv({ a: 1 })).toBe('"{""a"":1}"');
  });
  it('monta cabeçalho e linhas com BOM; sem linhas devolve null', () => {
    const csv = linhasParaCsv([{ nome: 'Ana', valor: 10 }, { nome: 'Bia, Ltda', valor: null }]);
    expect(csv).toBe('﻿nome,valor\r\nAna,10\r\n"Bia, Ltda",');
    expect(linhasParaCsv([])).toBeNull();
  });
});

describe('arquivo e resumo', () => {
  it('nome sem acento, em minúsculas e com data local', () => {
    expect(nomeDoArquivo('Empresas — visão completa', new Date(2026, 11, 9), 'csv')).toBe('empresas_visao_completa_2026-12-09.csv');
    expect(nomeDoArquivo('???', new Date(2026, 0, 5), 'json')).toBe('exportacao_2026-01-05.json');
  });
  it('resumo no singular e no plural', () => {
    expect(resumoExportacao(1, 'csv')).toBe('1 linha exportada.');
    expect(resumoExportacao(1500, 'csv')).toContain('linhas exportadas');
    expect(resumoExportacao(1, 'json')).toContain('JSON');
  });
});

describe('auditoria', () => {
  it('tabela só aceita nome técnico', () => {
    expect(validarTabelaAuditoria('companies')).toBeNull();
    for (const t of ['', 'Companies', 'a b', "x';--", '1abc']) expect(validarTabelaAuditoria(t)).not.toBeNull();
  });
  it('registro e dias', () => {
    expect(validarRegistroAuditoria('abc')).toBeNull();
    expect(validarRegistroAuditoria('')).not.toBeNull();
    expect(validarRegistroAuditoria('x'.repeat(81))).not.toBeNull();
    expect(validarDiasAuditoria('365')).toBeNull();
    expect(validarDiasAuditoria('366')).not.toBeNull();
  });
  it('traduz ações e mantém as desconhecidas', () => {
    expect(descreverAcaoAuditoria('update')).toBe('Alteração');
    expect(descreverAcaoAuditoria('TRUNCATE')).toBe('TRUNCATE');
    expect(descreverAcaoAuditoria(null)).toBe('Ação não informada');
  });
  it('campos alterados ignoram carimbos e aceitam nulos', () => {
    expect(camposAlterados({ a: 1, b: 2, updated_at: 'x' }, { a: 1, b: 3, c: 4, updated_at: 'y' })).toEqual(['b', 'c']);
    expect(camposAlterados(null, { z: 1 })).toEqual(['z']);
    expect(camposAlterados(null, null)).toEqual([]);
  });
  it('mensagens de erro do banco', () => {
    expect(mensagemDeErroExportacao({ message: 'Unauthorized: cannot perform' })).toContain('permissão');
    expect(mensagemDeErroExportacao({ message: 'canceling statement due to statement timeout' })).toContain('demorou');
    expect(mensagemDeErroExportacao(null)).toContain('Tente de novo');
  });
});

describe('catálogo de exportações', () => {
  it('ids únicos e cada função do banco aparece no catálogo', () => {
    const ids = EXPORTACOES.map((e) => e.id);
    expect(new Set(ids).size).toBe(ids.length);
    expect(EXPORTACOES.length).toBe(16);
  });
  it('quantidade padrão é válida e excesso é recusado', () => {
    expect(validarExportacao(ex('empresas_basico'), { campos: {}, empresas: [], userId: 'u' })).toBeNull();
    expect(validarExportacao(ex('empresas_basico'), { campos: { quantidade: '999999' }, empresas: [], userId: 'u' })).not.toBeNull();
  });
  it('empresa única exige seleção; lote exige 1..200', () => {
    expect(validarExportacao(ex('empresa_completa'), { campos: {}, empresas: [], userId: 'u' })).not.toBeNull();
    expect(validarExportacao(ex('empresa_completa'), { campos: {}, empresas: [UUID], userId: 'u' })).toBeNull();
    expect(validarExportacao(ex('empresas_lote'), { campos: {}, empresas: [], userId: 'u' })).not.toBeNull();
    const muitas = Array.from({ length: MAXIMO_EMPRESAS_LOTE + 1 }, () => UUID);
    expect(validarExportacao(ex('empresas_lote'), { campos: {}, empresas: muitas, userId: 'u' })).toContain('no máximo');
  });
  it('período de interações é validado', () => {
    expect(validarExportacao(ex('interacoes_bi'), { campos: { de: '2026-03-01', ate: '2026-02-01' }, empresas: [], userId: 'u' })).not.toBeNull();
    expect(validarExportacao(ex('interacoes_bi'), { campos: {}, empresas: [], userId: 'u' })).toBeNull();
  });
  it('filtros de empresas: situação do enum e UF de duas letras', () => {
    expect(validarSituacaoEmpresa('')).toBeNull();
    expect(validarSituacaoEmpresa('suspenso')).toBeNull();
    expect(validarSituacaoEmpresa('Ativo')).not.toBeNull();
    expect(validarUf('sp')).toBeNull();
    expect(validarUf('SPP')).not.toBeNull();
    const e = ex('empresas_filtros');
    expect(validarExportacao(e, { campos: { situacaoEmpresa: 'ativo', uf: 'SP' }, empresas: [], userId: 'u' })).toBeNull();
    expect(validarExportacao(e, { campos: { situacaoEmpresa: 'x' }, empresas: [], userId: 'u' })).toContain('Situação');
    expect(validarExportacao(e, { campos: { uf: '1' }, empresas: [], userId: 'u' })).toContain('UF');
  });
  it('contatos por empresa não exige empresa', () => {
    expect(validarExportacao(ex('contatos_por_empresa'), { campos: {}, empresas: [], userId: 'u' })).toBeNull();
  });
  it('início inválido bloqueia paginação', () => {
    expect(validarExportacao(ex('empresas_completo'), { campos: { inicio: '-3' }, empresas: [], userId: 'u' })).not.toBeNull();
  });
});
