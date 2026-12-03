import { cleanup, fireEvent, render } from '@testing-library/react';
import { afterEach, describe, expect, it, vi } from 'vitest';
import { HealthAlertsPanel } from '../HealthAlertsPanel';

const estado = vi.hoisted(() => ({ navigate: vi.fn() }));
let alertas: unknown[] = [];

vi.mock('react-router-dom', () => ({ useNavigate: () => estado.navigate }));
vi.mock('@/hooks/useHealthAlerts', () => ({
  useHealthAlerts: () => ({
    alerts: alertas,
    settings: {},
    loading: false,
    settingsLoading: false,
    dismissAlert: vi.fn(),
    dismissAllAlerts: vi.fn(),
    saveSettings: vi.fn(),
    checkHealthNow: vi.fn(),
  }),
}));
vi.mock('framer-motion', async () => {
  const { createElement } = await import('react');
  const passar = ({ initial, animate, exit, transition, whileHover, whileTap, layout, children, ...resto }: Record<string, unknown>) =>
    ({ ...resto, children }) as Record<string, unknown>;
  return {
    AnimatePresence: ({ children }: { children: unknown }) => createElement('div', null, children as never),
    motion: { div: (props: Record<string, unknown>) => createElement('div', passar(props) as never) },
  };
});

afterEach(cleanup);

function renderCom(alerta: unknown) {
  alertas = [alerta];
  return render(<HealthAlertsPanel />);
}

describe('alertas do painel de saude', () => {
  it('desabilita "Avancar" quando o alerta nao tem contato para abrir', () => {
    const { container } = renderCom({ id: 'a1', created_at: new Date().toISOString(), alert_type: 'critical', title: 'Sem contato', description: 'x', contact_id: null });
    const avancar = container.querySelector('button[aria-label="Avançar"]') as HTMLButtonElement | null;
    expect(avancar).not.toBeNull();
    expect(avancar?.disabled).toBe(true);
  });

  it('navega para a ficha quando o alerta tem contato', () => {
    const { container } = renderCom({ id: 'a2', created_at: new Date().toISOString(), alert_type: 'critical', title: 'Com contato', description: 'x', contact_id: 'contato-1' });
    const avancar = container.querySelector('button[aria-label="Avançar"]') as HTMLButtonElement | null;
    expect(avancar?.disabled).toBe(false);
    fireEvent.click(avancar as HTMLButtonElement);
    expect(estado.navigate).toHaveBeenCalledWith('/contatos/contato-1');
  });
});