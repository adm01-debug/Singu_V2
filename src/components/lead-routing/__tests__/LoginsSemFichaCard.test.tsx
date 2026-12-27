import { QueryClient, QueryClientProvider } from '@tanstack/react-query';
import { fireEvent, render, screen, waitFor } from '@testing-library/react';
import { beforeEach, describe, expect, it, vi } from 'vitest';

const m = vi.hoisted(() => ({ rpc: vi.fn(), toast: { success: vi.fn(), error: vi.fn() } }));
vi.mock('@/integrations/supabase/client', () => ({ supabase: { rpc: m.rpc, from: () => { const q = { select: () => q, order: () => q, limit: () => Promise.resolve({ data: [], error: null }), not: () => Promise.resolve({ data: [], error: null }) }; return q; } } }));
vi.mock('sonner', () => ({ toast: m.toast }));

import { LoginsSemFichaCard } from '../LoginsSemFichaCard';

const LOGIN = { perfil_id: 'p1', nome: 'Bia', email: 'bia@x', ultimo_acesso: null, ficha_id: 17, ficha_nome: 'Bia Souza', ficha_ativa: true, clientes: 5313, sugestao: 'mesmo nome' };
const abre = () => render(<QueryClientProvider client={new QueryClient({ defaultOptions: { queries: { retry: false } } })}><LoginsSemFichaCard /></QueryClientProvider>);

describe('logins sem ficha', () => {
  beforeEach(() => { m.rpc.mockReset(); m.toast.success.mockReset(); });

  it('mostra a sugestão, só liga quando confirma e deixa desfazer', async () => {
    m.rpc.mockImplementation((n: string) => Promise.resolve({ data: n === 'equipe_logins_sem_ficha' ? [LOGIN] : null, error: null }));
    abre();
    expect(await screen.findByText(/5.313 clientes/)).toBeInTheDocument();
    expect(m.rpc).toHaveBeenCalledTimes(1);
    fireEvent.click(screen.getByRole('button', { name: 'Confirmar a ficha de Bia' }));
    await waitFor(() => expect(m.rpc).toHaveBeenCalledWith('equipe_confirmar_par', { p_perfil_id: 'p1', p_ficha_id: 17 }));
    await waitFor(() => expect(m.toast.success).toHaveBeenCalled());
    m.toast.success.mock.calls[0][1].action.onClick();
    await waitFor(() => expect(m.rpc).toHaveBeenCalledWith('equipe_desfazer_par', { p_perfil_id: 'p1', p_motivo: 'desfeito logo depois de confirmar' }));
  });

  it('sem sugestão, não confirma antes de escolher', async () => {
    m.rpc.mockResolvedValue({ data: [{ ...LOGIN, ficha_id: null, ficha_nome: null, sugestao: null, clientes: 0 }], error: null });
    abre();
    expect(await screen.findByRole('button', { name: 'Confirmar a ficha de Bia' })).toBeDisabled();
  });

  it('sem segundo fator, diz o que falta; outro erro aparece', async () => {
    m.rpc.mockResolvedValue({ data: null, error: { code: '42501', message: 'x' } });
    const { unmount } = abre();
    expect(await screen.findByText(/segundo fator/)).toBeInTheDocument();
    unmount();
    m.rpc.mockResolvedValue({ data: null, error: { code: 'XX000', message: 'x' } });
    abre();
    expect(await screen.findByRole('alert')).toHaveTextContent('Não foi possível ver');
  });
});
