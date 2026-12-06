import { describe, it, expect, vi, beforeEach, afterEach } from 'vitest';
import { render, screen } from '@testing-library/react';
import userEvent from '@testing-library/user-event';
import { ErrorBoundary } from './ErrorBoundary';
import { ehErroDeChunk } from '@/lib/chunkLoadError';

const recarregarPagina = vi.fn();

vi.mock('@/lib/chunkLoadError', async () => {
  const real = await vi.importActual<typeof import('@/lib/chunkLoadError')>(
    '@/lib/chunkLoadError'
  );
  return {
    ...real,
    recarregarPagina: () => recarregarPagina(),
    recarregarUmaVezPorChunk: (chave?: string) => {
      const flag = `singu:recarga-chunk:${chave ?? window.location.pathname}`;
      if (window.sessionStorage.getItem(flag)) return false;
      window.sessionStorage.setItem(flag, '1');
      recarregarPagina();
      return true;
    },
  };
});

const MENSAGEM_PRODUCAO =
  'Failed to fetch dynamically imported module: https://singu-v2.vercel.app/assets/js/InteligenciaRamos-zt0vtgAq.js';

function Quebra({ mensagem }: { mensagem: string }): JSX.Element {
  throw new Error(mensagem);
}

describe('ErrorBoundary — chunk desatualizado apos deploy', () => {
  beforeEach(() => {
    recarregarPagina.mockClear();
    window.sessionStorage.clear();
    vi.spyOn(console, 'error').mockImplementation(() => undefined);
  });

  afterEach(() => {
    vi.restoreAllMocks();
  });

  it('reconhece as mensagens reais registradas em error_logs', () => {
    expect(ehErroDeChunk(new Error(MENSAGEM_PRODUCAO))).toBe(true);
    expect(
      ehErroDeChunk(
        new Error(
          'error loading dynamically imported module: http://localhost:8080/assets/js/MFAGuard-B7g1pi-m.js'
        )
      )
    ).toBe(true);
    expect(ehErroDeChunk(new Error('Loading chunk 42 failed.'))).toBe(true);
    expect(ehErroDeChunk(new Error('Cannot read properties of undefined'))).toBe(false);
  });

  it('recarrega a pagina na primeira ocorrencia', () => {
    render(
      <ErrorBoundary>
        <Quebra mensagem={MENSAGEM_PRODUCAO} />
      </ErrorBoundary>
    );
    expect(recarregarPagina).toHaveBeenCalledTimes(1);
  });

  it('nao recarrega de novo na segunda ocorrencia da mesma rota (sem laco)', () => {
    window.sessionStorage.setItem(`singu:recarga-chunk:${window.location.pathname}`, '1');
    render(
      <ErrorBoundary>
        <Quebra mensagem={MENSAGEM_PRODUCAO} />
      </ErrorBoundary>
    );
    expect(recarregarPagina).not.toHaveBeenCalled();
    expect(screen.getByText('Nova versão disponível')).toBeInTheDocument();
    expect(screen.queryByText('Ops! Algo deu errado')).not.toBeInTheDocument();
  });

  it('botao Recarregar agora dispara a recarga', async () => {
    window.sessionStorage.setItem(`singu:recarga-chunk:${window.location.pathname}`, '1');
    render(
      <ErrorBoundary>
        <Quebra mensagem={MENSAGEM_PRODUCAO} />
      </ErrorBoundary>
    );
    await userEvent.click(screen.getByRole('button', { name: /recarregar agora/i }));
    expect(recarregarPagina).toHaveBeenCalledTimes(1);
  });

  it('erro comum continua caindo no card generico, sem recarregar', () => {
    render(
      <ErrorBoundary>
        <Quebra mensagem="Cannot read properties of undefined (reading map)" />
      </ErrorBoundary>
    );
    expect(recarregarPagina).not.toHaveBeenCalled();
    expect(screen.getByText('Ops! Algo deu errado')).toBeInTheDocument();
  });
});
