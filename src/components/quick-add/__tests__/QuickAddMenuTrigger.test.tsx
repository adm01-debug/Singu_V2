import { cleanup, render, screen } from '@testing-library/react';
import userEvent from '@testing-library/user-event';
import { afterEach, describe, expect, it, vi } from 'vitest';
import { TooltipProvider } from '@/components/ui/tooltip';
import { QuickAddMenuTrigger } from '../QuickAddMenuTrigger';

afterEach(cleanup);

describe('Criação rápida no cabeçalho do menu lateral', () => {
  it.each([
    ['Novo contato', 'quick-add-contact'],
    ['Nova empresa', 'quick-add-company'],
    ['Nova interação', 'quick-add-interaction'],
  ])('%s despacha %s', async (rotulo, evento) => {
    const ouvinte = vi.fn();
    window.addEventListener(evento, ouvinte);
    render(<TooltipProvider><QuickAddMenuTrigger /></TooltipProvider>);

    await userEvent.click(screen.getByLabelText('Criação rápida'));
    await userEvent.click(await screen.findByText(rotulo));

    window.removeEventListener(evento, ouvinte);
    expect(ouvinte).toHaveBeenCalledTimes(1);
  });
});
