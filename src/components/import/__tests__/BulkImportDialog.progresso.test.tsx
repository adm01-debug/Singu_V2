import { cleanup, render, screen } from '@testing-library/react';
import userEvent from '@testing-library/user-event';
import { afterEach, describe, expect, it, vi } from 'vitest';
import { BulkImportDialog } from '../BulkImportDialog';

const mocks = vi.hoisted(() => ({ hook: vi.fn(), cancelar: vi.fn() }));
vi.mock('@/hooks/useBulkImport', () => ({ useBulkImport: mocks.hook }));

type Estado = Partial<ReturnType<typeof base>>;
const base = () => ({
  parseFile: vi.fn(),
  preview: [] as Record<string, string>[],
  headers: ['first_name'],
  file: new File(['x'], 'contatos.csv'),
  validFields: ['first_name'],
  importMutation: { mutateAsync: vi.fn(), isSuccess: false, isPending: false, data: undefined as unknown },
  reset: vi.fn(),
  progresso: null as { processados: number; total: number } | null,
  cancelarImportacao: mocks.cancelar,
  isImporting: false,
});

function renderDialog(estado: Estado = {}) {
  mocks.hook.mockReturnValue({ ...base(), ...estado });
  return render(<BulkImportDialog entityType="contacts" open onOpenChange={vi.fn()} />);
}

afterEach(cleanup);

describe('Progresso e cancelamento no diálogo de importação', () => {
  it('mostra quantos registros já entraram e oferece parar', async () => {
    renderDialog({ isImporting: true, progresso: { processados: 50, total: 120 } });

    expect(screen.getByText('50 de 120')).toBeInTheDocument();
    expect(screen.getByRole('progressbar')).toBeInTheDocument();

    await userEvent.click(screen.getByRole('button', { name: 'Cancelar importação' }));
    expect(mocks.cancelar).toHaveBeenCalledTimes(1);
  });

  it('não oferece importar de novo nem remover o arquivo durante a gravação', () => {
    renderDialog({ isImporting: true, progresso: { processados: 50, total: 120 } });

    expect(screen.queryByRole('button', { name: /^Importar/ })).toBeNull();
    expect(screen.getByRole('button', { name: 'Fechar' })).toBeDisabled();
  });

  it('o resultado diz que foi interrompido em vez de posar de concluído', () => {
    renderDialog({
      importMutation: { mutateAsync: vi.fn(), isSuccess: true, isPending: false, data: { total: 120, success: 50, errors: [], cancelado: true } },
    });

    expect(screen.getByText('Interrompido: 50 de 120 gravados')).toBeInTheDocument();
  });

  it('fora da gravação os botões normais voltam', () => {
    renderDialog();
    expect(screen.getByRole('button', { name: 'Importar Contatos' })).toBeEnabled();
    expect(screen.queryByRole('button', { name: 'Cancelar importação' })).toBeNull();
    expect(screen.getByRole('button', { name: 'Fechar' })).toBeEnabled();
  });
});

describe('Acesso por teclado ao seletor de arquivo', () => {
  it('Enter no quadro de upload abre o seletor de arquivo', async () => {
    renderDialog({ file: undefined, headers: [], preview: [] });
    const input = screen.getByTestId('bulk-import-file') as HTMLInputElement;
    const clique = vi.spyOn(input, 'click').mockImplementation(() => {});
    const quadro = screen.getByRole('button', { name: /Selecionar arquivo CSV/i });
    quadro.focus();
    await userEvent.keyboard('{Enter}');
    expect(clique).toHaveBeenCalledTimes(1);
    clique.mockRestore();
    expect(input).toHaveAttribute('tabindex', '-1');
  });
  it('Espaço no quadro também abre o seletor', async () => {
    renderDialog({ file: undefined, headers: [], preview: [] });
    const input = screen.getByTestId('bulk-import-file') as HTMLInputElement;
    const clique = vi.spyOn(input, 'click').mockImplementation(() => {});
    await userEvent.type(screen.getByRole('button', { name: /Selecionar arquivo CSV/i }), ' ');
    expect(clique).toHaveBeenCalled();
    clique.mockRestore();
  });
});
