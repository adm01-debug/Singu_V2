import { describe, expect, it, vi, beforeEach } from 'vitest';
import { ENTITIES, getValue, escaparValorPostgrest, runReport } from './reportEngine';

const consultas = vi.hoisted(() => ({ registros: [] as string[], paginas: [] as Array<[number, number]> }));

const dataset = Array.from({ length: 2500 }, (_, i) => ({ id: `c${i}`, first_name: i % 2 === 0 ? 'Ana' : 'Bruno' }));

vi.mock('@/integrations/supabase/client', () => {
  const criarConsulta = () => {
    const query: Record<string, unknown> = {};
    for (const metodo of ['eq', 'neq', 'gt', 'gte', 'lt', 'lte', 'ilike', 'is', 'not', 'order']) {
      query[metodo] = (coluna: string, valor: unknown, extra?: unknown) => {
        const sufixo = extra ? ':' + String(extra) : '';
        consultas.registros.push(metodo + ':' + coluna + '=' + String(valor) + sufixo);
        return query;
      };
    }
    query.range = (inicio: number, fim: number) => {
      consultas.paginas.push([inicio, fim]);
      // Emula o banco: o filtro enviado na URL já vem aplicado no lote devolvido.
      const filtro = consultas.registros.find((r) => r.startsWith('eq:first_name='));
      const linhas = filtro
        ? dataset.filter((linha) => linha.first_name === filtro.split('=')[1])
        : dataset;
      return Promise.resolve({ data: linhas.slice(inicio, fim + 1), error: null });
    };
    return query;
  };
  return { supabase: { from: () => ({ select: () => criarConsulta() }) } };
});

// Colunas que NÃO existem em produção (conferido em information_schema.columns em 2026-12-09).
// Consultar qualquer uma delas devolve erro 42703 e quebra o relatório inteiro.
const COLUNAS_INEXISTENTES_EMPRESAS = ['name', 'city', 'state', 'intent_score'];
const COLUNAS_INEXISTENTES_OPORTUNIDADES = ['title', 'value', 'stage', 'probability', 'expected_close_date'];

describe('reportEngine: colunas existem em produção', () => {
  it('empresas usam nome_crm e não colunas legadas', () => {
    const chaves = ENTITIES.companies.fields.map((f) => f.key);
    expect(chaves).toContain('nome_crm');
    for (const legada of COLUNAS_INEXISTENTES_EMPRESAS) {
      expect(chaves).not.toContain(legada);
    }
  });

  it('oportunidades usam titulo/valor/pipeline_stage/probabilidade/previsao_fechamento', () => {
    const chaves = ENTITIES.deals.fields.map((f) => f.key);
    expect(chaves).toEqual(
      expect.arrayContaining(['titulo', 'valor', 'pipeline_stage', 'probabilidade', 'previsao_fechamento']),
    );
    for (const legada of COLUNAS_INEXISTENTES_OPORTUNIDADES) {
      expect(chaves).not.toContain(legada);
    }
  });

  it('os selects de empresa embutida pedem nome_crm, nunca name', () => {
    expect(ENTITIES.contacts.defaultSelect).toContain('nome_crm');
    expect(ENTITIES.deals.defaultSelect).toContain('nome_crm');
    expect(ENTITIES.contacts.defaultSelect).not.toMatch(/companies\([^)]*\bname\b/);
    expect(ENTITIES.deals.defaultSelect).not.toMatch(/companies\([^)]*\bname\b/);
  });

  it('cidade e estado do contato vêm de company_addresses', () => {
    expect(ENTITIES.contacts.defaultSelect).toContain('company_addresses(cidade, estado)');
    const linha = {
      company: { nome_crm: 'Acme', company_addresses: [{ cidade: 'Campinas', estado: 'SP' }] },
    };
    expect(getValue(linha, 'company.nome_crm')).toBe('Acme');
    expect(getValue(linha, 'company.company_addresses.0.cidade')).toBe('Campinas');
    expect(getValue(linha, 'company.company_addresses.0.estado')).toBe('SP');
  });

  it('empresa sem endereço devolve undefined em vez de quebrar', () => {
    const linha = { company: { nome_crm: 'Sem endereço', company_addresses: [] } };
    expect(getValue(linha, 'company.company_addresses.0.cidade')).toBeUndefined();
  });
});

describe('reportEngine: filtro no servidor e paginacao (FNC-022)', () => {
  beforeEach(() => {
    consultas.registros = [];
    consultas.paginas = [];
  });

  it('manda o filtro para o banco antes do limite em vez de filtrar depois', async () => {
    const resultado = await runReport(
      {
        name: 'contatos ana',
        entity: 'contacts',
        fields: ['first_name'],
        filters: [{ fieldKey: 'first_name', operator: 'eq', value: 'Ana' }],
        aggregations: [{ fieldKey: 'id', fn: 'count' }],
        limit: 100,
      },
      'u-1',
    );

    expect(consultas.registros).toContain('eq:first_name=Ana');
    expect(consultas.paginas).toEqual([[0, 99]]);
    // O banco devolveu só Ana (1250 linhas); o teto de 100 é respeitado e o total conta a página.
    expect(resultado.rows.every((r) => r.first_name === 'Ana')).toBe(true);
    expect(resultado.rows).toHaveLength(100);
  });

  it('pagina a exportacao inteira quando nao ha limite', async () => {
    const resultado = await runReport(
      { name: 'todos', entity: 'contacts', fields: ['first_name'], filters: [], aggregations: [] },
      'u-1',
    );

    expect(consultas.paginas).toEqual([[0, 999], [1000, 1999], [2000, 2999]]);
    expect(resultado.rows).toHaveLength(2500);
  });

  it('escapa curinga e separador do PostgREST no texto livre', async () => {
    expect(escaparValorPostgrest('50%_a,b(c)')).toBe('50\\%\\_a\\,b\\(c\\)');

    await runReport(
      {
        name: 'contem',
        entity: 'contacts',
        fields: ['first_name'],
        filters: [{ fieldKey: 'first_name', operator: 'contains', value: 'a%b' }],
        aggregations: [],
      },
      'u-1',
    );

    expect(consultas.registros).toContain('ilike:first_name=%a\\%b%');
  });
});
