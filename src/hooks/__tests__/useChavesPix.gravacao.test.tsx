import { QueryClient, QueryClientProvider } from '@tanstack/react-query';
import { renderHook } from '@testing-library/react';
import type { ReactNode } from 'react';
import { beforeEach, describe, expect, it, vi } from 'vitest';
import { useRegistrarGravacaoPix, type NovaGravacao } from '../useChavesPix';

const mocks = vi.hoisted(() => ({ upload: vi.fn(), rpc: vi.fn() }));

vi.mock('@/integrations/supabase/client', () => ({
  supabase: { rpc: mocks.rpc, storage: { from: () => ({ upload: mocks.upload }) } },
}));

function registrar(arquivo: File) {
  const cliente = new QueryClient({ defaultOptions: { mutations: { retry: false } } });
  const wrapper = ({ children }: { children: ReactNode }) => (
    <QueryClientProvider client={cliente}>{children}</QueryClientProvider>
  );
  const { result } = renderHook(() => useRegistrarGravacaoPix('empresa-1'), { wrapper });
  const gravacao: NovaGravacao = {
    pixId: 'pix-1', plataforma: 'google_meet', realizadaEm: '2026-12-26T10:00', url: '', arquivo,
  };
  return result.current.mutateAsync(gravacao);
}

describe('useRegistrarGravacaoPix', () => {
  beforeEach(() => {
    mocks.upload.mockReset().mockResolvedValue({ error: null });
    mocks.rpc.mockReset().mockResolvedValue({ error: null });
  });

  it('recusa arquivo que não é vídeo antes de enviar ou registrar', async () => {
    const pdf = new File(['x'], 'nota.pdf', { type: 'application/pdf' });
    await expect(registrar(pdf)).rejects.toThrow('Escolha um arquivo de vídeo.');
    expect(mocks.upload).not.toHaveBeenCalled();
    expect(mocks.rpc).not.toHaveBeenCalled();
  });

  it('envia o vídeo e registra o caminho', async () => {
    await registrar(new File(['x'], 'reuniao.mp4', { type: 'video/mp4' }));
    expect(mocks.upload).toHaveBeenCalledTimes(1);
    expect(mocks.rpc).toHaveBeenCalledWith('chave_pix_registrar_gravacao', expect.objectContaining({
      p_pix_id: 'pix-1', p_gravacao_arquivo: expect.stringMatching(/^empresa-1\/pix-1\/\d+-reuniao\.mp4$/),
    }));
  });
});
