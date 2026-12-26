import { beforeEach, describe, expect, it, vi } from 'vitest';
import { fireEvent, render, screen, waitFor } from '@testing-library/react';
import { toast } from 'sonner';
import { ChangePasswordDialog } from './ChangePasswordDialog';
import { DeleteAccountDialog } from './DeleteAccountDialog';

const api = vi.hoisted(() => ({
  updateUser: vi.fn(),
  rpc: vi.fn(),
  createClient: vi.fn(),
  signIn: vi.fn(),
  signOut: vi.fn(),
  checkPassword: vi.fn(),
}));
vi.mock('@supabase/supabase-js', () => ({ createClient: api.createClient }));
vi.mock('@/hooks/usePasswordBreachCheck', () => ({
  usePasswordBreachCheck: () => ({ checkPassword: api.checkPassword }),
}));
vi.mock('@/integrations/supabase/client', () => ({
  supabase: { auth: { updateUser: api.updateUser }, rpc: api.rpc },
}));
vi.mock('@/hooks/useAuth', () => ({
  useAuth: () => ({ user: { id: 'user-1', email: 'teste@singu.app' } }),
}));
vi.mock('sonner', () => ({ toast: { success: vi.fn(), error: vi.fn() } }));
vi.mock('@/lib/logger', () => ({ logger: { error: vi.fn(), warn: vi.fn(), info: vi.fn() } }));

async function preencher(nova: string, confirmacao = nova) {
  render(<ChangePasswordDialog />);
  fireEvent.click(screen.getByRole('button', { name: 'Alterar' }));
  fireEvent.change(await screen.findByLabelText('Senha atual'), { target: { value: 'SenhaAntiga123' } });
  fireEvent.change(screen.getByLabelText('Nova senha'), { target: { value: nova } });
  fireEvent.change(screen.getByLabelText('Confirmar nova senha'), { target: { value: confirmacao } });
  fireEvent.click(screen.getByRole('button', { name: 'Salvar nova senha' }));
}

describe('Configurações › Segurança: alterar senha', () => {
  beforeEach(() => {
    vi.clearAllMocks();
    api.createClient.mockReturnValue({ auth: { signInWithPassword: api.signIn, signOut: api.signOut } });
    api.signIn.mockResolvedValue({ error: null });
    api.signOut.mockResolvedValue({ error: null });
    api.checkPassword.mockResolvedValue(0);
    api.updateUser.mockResolvedValue({ error: null });
  });

  it('recusa senha fora da política sem chamar o Supabase', async () => {
    await preencher('curta1A');
    expect(await screen.findByRole('alert')).toHaveTextContent('no mínimo 12 caracteres');
    expect(api.signIn).not.toHaveBeenCalled();
    expect(api.updateUser).not.toHaveBeenCalled();
  });

  it('recusa quando a confirmação não coincide', async () => {
    await preencher('SenhaValida123', 'SenhaValida124');
    expect(await screen.findByRole('alert')).toHaveTextContent('não coincidem');
    expect(api.updateUser).not.toHaveBeenCalled();
  });

  it('confere a senha atual sem persistir sessão e troca a senha', async () => {
    await preencher('SenhaValida123');
    await waitFor(() => expect(api.updateUser).toHaveBeenCalledWith({ password: 'SenhaValida123' }));
    expect(api.signIn).toHaveBeenCalledWith({ email: 'teste@singu.app', password: 'SenhaAntiga123' });
    expect(api.createClient.mock.calls[0][2].auth).toMatchObject({ persistSession: false, autoRefreshToken: false });
    expect(api.signOut).toHaveBeenCalledWith({ scope: 'local' });
    expect(toast.success).toHaveBeenCalledWith('Senha alterada. Use a nova senha no próximo acesso.');
  });

  it('não troca a senha quando a atual está errada', async () => {
    api.signIn.mockResolvedValue({ error: { code: 'invalid_credentials', message: 'Invalid login credentials' } });
    await preencher('SenhaValida123');
    expect(await screen.findByRole('alert')).toHaveTextContent('Senha atual incorreta');
    expect(api.updateUser).not.toHaveBeenCalled();
  });

  it('não troca a senha quando a conferência falha por outro motivo', async () => {
    api.signIn.mockResolvedValue({ error: { code: 'over_request_rate_limit', message: 'Request rate limit reached' } });
    await preencher('SenhaValida123');
    expect(await screen.findByRole('alert')).toHaveTextContent('Não foi possível conferir a senha atual');
    expect(api.updateUser).not.toHaveBeenCalled();
  });

  it('recusa senha nova que já vazou', async () => {
    api.checkPassword.mockResolvedValue(42);
    await preencher('SenhaValida123');
    expect(await screen.findByRole('alert')).toHaveTextContent('vazamentos públicos');
    expect(api.updateUser).not.toHaveBeenCalled();
  });

  it('com a consulta de vazamento fora do ar, troca e avisa que não verificou', async () => {
    api.checkPassword.mockResolvedValue(null);
    await preencher('SenhaValida123');
    await waitFor(() => expect(toast.success).toHaveBeenCalledWith(expect.stringContaining('Não foi possível verificar')));
    expect(api.updateUser).toHaveBeenCalledWith({ password: 'SenhaValida123' });
  });
});

describe('Configurações › Segurança: pedido de exclusão de conta', () => {
  beforeEach(() => {
    vi.clearAllMocks();
    api.rpc.mockResolvedValue({ error: null });
  });

  it('mantém o botão travado até a confirmação ser digitada', async () => {
    render(<DeleteAccountDialog />);
    fireEvent.click(screen.getByRole('button', { name: 'Solicitar exclusão' }));
    const registrar = await screen.findByRole('button', { name: 'Registrar pedido' });
    expect(registrar).toBeDisabled();
    fireEvent.change(screen.getByLabelText('Digite EXCLUIR para confirmar'), { target: { value: 'excluir' } });
    expect(registrar).toBeDisabled();
    fireEvent.change(screen.getByLabelText('Digite EXCLUIR para confirmar'), { target: { value: 'EXCLUIR' } });
    expect(registrar).toBeEnabled();
  });

  it('registra o pedido no audit_log pela RPC log_audit', async () => {
    render(<DeleteAccountDialog />);
    fireEvent.click(screen.getByRole('button', { name: 'Solicitar exclusão' }));
    fireEvent.change(await screen.findByLabelText('Motivo (opcional)'), { target: { value: 'saída da empresa' } });
    fireEvent.change(screen.getByLabelText('Digite EXCLUIR para confirmar'), { target: { value: 'EXCLUIR' } });
    fireEvent.click(screen.getByRole('button', { name: 'Registrar pedido' }));
    await waitFor(() => expect(api.rpc).toHaveBeenCalledTimes(1));
    const [nome, args] = api.rpc.mock.calls[0];
    expect(nome).toBe('log_audit');
    expect(args).toMatchObject({
      p_action: 'account_deletion_requested',
      p_table_name: 'auth.users',
      p_record_id: 'user-1',
      p_user_id: 'user-1',
    });
    expect(args.p_new_data).toMatchObject({ email: 'teste@singu.app', motivo: 'saída da empresa' });
  });
});
