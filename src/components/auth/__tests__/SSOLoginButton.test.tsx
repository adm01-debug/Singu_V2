import { describe, it, expect, vi, beforeEach } from 'vitest';
import { render, screen, fireEvent, waitFor } from '@testing-library/react';
import { SSOLoginButton } from '@/components/auth/SSOLoginButton';
import { dominioDoEmail } from '@/lib/sso';

const mocks = vi.hoisted(() => ({
  signInWithSSO: vi.fn(),
  toastError: vi.fn(),
}));

vi.mock('@/integrations/supabase/client', () => ({
  supabase: { auth: { signInWithSSO: mocks.signInWithSSO } },
}));
vi.mock('sonner', () => ({ toast: { error: mocks.toastError } }));

describe('dominioDoEmail', () => {
  it('extrai o domínio em minúsculas', () => {
    expect(dominioDoEmail(' Ana@PromoBrindes.com.br ')).toBe('promobrindes.com.br');
  });
  it('recusa e-mail sem domínio válido', () => {
    expect(dominioDoEmail('ana')).toBeNull();
    expect(dominioDoEmail('ana@local')).toBeNull();
    expect(dominioDoEmail('@empresa.com')).toBeNull();
  });
});

describe('SSOLoginButton', () => {
  beforeEach(() => {
    mocks.signInWithSSO.mockReset();
    mocks.toastError.mockReset();
  });

  it('pede o e-mail corporativo antes de chamar o Supabase', () => {
    render(<SSOLoginButton email="" />);
    fireEvent.click(screen.getByRole('button', { name: /SSO corporativo/ }));
    expect(mocks.signInWithSSO).not.toHaveBeenCalled();
    expect(mocks.toastError).toHaveBeenCalledWith('Digite seu e-mail corporativo para entrar com SSO');
  });

  it('inicia o SSO pelo domínio e volta para /sso/callback', async () => {
    mocks.signInWithSSO.mockResolvedValue({ data: null, error: new Error('No SSO provider') });
    render(<SSOLoginButton email="ana@empresa.com" />);
    fireEvent.click(screen.getByRole('button', { name: /SSO corporativo/ }));
    await waitFor(() => expect(mocks.toastError).toHaveBeenCalled());
    expect(mocks.signInWithSSO).toHaveBeenCalledWith({
      domain: 'empresa.com',
      options: { redirectTo: `${window.location.origin}/sso/callback` },
    });
    expect(screen.getByRole('button', { name: /SSO corporativo/ })).not.toBeDisabled();
  });
});
