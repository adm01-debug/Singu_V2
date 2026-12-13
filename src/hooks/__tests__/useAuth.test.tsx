import { act, render, renderHook, screen, waitFor } from '@testing-library/react';
import { beforeEach, describe, expect, it, vi } from 'vitest';
import { AuthProvider, RequireAuth, useAuth } from '@/hooks/useAuth';

type Ouvinte = (evento: string, sessao: unknown) => void;

const state = vi.hoisted(() => ({
  ouvinte: null as Ouvinte | null,
  desinscrever: vi.fn(),
  getSession: vi.fn(),
  signUp: vi.fn(),
  signIn: vi.fn(),
  signOut: vi.fn(),
  refreshSession: vi.fn(),
  resetPasswordForEmail: vi.fn(),
  onAuthStateChange: vi.fn(),
  invocar: vi.fn(),
  clear: vi.fn(),
  navegar: vi.fn(),
  limparUsuario: vi.fn(),
  logar: vi.fn(),
  avisar: vi.fn(),
  registrarErro: vi.fn(),
  setLogUser: vi.fn(),
}));

vi.mock('@/integrations/supabase/client', () => ({
  supabase: {
    auth: {
      onAuthStateChange: (cb: Ouvinte) => {
        state.ouvinte = cb;
        state.onAuthStateChange(cb);
        return { data: { subscription: { unsubscribe: state.desinscrever } } };
      },
      getSession: (...args: unknown[]) => state.getSession(...args),
      signUp: (...args: unknown[]) => state.signUp(...args),
      signInWithPassword: (...args: unknown[]) => state.signIn(...args),
      signOut: (...args: unknown[]) => state.signOut(...args),
      refreshSession: (...args: unknown[]) => state.refreshSession(...args),
      resetPasswordForEmail: (...args: unknown[]) => state.resetPasswordForEmail(...args),
    },
    functions: { invoke: (...args: unknown[]) => state.invocar(...args) },
  },
}));
vi.mock('react-router-dom', () => ({
  useNavigate: () => state.navegar,
  useLocation: () => ({ pathname: '/contatos', search: '?filtro=ativos', hash: '#topo' }),
}));
vi.mock('@/hooks/useDeviceDetection', () => ({
  useDeviceDetection: () => ({ fingerprint: 'fp-123', deviceName: 'Chrome', browser: 'Chrome', os: 'Windows' }),
}));
vi.mock('@/components/feedback/PageLoadingFallback', () => ({
  PageLoadingFallback: () => <div>carregando</div>,
}));
vi.mock('@/lib/logger', () => ({
  logger: { log: state.logar, warn: state.avisar, error: state.registrarErro },
  setLogUser: state.setLogUser,
}));
vi.mock('@/lib/errorReporting', () => ({ clearUserContext: state.limparUsuario }));
vi.mock('sonner', () => ({ toast: { success: vi.fn(), error: vi.fn(), info: vi.fn() } }));
vi.mock('@tanstack/react-query', async () => {
  const real = await vi.importActual<typeof import('@tanstack/react-query')>('@tanstack/react-query');
  return { ...real, useQueryClient: () => ({ clear: state.clear, invalidateQueries: vi.fn() }) };
});

const sessao = (extra: Record<string, unknown> = {}) => ({
  access_token: 'token',
  expires_at: Math.floor(Date.now() / 1000) + 3600,
  user: { id: 'usuario-A', email: 'a@exemplo.com', user_metadata: {} },
  ...extra,
});

beforeEach(async () => {
  vi.clearAllMocks();
  state.ouvinte = null;
  state.getSession.mockResolvedValue({ data: { session: null } });
  state.signOut.mockResolvedValue({ error: null });
  state.invocar.mockResolvedValue({ data: { allowed: true }, error: null });
  const { toast } = await import('sonner');
  vi.mocked(toast.success).mockClear();
  vi.mocked(toast.error).mockClear();
  vi.mocked(toast.info).mockClear();
});

async function montar() {
  const utils = render(<AuthProvider><div>app</div></AuthProvider>);
  await waitFor(() => expect(screen.getByText('app')).toBeInTheDocument());
  const { result } = renderHook(() => useAuth(), {
    wrapper: ({ children }) => <AuthProvider>{children}</AuthProvider>,
  });
  await waitFor(() => expect(result.current.loading).toBe(false));
  return { ...utils, result };
}

describe('useAuth', () => {
  it('devolve contexto seguro fora do provider em desenvolvimento', () => {
    const { result } = renderHook(() => useAuth());
    expect(result.current.loading).toBe(true);
    expect(result.current.user).toBeNull();
  });

  it('informa que o provider não está montado ao tentar entrar', async () => {
    const { result } = renderHook(() => useAuth());
    await expect(result.current.signIn('a@b.com', 'x')).resolves.toEqual({ error: new Error('AuthProvider not mounted') });
  });
});

describe('AuthProvider', () => {
  it('sem sessão existente termina o carregamento com usuário nulo', async () => {
    const { result } = await montar();
    expect(result.current.user).toBeNull();
    expect(result.current.session).toBeNull();
  });

  it('restaura a sessão existente e valida a política de acesso', async () => {
    state.getSession.mockResolvedValue({ data: { session: sessao() } });
    const { result } = await montar();
    await waitFor(() => expect(result.current.user?.id).toBe('usuario-A'));
    expect(state.invocar).toHaveBeenCalledWith('validate-access', expect.objectContaining({ body: expect.any(Object) }));
  });

  it('avisa sucesso no login e registra dispositivo novo', async () => {
    const { result } = await montar();
    const { toast } = await import('sonner');
    act(() => { state.ouvinte?.('SIGNED_IN', sessao()); });
    await waitFor(() => expect(result.current.user?.id).toBe('usuario-A'));
    expect(toast.success).toHaveBeenCalledWith('Login realizado com sucesso!');
  });

  it('bloqueia acesso quando a política de segurança nega', async () => {
    state.getSession.mockResolvedValue({ data: { session: sessao() } });
    state.invocar.mockResolvedValue({ data: { allowed: false, message: 'Fora da região' }, error: null });
    await montar();
    const { toast } = await import('sonner');
    await waitFor(() => expect(toast.error).toHaveBeenCalledWith('Fora da região'));
    await waitFor(() => expect(state.signOut).toHaveBeenCalled());
  });

  it('segue o login quando a validação de acesso falha', async () => {
    state.getSession.mockResolvedValue({ data: { session: sessao() } });
    state.invocar.mockResolvedValue({ data: null, error: new Error('EF fora') });
    const { result } = await montar();
    await waitFor(() => expect(result.current.user?.id).toBe('usuario-A'));
    expect(state.avisar).toHaveBeenCalled();
  });

  it('limpa o contexto do usuário ao sair', async () => {
    const { result } = await montar();
    act(() => { state.ouvinte?.('SIGNED_OUT', null); });
    await waitFor(() => expect(result.current.user).toBeNull());
    expect(state.limparUsuario).toHaveBeenCalled();
  });

  it('reage a token renovado, perfil atualizado e recuperação de senha', async () => {
    await montar();
    const { toast } = await import('sonner');
    act(() => { state.ouvinte?.('TOKEN_REFRESHED', sessao()); });
    act(() => { state.ouvinte?.('USER_UPDATED', sessao()); });
    act(() => { state.ouvinte?.('PASSWORD_RECOVERY', sessao()); });
    expect(toast.success).toHaveBeenCalledWith('Perfil atualizado!');
    expect(toast.info).toHaveBeenCalledWith('Siga as instruções para recuperar sua senha.');
  });

  it('cadastra usuário e sinaliza verificação de email', async () => {
    state.signUp.mockResolvedValue({ data: { session: null }, error: null });
    const { result } = await montar();
    const resposta = await result.current.signUp('novo@exemplo.com', 'senha123', { first_name: 'Ana' });
    expect(resposta).toEqual({ error: null, needsEmailVerification: true });
    const pedido = state.signUp.mock.calls[0][0] as { email: string; password: string; options: { data?: unknown; emailRedirectTo: string } };
    expect(pedido.email).toBe('novo@exemplo.com');
    expect(pedido.password).toBe('senha123');
    expect(pedido.options.data).toEqual({ first_name: 'Ana' });
    expect(pedido.options.emailRedirectTo).toContain('/');
  });

  it('traduz email já cadastrado', async () => {
    state.signUp.mockResolvedValue({ data: null, error: new Error('already registered') });
    const { result } = await montar();
    const resposta = await result.current.signUp('existe@exemplo.com', 'senha123');
    expect(resposta.error?.message).toBe('Este email já está cadastrado. Tente fazer login.');
  });

  it('repassa erro de cadastro desconhecido', async () => {
    state.signUp.mockResolvedValue({ data: null, error: new Error('senha fraca') });
    const { result } = await montar();
    const resposta = await result.current.signUp('x@exemplo.com', '123');
    expect(resposta.error?.message).toBe('senha fraca');
  });

  it('traduz credenciais inválidas', async () => {
    state.signIn.mockResolvedValue({ data: null, error: new Error('Invalid login credentials') });
    const { result } = await montar();
    const resposta = await result.current.signIn('x@exemplo.com', 'errada');
    expect(resposta.error?.message).toBe('Email ou senha incorretos.');
  });

  it('força redefinição de senha quando a conta exige', async () => {
    state.signIn.mockResolvedValue({
      data: { user: { id: 'usuario-A', email: 'a@exemplo.com', user_metadata: { must_reset_password: true } } },
      error: null,
    });
    const { result } = await montar();
    const { toast } = await import('sonner');
    const resposta = await result.current.signIn('a@exemplo.com', 'senha');
    expect(state.resetPasswordForEmail).toHaveBeenCalledWith('a@exemplo.com', expect.objectContaining({ redirectTo: expect.stringContaining('/reset-password?forced=true') }));
    expect(state.signOut).toHaveBeenCalled();
    expect(toast.info).toHaveBeenCalled();
    expect(resposta.error?.message).toContain('redefinir sua senha');
  });

  it('entra normalmente e registra telemetria de dispositivo', async () => {
    state.signIn.mockResolvedValue({ data: { user: { id: 'usuario-A', email: 'a@exemplo.com', user_metadata: {} } }, error: null });
    const { result } = await montar();
    const resposta = await result.current.signIn('a@exemplo.com', 'senha');
    expect(resposta).toEqual({ error: null });
    expect(state.invocar).toHaveBeenCalledWith('detect-new-device', {
      body: { fingerprint: 'fp-123', device_name: 'Chrome', browser: 'Chrome', os: 'Windows' },
    });
  });

  it('devolve erro quando o login lança exceção', async () => {
    state.signIn.mockRejectedValue(new Error('rede caiu'));
    const { result } = await montar();
    const resposta = await result.current.signIn('a@exemplo.com', 'senha');
    expect(resposta.error?.message).toBe('rede caiu');
  });

  it('encerra a sessão, limpa o cache de dados e avisa', async () => {
    const { result } = await montar();
    const { toast } = await import('sonner');
    await act(async () => { await result.current.signOut(); });
    expect(state.signOut).toHaveBeenCalled();
    expect(state.clear).toHaveBeenCalled();
    expect(toast.success).toHaveBeenCalledWith('Logout realizado com sucesso!');
    expect(result.current.user).toBeNull();
  });

  it('renova a sessão manualmente', async () => {
    state.refreshSession.mockResolvedValue({ data: { session: sessao() }, error: null });
    const { result } = await montar();
    await act(async () => { await result.current.refreshSession(); });
    expect(result.current.user?.id).toBe('usuario-A');
  });

  it('avisa quando a renovação manual falha', async () => {
    state.refreshSession.mockResolvedValue({ data: { session: null }, error: new Error('expirada') });
    const { result } = await montar();
    const { toast } = await import('sonner');
    await act(async () => { await result.current.refreshSession(); });
    expect(toast.error).toHaveBeenCalledWith('Erro ao atualizar sessão.');
  });
});

describe('RequireAuth', () => {
  it('mostra o carregamento enquanto a sessão é verificada', () => {
    state.getSession.mockReturnValue(new Promise(() => {}));
    render(<AuthProvider><RequireAuth><div>protegido</div></RequireAuth></AuthProvider>);
    expect(screen.getByText('carregando')).toBeInTheDocument();
  });

  it('redireciona para o login preservando o destino', async () => {
    render(<AuthProvider><RequireAuth><div>protegido</div></RequireAuth></AuthProvider>);
    await waitFor(() => expect(state.navegar).toHaveBeenCalledWith('/auth', {
      replace: true,
      state: { from: '/contatos?filtro=ativos#topo' },
    }));
    expect(screen.queryByText('protegido')).toBeNull();
  });

  it('libera o conteúdo quando há usuário', async () => {
    state.getSession.mockResolvedValue({ data: { session: sessao() } });
    render(<AuthProvider><RequireAuth><div>protegido</div></RequireAuth></AuthProvider>);
    await waitFor(() => expect(screen.getByText('protegido')).toBeInTheDocument());
    expect(state.navegar).not.toHaveBeenCalled();
  });
});

describe('interceptação de 401', () => {
  it('renova a sessão ao receber 401 e encerra quando a renovação falha', async () => {
    const original = window.fetch;
    const fetchMock = vi.fn().mockResolvedValue({ status: 401 } as Response);
    window.fetch = fetchMock as unknown as typeof window.fetch;
    try {
      const { result } = await montar();
      const { toast } = await import('sonner');
      state.refreshSession.mockResolvedValue({ data: { session: null }, error: new Error('expirada') });
      await act(async () => { await window.fetch('https://projeto.supabase.co/rest/v1/contatos'); });
      await waitFor(() => expect(toast.error).toHaveBeenCalledWith('Sua sessão expirou. Por favor, faça login novamente.'));
      expect(state.signOut).toHaveBeenCalled();
      expect(result.current.user).toBeNull();
    } finally {
      window.fetch = original;
    }
  });

  it('ignora respostas que não são 401', async () => {
    const original = window.fetch;
    const fetchMock = vi.fn().mockResolvedValue({ status: 200 } as Response);
    window.fetch = fetchMock as unknown as typeof window.fetch;
    try {
      await montar();
      await act(async () => { await window.fetch('https://projeto.supabase.co/rest/v1/contatos'); });
      expect(state.refreshSession).not.toHaveBeenCalled();
    } finally {
      window.fetch = original;
    }
  });
});
