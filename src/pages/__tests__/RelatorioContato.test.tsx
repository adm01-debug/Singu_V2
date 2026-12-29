import { describe, it, expect, vi, beforeEach } from 'vitest';
import { render, screen } from '@testing-library/react';
import { MemoryRouter, Route, Routes } from 'react-router-dom';
import RelatorioContato from '@/pages/RelatorioContato';

const { tabelas } = vi.hoisted(() => ({ tabelas: {} as Record<string, unknown[]> }));

vi.mock('@/integrations/supabase/client', () => ({
  supabase: {
    from: (tabela: string) => {
      const linhas = () => tabelas[tabela] ?? [];
      const consulta = {
        select: () => consulta,
        eq: () => consulta,
        order: () => consulta,
        limit: () => consulta,
        maybeSingle: () => Promise.resolve({ data: linhas()[0] ?? null, error: null }),
        then: (ok: (r: unknown) => unknown) => Promise.resolve({ data: linhas(), error: null }).then(ok),
      };
      return consulta;
    },
  },
}));
vi.mock('@/hooks/useAuth', () => ({ useAuth: () => ({ user: { id: 'u1' } }) }));
vi.mock('@/lib/externalData', () => ({ queryExternalData: () => Promise.resolve({ data: [] }) }));
vi.mock('@/components/crm/behavior/NeuromarketingTimeline', () => ({ NeuromarketingTimeline: () => null }));
vi.mock('@/components/navigation/BackButton', () => ({ BackButton: () => null }));

const renderizar = () =>
  render(
    <MemoryRouter initialEntries={['/relatorio/c1']}>
      <Routes>
        <Route path="/relatorio/:id" element={<RelatorioContato />} />
      </Routes>
    </MemoryRouter>,
  );

describe('RelatorioContato', () => {
  beforeEach(() => {
    for (const chave of Object.keys(tabelas)) delete tabelas[chave];
    tabelas.contacts = [{ id: 'c1', first_name: 'Ana', last_name: 'Lima', behavior: null, relationship_score: null }];
  });

  it('sem análise, mostra estado vazio e nenhum laudo inventado', async () => {
    renderizar();
    expect(await screen.findAllByText(/Ainda não há análise comportamental/)).toHaveLength(2);
    expect(screen.getByText('Nenhum consentimento registrado para este contato.')).toBeInTheDocument();
    const texto = document.body.textContent ?? '';
    for (const inventado of ['45%', 'Límbico', 'Carnegie', 'Prova Social', 'projeto X', '25%', 'Entusiasta', 'Ativo / Implícito', '50/100']) {
      expect(texto).not.toContain(inventado);
    }
  });

  it('com DISC e VAK registrados, mostra os valores do contato', async () => {
    tabelas.disc_analysis_history = [{
      primary_profile: 'S', secondary_profile: 'C', dominance_score: 12, influence_score: 23,
      steadiness_score: 54, conscientiousness_score: 31, profile_summary: 'Resumo do contato', behavior_indicators: ['Pede prazo'],
    }];
    // A mais recente vem zerada (interação sem termo sensorial) e não pode esconder as outras.
    tabelas.vak_analysis_history = [
      { visual_score: 0, auditory_score: 0, kinesthetic_score: 0, digital_score: 0 },
      { visual_score: 10, auditory_score: 70, kinesthetic_score: 10, digital_score: 10 },
      { visual_score: 10, auditory_score: 50, kinesthetic_score: 30, digital_score: 10 },
    ];
    renderizar();
    expect(await screen.findByText('54%')).toBeInTheDocument();
    expect(screen.getByText('60%')).toBeInTheDocument();
    expect(screen.getByText('Média de 2 registro(s) com termos sensoriais.')).toBeInTheDocument();
    expect(screen.getByText('Resumo do contato')).toBeInTheDocument();
    expect(screen.getByText('Pede prazo')).toBeInTheDocument();
    expect(screen.queryByText(/Ainda não há análise comportamental/)).not.toBeInTheDocument();
  });
});
