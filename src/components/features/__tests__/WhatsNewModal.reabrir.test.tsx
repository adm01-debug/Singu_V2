import { describe, expect, it, vi, beforeEach } from 'vitest';
import { act, render, screen } from '@testing-library/react';
import { WhatsNewModal, useWhatsNew } from '../WhatsNewModal';

vi.mock('@/hooks/useAuth', () => ({ useAuth: () => ({ user: { id: 'u1' } }) }));

function BotaoNovidades() {
  const { show } = useWhatsNew();
  return <button onClick={show}>Novidades do sistema</button>;
}

describe('Novidades — reabrir sob demanda', () => {
  beforeEach(() => localStorage.clear());

  it('versão já vista não abre sozinha, e o disparador da barra de comandos reabre', async () => {
    localStorage.setItem('relateiq-whats-new-seen-u1', '2.0.0');
    render(<><WhatsNewModal /><BotaoNovidades /></>);
    expect(screen.queryByText(/Novidades v2\.0\.0/)).toBeNull();

    await act(async () => { screen.getByText('Novidades do sistema').click(); });
    expect(await screen.findByText(/Novidades v2\.0\.0/)).toBeTruthy();
    expect(localStorage.getItem('relateiq-whats-new-seen-u1')).toBeNull();
  });
});
