import { describe, it, expect, vi, beforeEach } from 'vitest';
import { render, screen, act } from '@testing-library/react';
import { AskCrmChat } from '@/components/ask-crm/AskCrmChat';

/**
 * UX-004: o AppLayout dispara `open-ask-crm` (AppLayout.tsx:263) pela command
 * bar, mas o chat não tinha ouvinte — o evento saía e nada abria.
 */
vi.mock('@/hooks/useAskCrm', () => ({
  useAskCrm: () => ({ messages: [], loading: false, ask: vi.fn(), clearMessages: vi.fn() }),
}));

describe('AskCrmChat — abertura por evento', () => {
  beforeEach(() => {
    render(<AskCrmChat />);
  });

  it('começa fechado, mostrando só o botão flutuante', () => {
    expect(screen.getByLabelText('Abrir Ask CRM')).toBeInTheDocument();
  });

  it('abre quando o AppLayout dispara open-ask-crm', () => {
    act(() => {
      window.dispatchEvent(new CustomEvent('open-ask-crm'));
    });
    expect(screen.queryByLabelText('Abrir Ask CRM')).not.toBeInTheDocument();
  });
});
