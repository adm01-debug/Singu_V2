import { cleanup, render, screen } from '@testing-library/react';
import userEvent from '@testing-library/user-event';
import { afterEach, describe, expect, it, vi } from 'vitest';
import { ImportPresetsDialog } from './ImportPresetsDialog';

vi.mock('@/hooks/useSearchPresets', () => ({
  useSearchPresets: () => ({ presets: [], importPresets: vi.fn(), isLoading: false }),
}));
vi.mock('sonner', () => ({ toast: { success: vi.fn(), error: vi.fn() } }));

afterEach(cleanup);

describe('ImportPresetsDialog — entrada de arquivo por teclado', () => {
  it('expõe a area de upload como botao e abre o seletor com Enter', async () => {
    const user = userEvent.setup();
    render(<ImportPresetsDialog open onOpenChange={() => {}} />);
    await user.click(screen.getByRole('tab', { name: /arquivo/i }));

    const dropzone = screen.getByRole('button', { name: 'Selecionar arquivo JSON para importar' });
    expect(dropzone).toHaveAttribute('tabindex', '0');

    const clickSpy = vi.spyOn(HTMLInputElement.prototype, 'click').mockImplementation(() => {});
    dropzone.focus();
    await user.keyboard('{Enter}');
    expect(clickSpy).toHaveBeenCalledOnce();
    clickSpy.mockRestore();
  });

  it('o input de arquivo continua acessivel pelo nome', async () => {
    const user = userEvent.setup();
    render(<ImportPresetsDialog open onOpenChange={() => {}} />);
    await user.click(screen.getByRole('tab', { name: /arquivo/i }));
    expect(screen.getByLabelText('Arquivo JSON de presets')).not.toHaveAttribute('class', expect.stringContaining('hidden'));
  });
});
