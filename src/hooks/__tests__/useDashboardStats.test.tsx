import { renderHook } from '@testing-library/react';
import { afterAll, describe, expect, it, vi } from 'vitest';
import { useDashboardStats } from '@/hooks/useDashboardStats';
import type { Tables } from '@/integrations/supabase/types';

type Contato = Tables<'contacts'>;
type Empresa = Tables<'companies'>;
type Interacao = Tables<'interactions'>;

const contato = (dados: Record<string, unknown>): Contato => dados as unknown as Contato;
const empresa = (dados: Record<string, unknown>): Empresa => dados as unknown as Empresa;
const interacao = (dados: Record<string, unknown>): Interacao => dados as unknown as Interacao;

// Quinta-feira ao meio-dia: com "ontem" e "9 dias atras" a semana (que comeca na segunda)
// so dava certo de quarta a domingo; o teste quebrava toda segunda e terca.
vi.useFakeTimers({ toFake: ['Date'] });
vi.setSystemTime(new Date(2026, 5, 11, 12));
afterAll(() => {
  vi.useRealTimers();
});

const hoje = new Date();
const estaSemana = new Date(hoje.getTime() - 24 * 60 * 60 * 1000).toISOString();
const semanaPassada = new Date(hoje.getTime() - 9 * 24 * 60 * 60 * 1000).toISOString();
const mesPassado = new Date(hoje.getFullYear(), hoje.getMonth() - 1, 10).toISOString();

function medir(parametros: Parameters<typeof useDashboardStats>[0]) {
  return renderHook(() => useDashboardStats(parametros)).result.current;
}

describe('useDashboardStats', () => {
  it('enquanto carrega devolve o retrato zerado', () => {
    const stats = medir({ contacts: [], companies: [], interactions: [], loading: true });
    expect(stats.loading).toBe(true);
    expect(stats.totalContacts).toBe(0);
    expect(stats.interactionSparkline).toEqual([]);
  });

  it('usa os totais do servidor quando existem e conta a carteira em memoria', () => {
    const stats = medir({
      contacts: [contato({ id: 'c1', first_name: 'Ana', last_name: 'Lima', relationship_score: 80, created_at: mesPassado })],
      companies: [empresa({ id: 'e1', created_at: mesPassado })],
      interactions: [],
      loading: false,
      totalCompanies: 42,
    });
    expect(stats.totalCompanies).toBe(42);
    expect(stats.totalContacts).toBe(1);
    expect(stats.companyChange).toMatch(/Estável/);
    expect(stats.contactChange).toMatch(/Estável/);
  });

  it('prefere as contagens por semana do servidor ao que veio na primeira pagina', () => {
    const stats = medir({
      contacts: [],
      companies: [],
      interactions: [interacao({ id: 'i1', contact_id: 'c1', created_at: estaSemana })],
      loading: false,
      interactionTotals: { thisWeek: 5, lastWeek: 2, sparkline: [1, 2, 3, 4, 5, 6, 7] },
    });
    expect(stats.weeklyInteractions).toBe(5);
    expect(stats.interactionChange).toBe('+3 vs semana anterior');
    expect(stats.interactionSparkline).toEqual([1, 2, 3, 4, 5, 6, 7]);
  });

  it('calcula sozinho a semana atual, a anterior e o sparkline de sete semanas', () => {
    const stats = medir({
      contacts: [],
      companies: [],
      interactions: [
        interacao({ id: 'i1', contact_id: 'c1', created_at: estaSemana }),
        interacao({ id: 'i2', contact_id: 'c1', created_at: semanaPassada }),
      ],
      loading: false,
    });
    expect(stats.weeklyInteractions).toBe(1);
    expect(stats.interactionChange).toBe('+0 vs semana anterior');
    expect(stats.interactionSparkline).toHaveLength(7);
    expect(stats.interactionSparkline.reduce((soma, valor) => soma + valor, 0)).toBe(2);
  });

  it('compara a media de score com a carteira do mes anterior', () => {
    const stats = medir({
      contacts: [
        contato({ id: 'c1', first_name: 'Ana', last_name: 'Lima', relationship_score: 80, created_at: estaSemana }),
        contato({ id: 'c2', first_name: 'Beto', last_name: 'Souza', relationship_score: 20, created_at: estaSemana }),
        contato({ id: 'c3', first_name: 'Carla', last_name: 'Dias', relationship_score: 20, created_at: mesPassado }),
      ],
      companies: [],
      interactions: [],
      loading: false,
    });
    expect(stats.averageScore).toBe(40);
    expect(stats.scoreChange).toBe('+100% vs mes anterior');
    expect(stats.averageClosingScore).toBeGreaterThan(0);
  });

  it('admite ausencia de historico de score', () => {
    const stats = medir({
      contacts: [contato({ id: 'c1', first_name: 'Ana', last_name: 'Lima', relationship_score: 50, created_at: estaSemana })],
      companies: [],
      interactions: [],
      loading: false,
    });
    expect(stats.scoreChange).toBe('Sem historico');
  });

  it('descarta nomes tecnicos do ranking de contatos e ordena por score', () => {
    const stats = medir({
      contacts: [
        contato({ id: 'c1', first_name: 'Ana', last_name: 'Lima', relationship_score: 90, company_id: 'e1', updated_at: hoje.toISOString() }),
        contato({ id: 'c2', first_name: 'Beto', last_name: 'Souza', relationship_score: 40, updated_at: hoje.toISOString() }),
        contato({ id: 'c3', first_name: 'Whatsapp', last_name: '11999999999', relationship_score: 99 }),
        contato({ id: 'c4', first_name: 'x', last_name: 'y', relationship_score: 99 }),
        contato({ id: 'c5', first_name: 'Sem', last_name: 'Nome', relationship_score: 99 }),
        contato({ id: 'c6', first_name: 'Ana', last_name: 'lima@empresa.com', relationship_score: 99 }),
      ],
      companies: [empresa({ id: 'e1', nome_crm: 'Empresa Um' })],
      interactions: [
        interacao({ id: 'i1', contact_id: 'c1', created_at: estaSemana, title: 'Reuniao', content: 'Falamos de proposta' }),
        interacao({ id: 'i2', contact_id: 'c1', created_at: semanaPassada, title: 'Ligacao', content: 'Retorno' }),
      ],
      loading: false,
    });
    expect(stats.topContacts.map(c => c.id)).toEqual(['c1', 'c2']);
    expect(stats.topContacts[0]).toMatchObject({
      companyName: 'Empresa Um',
      interactionCount: 2,
      lastInteractionSummary: 'Falamos de proposta',
    });
  });

  it('resume as atividades recentes sem repetir nomes genericos', () => {
    const stats = medir({
      contacts: [contato({ id: 'c1', first_name: 'Ana', last_name: 'Lima', relationship_score: 50 })],
      companies: [],
      interactions: [
        interacao({ id: 'i1', contact_id: 'c1', created_at: estaSemana, type: 'message', title: 'Mensagem de Ana Lima (WhatsApp)' }),
        interacao({ id: 'i2', contact_id: null, created_at: estaSemana, type: 'message', title: 'Mensagem Enviada' }),
        interacao({ id: 'i3', contact_id: 'c9', created_at: semanaPassada, type: 'call', title: 'Ligacao de Carla Dias' }),
      ],
      loading: false,
    });
    expect(stats.recentActivities[0]).toMatchObject({ id: 'i1', entityName: 'Ana Lima', description: 'Mensagem via WhatsApp' });
    expect(stats.recentActivities.map(a => a.id)).not.toContain('i2');
    expect(stats.recentActivities[1]).toMatchObject({ entityName: 'Carla Dias', description: 'Ligacao' });
  });

  it('usa o ranking de empresas do servidor quando ele vem preenchido', () => {
    const ranking = [{ id: 'e1', nome: 'Empresa Um', score: 10, contactCount: 1, interactionCount: 2 }];
    const stats = medir({
      contacts: [],
      companies: [],
      interactions: [],
      loading: false,
      topCompaniesServidor: ranking as never,
    });
    expect(stats.topCompanies).toBe(ranking);
  });
});
