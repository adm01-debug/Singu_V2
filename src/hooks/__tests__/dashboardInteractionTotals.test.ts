import { describe, expect, it } from 'vitest';
import { agregarTopCompanies } from '@/hooks/useDashboardInteractions';

const linha = (over: Record<string, unknown> = {}) => ({
  contact_id: 'c1',
  company_id: 'e1',
  company_name: 'Alfa',
  interaction_count: 10,
  relationship_score: 50,
  ...over,
});

describe('agregarTopCompanies', () => {
  it('soma as interações reais da view por empresa e ordena pela soma', () => {
    const resultado = agregarTopCompanies([
      linha({ contact_id: 'c1', company_id: 'e1', interaction_count: 5 }),
      linha({ contact_id: 'c2', company_id: 'e1', interaction_count: 7 }),
      linha({ contact_id: 'c3', company_id: 'e2', company_name: 'Beta', interaction_count: 20 }),
    ]);

    expect(resultado.map(e => e.id)).toEqual(['e2', 'e1']);
    expect(resultado[1].interactionCount).toBe(12);
    expect(resultado[1].contactCount).toBe(2);
  });

  it('calcula a média de score só sobre quem tem score', () => {
    const resultado = agregarTopCompanies([
      linha({ contact_id: 'c1', relationship_score: 40 }),
      linha({ contact_id: 'c2', relationship_score: 61 }),
      linha({ contact_id: 'c3', relationship_score: null }),
    ]);

    expect(resultado[0].averageScore).toBe(51);
  });

  it('devolve score 0 quando nenhum contato da empresa tem score', () => {
    const resultado = agregarTopCompanies([linha({ relationship_score: null })]);
    expect(resultado[0].averageScore).toBe(0);
  });

  it('ignora linhas sem empresa ou sem contato', () => {
    const resultado = agregarTopCompanies([
      linha({ company_id: null }),
      linha({ contact_id: null }),
      linha({ contact_id: 'c9', company_id: 'e9', interaction_count: 1 }),
    ]);

    expect(resultado).toHaveLength(1);
    expect(resultado[0].id).toBe('e9');
  });

  it('usa rótulo neutro quando a empresa não tem nome', () => {
    const resultado = agregarTopCompanies([linha({ company_name: '   ' })]);
    expect(resultado[0].name).toBe('Empresa sem nome');
  });

  it('respeita o limite informado', () => {
    const resultado = agregarTopCompanies(
      Array.from({ length: 8 }, (_, i) => linha({ contact_id: `c${i}`, company_id: `e${i}`, interaction_count: i })),
      3,
    );
    expect(resultado.map(e => e.id)).toEqual(['e7', 'e6', 'e5']);
  });

  it('não inventa a data da última interação', () => {
    expect(agregarTopCompanies([linha()])[0].lastInteraction).toBeNull();
  });
});
