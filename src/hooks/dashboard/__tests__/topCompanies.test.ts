import { describe, it, expect } from 'vitest';
import { calcularTopCompanies } from '../topCompanies';

type Qualquer = Parameters<typeof calcularTopCompanies>;

const empresa = (id: string, nome: string | null) => ({ id, nome_crm: nome }) as unknown as Qualquer[1][number];
const contato = (id: string, companyId: string | null, score: number | null = null) =>
  ({ id, company_id: companyId, relationship_score: score }) as unknown as Qualquer[0][number];
const interacao = (contactId: string | null, iso: string) =>
  ({ contact_id: contactId, created_at: iso }) as unknown as Qualquer[2][number];

describe('calcularTopCompanies (CORE-052)', () => {
  it('ordena por interacoes e soma contatos e score por empresa', () => {
    const r = calcularTopCompanies(
      [contato('c1', 'e1', 80), contato('c2', 'e1', 60), contato('c3', 'e2', 90)],
      [empresa('e1', 'Alfa'), empresa('e2', 'Beta')],
      [interacao('c1', '2026-11-01T00:00:00Z'), interacao('c2', '2026-11-05T00:00:00Z'), interacao('c3', '2026-11-02T00:00:00Z')],
    );
    expect(r.map(e => e.name)).toEqual(['Alfa', 'Beta']);
    expect(r[0]).toMatchObject({ contactCount: 2, interactionCount: 2, averageScore: 70 });
    expect(r[0].lastInteraction?.toISOString()).toBe('2026-11-05T00:00:00.000Z');
    expect(r[1]).toMatchObject({ contactCount: 1, interactionCount: 1, averageScore: 90 });
  });

  it('ignora interacao de contato que nao pertence a nenhuma empresa carregada', () => {
    const r = calcularTopCompanies(
      [contato('c1', 'e1', 50), contato('orfao', null)],
      [empresa('e1', 'Alfa')],
      [interacao('c1', '2026-11-01T00:00:00Z'), interacao('orfao', '2026-11-02T00:00:00Z'), interacao(null, '2026-11-03T00:00:00Z')],
    );
    expect(r).toHaveLength(1);
    expect(r[0].interactionCount).toBe(1);
  });

  it('ignora contato cuja empresa nao esta na lista carregada', () => {
    const r = calcularTopCompanies([contato('c1', 'inexistente', 70)], [empresa('e1', 'Alfa')], []);
    expect(r).toEqual([]);
  });

  it('empresa sem score nos contatos devolve media 0, nao NaN', () => {
    const r = calcularTopCompanies([contato('c1', 'e1', null)], [empresa('e1', 'Alfa')], []);
    expect(r[0].averageScore).toBe(0);
    expect(Number.isNaN(r[0].averageScore)).toBe(false);
  });

  it('empresa sem nome recebe rotulo em portugues em vez de vazio', () => {
    const r = calcularTopCompanies([contato('c1', 'e1', 10)], [empresa('e1', '   ')], []);
    expect(r[0].name).toBe('Empresa sem nome');
  });

  it('respeita o limite e devolve lista vazia sem dados', () => {
    const contatos = Array.from({ length: 8 }, (_, i) => contato(`c${i}`, `e${i}`, 50));
    const empresas = Array.from({ length: 8 }, (_, i) => empresa(`e${i}`, `E${i}`));
    expect(calcularTopCompanies(contatos, empresas, [])).toHaveLength(5);
    expect(calcularTopCompanies(contatos, empresas, [], 3)).toHaveLength(3);
    expect(calcularTopCompanies([], empresas, [])).toEqual([]);
    expect(calcularTopCompanies(contatos, [], [])).toEqual([]);
  });
});
