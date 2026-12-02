import { describe, it, expect } from 'vitest';
import {
  entityConfigs,
  buildSelectExpression,
  extractColumnValue,
  type ColumnConfig,
} from '@/data/exporterConfigs';

/**
 * CORE-017: a exportação de empresas pedia `name`, `email`, `phone` e `city`,
 * que não são colunas de `companies` — o PostgREST recusava a consulta e o
 * padrão da tela falhava. Estes testes travam o contrato com o banco real.
 */
describe('exporterConfigs — empresas', () => {
  const colunas = entityConfigs.companies.columns;

  it('não pede nenhuma coluna escalar que não existe em companies', () => {
    const inexistentes = ['name', 'city', 'state', 'address'];
    const escalaresPedidas = colunas.filter(col => !col.from).map(col => col.key);
    expect(escalaresPedidas.filter(key => inexistentes.includes(key))).toEqual([]);
    expect(escalaresPedidas).toContain('nome_crm');
  });

  it('tira email, telefone, cidade e estado das tabelas relacionais', () => {
    const relacionais = Object.fromEntries(
      colunas.filter(col => col.from).map(col => [col.key, col.from?.relation]),
    );
    expect(relacionais).toEqual({
      email: 'company_emails',
      phone: 'company_phones',
      city: 'company_addresses',
      state: 'company_addresses',
    });
  });

  it('não repete a mesma relação na expressão de select', () => {
    const selecionadas = colunas.filter(col => col.selected);
    const expr = buildSelectExpression(selecionadas);
    // `city` e `state` saem da mesma relação: ela tem de aparecer uma única vez.
    expect(expr.match(/company_addresses\(/g) ?? []).toHaveLength(1);
    expect(expr).toContain('company_addresses(cidade,estado,is_primary)');
    expect(expr).toContain('nome_crm');
  });
});

describe('extractColumnValue', () => {
  const escalar: ColumnConfig = { key: 'nome_crm', label: 'Nome', selected: true };
  const relacional: ColumnConfig = {
    key: 'email', label: 'Email', selected: true,
    select: 'company_emails(email,is_primary)',
    from: { relation: 'company_emails', field: 'email' },
  };

  it('devolve o valor escalar da própria linha', () => {
    expect(extractColumnValue({ nome_crm: 'Acme' }, escalar)).toBe('Acme');
  });

  it('prefere o registro primário da relação', () => {
    const row = {
      company_emails: [
        { email: 'secundario@acme.com', is_primary: false },
        { email: 'principal@acme.com', is_primary: true },
      ],
    };
    expect(extractColumnValue(row, relacional)).toBe('principal@acme.com');
  });

  it('cai no primeiro registro quando nenhum é primário', () => {
    const row = { company_emails: [{ email: 'unico@acme.com', is_primary: false }] };
    expect(extractColumnValue(row, relacional)).toBe('unico@acme.com');
  });

  it('devolve null quando a relação vem vazia ou ausente', () => {
    expect(extractColumnValue({ company_emails: [] }, relacional)).toBeNull();
    expect(extractColumnValue({}, relacional)).toBeNull();
  });
});
