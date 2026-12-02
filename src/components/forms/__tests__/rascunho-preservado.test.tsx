import { describe, it, expect, vi, beforeEach } from 'vitest';
import { render, screen, fireEvent, waitFor } from '@testing-library/react';
import { ContactForm } from '@/components/forms/ContactForm';

/**
 * UX-033: o formulário chamava `clearDraft()` logo depois de `await onSubmit(...)`,
 * sem olhar o resultado. Como `createContact` devolve `null` no erro (e só mostra
 * um toast), o rascunho do usuário era apagado mesmo quando a gravação falhava —
 * perda de trabalho digitado.
 *
 * O contrato agora é explícito: `onSubmit` devolve `true` só quando gravou, e é
 * isso que autoriza apagar o rascunho.
 */
const clearDraft = vi.hoisted(() => vi.fn());

vi.mock('@/hooks/useFormDraft', () => ({
  useFormDraft: () => ({ clearDraft, hasDraft: false, restoreDraft: vi.fn() }),
}));

vi.mock('@/hooks/useAuth', () => ({
  useAuth: () => ({ user: { id: 'u-1' } }),
}));

const preencherEEnviar = async (container: HTMLElement) => {
  // O formulário tem vários campos cujo rótulo casa /Nome/; aqui o que importa
  // é só satisfazer a validação para o submit chegar ao onSubmit.
  for (const [campo, valor] of [['first_name', 'Ana'], ['last_name', 'Souza']]) {
    const input = container.querySelector(`input[name="${campo}"]`);
    if (!input) throw new Error(`campo ${campo} não encontrado`);
    fireEvent.change(input, { target: { value: valor } });
  }
  fireEvent.click(screen.getByRole('button', { name: /Criar Contato/i }));
};

describe('ContactForm — rascunho', () => {
  beforeEach(() => {
    clearDraft.mockClear();
  });

  it('não apaga o rascunho quando a gravação falha', async () => {
    const onSubmit = vi.fn().mockResolvedValue(false);
    const { container } = render(<ContactForm companies={[]} onSubmit={onSubmit} onCancel={vi.fn()} />);

    await preencherEEnviar(container);

    await waitFor(() => expect(onSubmit).toHaveBeenCalled());
    expect(clearDraft).not.toHaveBeenCalled();
  });

  it('apaga o rascunho quando a gravação dá certo', async () => {
    const onSubmit = vi.fn().mockResolvedValue(true);
    const { container } = render(<ContactForm companies={[]} onSubmit={onSubmit} onCancel={vi.fn()} />);

    await preencherEEnviar(container);

    await waitFor(() => expect(clearDraft).toHaveBeenCalledTimes(1));
  });
});
