import { beforeEach, describe, expect, it, vi } from 'vitest';
import { fireEvent, render, screen, waitFor } from '@testing-library/react';
import { ChangePasswordDialog } from './ChangePasswordDialog';
import { DeleteAccountDialog } from './DeleteAccountDialog';

const api = vi.hoisted(() => ({ updateUser: vi.fn(), rpc: vi.fn() }));
vi.mock('@/integrations/supabase/client', () => ({
  supabase: { auth: { updateUser: api.updateUser }, rpc: api.rpc },
}));
vi.mock('@/hooks/useAuth', () => ({
  useAuth: () => ({ user: { id: 'user-1', email: 'teste@singu.app' } }),
}));
vi.mock('sonner', () => ({ toast: { success: vi.fn(), error: vi.fn() } }));
vi.mock('@/lib/logger', () => ({ logger: { error: vi.fn(), warn: vi.fn(), info: vi.fn() } }));

describe('Configurações › Segurança: alterar senha', () => {
  beforeEach(() => {
    vi.clearAllMocks();
    api.updateUser.mockResolvedValue({ error: null });
  });

  it('recusa senha fora da política sem chamar o Supabase', async () => {
    render(<ChangePasswordDialog />);
    fireEvent.click(screen.getByRole('button', { name: 'Alterar' }));
    fireEvent.change(await screen.findByLabelText('Nova senha'), { target: { value: 'curta1A' } });
    fireEvent.change(screen.getByLabelText('Confirmar nova senha'), { target: { value: 'curta1A' } });
    fireEvent.click(screen.getByRole('button', { name: 'Salvar nova senha' }));
    expect(await screen.findByRole('alert')).toHaveTextContent('no mínimo 12 caracteres');
    expect(api.updateUser).not.toHaveBeenCalled();
  });

  it('recusa quando a confirmação não coincide', async () => {
    render(<ChangePasswordDialog />);
    fireEvent.click(screen.getByRole('button', { name: 'Alterar' }));
    fireEvent.change(await screen.findByLabelText('Nova senha'), { target: { value: 'SenhaValida123' } });
    fireEvent.change(screen.getByLabelText('Confirmar nova senha'), { target: { value: 'SenhaValida124' } });
    fireEvent.click(screen.getByRole('button', { name: 'Salvar nova senha' }));
    expect(await screen.findByRole('alert')).toHaveTextContent('não coincidem');
    expect(api.updateUser).not.toHaveBeenCalled();
  });

  it('troca a senha no Supabase quando a política é atendida', async () => {
    render(<ChangePasswordDialog />);
    fireEvent.click(screen.getByRole('button', { name: 'Alterar' }));
    fireEvent.change(await screen.findByLabelText('Nova senha'), { target: { value: 'SenhaValida123' } });
    fireEvent.change(screen.getByLabelText('Confirmar nova senha'), { target: { value: 'SenhaValida123' } });
    fireEvent.click(screen.getByRole('button', { name: 'Salvar nova senha' }));
    await waitFor(() => expect(api.updateUser).toHaveBeenCalledWith({ password: 'SenhaValida123' }));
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
