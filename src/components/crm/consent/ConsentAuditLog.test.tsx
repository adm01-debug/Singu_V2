import { render, screen } from '@testing-library/react';
import { QueryClient, QueryClientProvider } from '@tanstack/react-query';
import { beforeEach, describe, expect, it, vi } from 'vitest';
import { ConsentAuditLog } from './ConsentAuditLog';

const filtros = vi.hoisted(() => [] as unknown[][]);

vi.mock('@/hooks/useAuth', () => ({ useAuth: () => ({ user: { id: 'vendedor-1' } }) }));
vi.mock('@/integrations/supabase/client', () => ({
  supabase: {
    from: () => {
      const q = {
        select: () => q,
        eq: (...args: unknown[]) => { filtros.push(args); return q; },
        order: () => q,
        limit: async () => ({
          data: [{ id: '1', consent_type: 'marketing_whatsapp', status: 'revoked', platform: 'whatsapp', source: 'whatsapp_parar', ip_address: null, created_at: '2026-12-28T12:00:00Z' }],
          error: null,
        }),
      };
      return q;
    },
  },
}));

describe('histórico de consentimento na ficha', () => {
  beforeEach(() => { filtros.length = 0; });

  it('mostra o que foi registrado por qualquer pessoa ou pelo sistema, e não só pelo próprio usuário', async () => {
    render(
      <QueryClientProvider client={new QueryClient({ defaultOptions: { queries: { retry: false } } })}>
        <ConsentAuditLog contactId="contato-1" />
      </QueryClientProvider>,
    );
    expect(await screen.findByText('Origem: whatsapp_parar')).toBeInTheDocument();
    expect(filtros).toEqual([['contact_id', 'contato-1']]);
  });
});
