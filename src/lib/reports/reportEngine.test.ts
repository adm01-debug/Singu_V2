import { describe, expect, it } from 'vitest';
import { ENTITIES, getValue } from './reportEngine';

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
