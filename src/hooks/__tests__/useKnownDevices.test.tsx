import type { ReactNode } from 'react';
import { beforeEach, describe, expect, it, vi } from 'vitest';
import { act, renderHook, waitFor } from '@testing-library/react';
import { QueryClient, QueryClientProvider } from '@tanstack/react-query';
import { toast } from 'sonner';
import { useKnownDevices } from '../useKnownDevices';

const api = vi.hoisted(() => ({ update: vi.fn(), eq: vi.fn(), signOut: vi.fn() }));
vi.mock('@/integrations/supabase/client', () => ({
  supabase: { from: () => ({ update: api.update }), auth: { signOut: api.signOut } },
}));
vi.mock('@/hooks/useAuth', () => ({ useAuth: () => ({ user: { id: 'user-1' } }) }));
vi.mock('../useAuth', () => ({ useAuth: () => ({ user: { id: 'user-1' } }) }));
vi.mock('sonner', () => ({ toast: { success: vi.fn(), error: vi.fn() } }));

function montar() {
  const client = new QueryClient();
  const wrapper = ({ children }: { children: ReactNode }) => (
    <QueryClientProvider client={client}>{children}</QueryClientProvider>
  );
  return renderHook(() => useKnownDevices(false), { wrapper });
}

describe('useKnownDevices: revogar', () => {
  beforeEach(() => {
    vi.clearAllMocks();
    api.update.mockReturnValue({ eq: api.eq });
    api.eq.mockResolvedValue({ error: null });
    api.signOut.mockResolvedValue({ error: null });
  });

  it('marca o aparelho e encerra as outras sessões, mantendo a atual', async () => {
    const { result } = montar();
    await act(() => result.current.revogar.mutateAsync('disp-1'));
    expect(api.update).toHaveBeenCalledWith(expect.objectContaining({ is_revoked: true }));
    expect(api.eq).toHaveBeenCalledWith('id', 'disp-1');
    expect(api.signOut).toHaveBeenCalledWith({ scope: 'others' });
    await waitFor(() => expect(toast.success).toHaveBeenCalledWith('Dispositivo revogado e outras sessões encerradas.'));
  });

  it('não anuncia sucesso quando as sessões não são encerradas', async () => {
    api.signOut.mockResolvedValue({ error: new Error('falhou') });
    const { result } = montar();
    await act(async () => { result.current.revogar.mutate('disp-1'); });
    await waitFor(() => expect(toast.error).toHaveBeenCalledWith(expect.stringContaining('não foram encerradas')));
    expect(toast.success).not.toHaveBeenCalled();
  });

  it('não encerra sessões se a marca não foi gravada', async () => {
    api.eq.mockResolvedValue({ error: new Error('sem permissão') });
    const { result } = montar();
    await act(async () => { result.current.revogar.mutate('disp-1'); });
    await waitFor(() => expect(toast.error).toHaveBeenCalled());
    expect(api.signOut).not.toHaveBeenCalled();
  });
});
