import { beforeEach, describe, expect, it, vi } from 'vitest';
import { fireEvent, render, screen, waitFor } from '@testing-library/react';
import { QueryClient, QueryClientProvider } from '@tanstack/react-query';
import { ConsentRegisterDialog } from './ConsentRegisterDialog';

const api = vi.hoisted(() => ({ insert: vi.fn() }));
vi.mock('@/integrations/supabase/client', () => ({
  supabase: { from: () => ({ insert: api.insert }) },
}));
vi.mock('@/hooks/useAuth', () => ({
  useAuth: () => ({ user: { id: 'user-1', email: 'teste@singu.app' } }),
}));
vi.mock('sonner', () => ({ toast: { success: vi.fn(), error: vi.fn() } }));
vi.mock('@/lib/logger', () => ({ logger: { error: vi.fn(), warn: vi.fn(), info: vi.fn() } }));

function renderDialog() {
  const client = new QueryClient({ defaultOptions: { mutations: { retry: false } } });
  return render(
    <QueryClientProvider client={client}>
      <ConsentRegisterDialog contactId="contato-1" />
    </QueryClientProvider>,
  );
}

describe('ConsentRegisterDialog — produtor do log de consentimento (LGPD)', () => {
  beforeEach(() => {
    vi.clearAllMocks();
    api.insert.mockResolvedValue({ error: null });
  });

  it('grava o consentimento do contato com dono e origem da ficha', async () => {
    renderDialog();
    fireEvent.click(screen.getByRole('button', { name: 'Registrar' }));
    fireEvent.click(await screen.findByRole('button', { name: 'Registrar consentimento' }));
    await waitFor(() => expect(api.insert).toHaveBeenCalledWith({
      user_id: 'user-1',
      contact_id: 'contato-1',
      consent_type: 'marketing_email',
      status: 'granted',
      source: 'ficha_contato',
      platform: 'singu',
      metadata: { registrado_por: 'user-1', canal: 'manual' },
    }));
  });

  it('mostra o erro do banco e não fecha o diálogo quando a gravação falha', async () => {
    api.insert.mockResolvedValue({ error: { message: 'permission denied for table crm_consent_audit_logs' } });
    renderDialog();
    fireEvent.click(screen.getByRole('button', { name: 'Registrar' }));
    fireEvent.click(await screen.findByRole('button', { name: 'Registrar consentimento' }));
    expect(await screen.findByRole('alert')).toBeInTheDocument();
    expect(screen.getByRole('button', { name: 'Registrar consentimento' })).toBeInTheDocument();
  });
});
