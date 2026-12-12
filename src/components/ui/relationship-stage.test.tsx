import { describe, it, expect, vi } from 'vitest';
import { render, screen } from '@testing-library/react';
import userEvent from '@testing-library/user-event';
import { RelationshipFunnel } from './relationship-stage';

describe('RelationshipFunnel', () => {
  it('expõe cada etapa como botão e dispara onStageChange pelo teclado', async () => {
    const onStageChange = vi.fn();
    render(<RelationshipFunnel currentStage="negotiation" isEditable onStageChange={onStageChange} />);

    const etapa = screen.getAllByRole('button', { name: /^Mudar etapa para / }).at(-1)!;
    etapa.focus();
    await userEvent.keyboard('{Enter}');

    expect(onStageChange).toHaveBeenCalledTimes(1);
    expect(onStageChange).toHaveBeenCalledWith('lost');
  });

  it('sem edição as etapas ficam desabilitadas e não chamam onStageChange', async () => {
    const onStageChange = vi.fn();
    render(<RelationshipFunnel currentStage="prospect" onStageChange={onStageChange} />);

    const etapa = screen.getAllByRole('button', { name: /^Mudar etapa para / })[0];
    expect(etapa).toBeDisabled();
    await userEvent.click(etapa);
    expect(onStageChange).not.toHaveBeenCalled();
  });
});
