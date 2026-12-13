import { createElement, type ReactNode } from 'react';
import { MemoryRouter } from 'react-router-dom';
import { render } from '@testing-library/react';
import { describe, expect, it, vi } from 'vitest';

/**
 * FRON-223: o detector de rage click tem de ser montado UMA vez, no roteador, e
 * não dentro do AppLayout — admin, /whatsapp e páginas públicas não passam pelo
 * AppLayout, e duas montagens duplicariam os sinais.
 */
const detector = vi.hoisted(() => vi.fn());

vi.mock('@/hooks/useRageClickDetector', () => ({ useRageClickDetector: detector }));
vi.mock('@/components/layout/AppLayout', () => ({
  AppLayout: ({ children }: { children: ReactNode }) => <div>{children}</div>,
}));
vi.mock('@/hooks/useAuth', () => ({
  RequireAuth: ({ children }: { children: ReactNode }) => <>{children}</>,
  useAuth: () => ({ user: { id: 'dono' }, signOut: vi.fn() }),
}));
vi.mock('@/hooks/useWebVitals', () => ({ useWebVitals: vi.fn() }));
vi.mock('@/hooks/useViewTransitions', () => ({ useViewTransitions: vi.fn() }));
vi.mock('@/hooks/useOnlineStatus', () => ({ useOnlineStatus: vi.fn() }));
vi.mock('@/hooks/useCircuitBreakerHandler', () => ({ useCircuitBreakerHandler: vi.fn() }));
vi.mock('@/components/auth/RequirePermission', () => ({
  RequirePermission: ({ children }: { children: ReactNode }) => <>{children}</>,
}));
vi.mock('../lazyPages', async (importOriginal) => {
  const real = (await importOriginal()) as Record<string, unknown>;
  const stub = (nome: string) => ({ children }: { children?: ReactNode }) =>
    createElement('div', null, children ?? `pagina:${nome}`);
  return Object.fromEntries(Object.keys(real).map((nome) => [nome, stub(nome)]));
});

describe('FRON-223 — detector de rage click no nível do roteador', () => {
  it('monta o detector uma única vez ao renderizar as rotas', async () => {
    const { AppRoutes } = await import('../AppRoutes');

    render(
      <MemoryRouter initialEntries={['/tarefas']}>
        <AppRoutes />
      </MemoryRouter>,
    );

    expect(detector).toHaveBeenCalledTimes(1);
  });
});
