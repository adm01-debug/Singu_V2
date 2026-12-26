import { describe, it, expect, vi } from 'vitest';
import { render, screen } from '@testing-library/react';
import { EffectivenessWidget } from '../EffectivenessWidget';

const { estado } = vi.hoisted(() => ({ estado: { data: null as Record<string, unknown> | null } }));

vi.mock('@/hooks/useContactEffectiveness', () => ({
  useContactEffectiveness: () => ({ data: estado.data, isLoading: false, error: null, refetch: vi.fn() }),
}));

// Resposta real da RPC get_contact_effectiveness: constantes junto do único dado medido.
const respostaDaRpc = {
  total_interactions: 7,
  overall_score: 35,
  conversion_rate: 0,
  avg_deal_size: 0,
  response_rate: 75,
  best_channel: 'email',
  best_time_slot: 'morning',
  recommendations: ['Mantenha contato regular'],
};

describe('EffectivenessWidget', () => {
  it('mostra só o total medido, sem os números fixos da RPC', () => {
    estado.data = respostaDaRpc;
    render(<EffectivenessWidget contactId="c1" />);
    expect(screen.getByText('7')).toBeInTheDocument();
    const texto = document.body.textContent ?? '';
    for (const inventado of ['7500%', '75%', '35/100', 'R$', 'morning', 'Mantenha contato regular']) {
      expect(texto).not.toContain(inventado);
    }
  });

  it('sem interações, mostra o estado vazio', () => {
    estado.data = { ...respostaDaRpc, total_interactions: 0 };
    render(<EffectivenessWidget contactId="c1" />);
    expect(screen.getByText('Sem interações nos últimos 90 dias')).toBeInTheDocument();
  });
});
