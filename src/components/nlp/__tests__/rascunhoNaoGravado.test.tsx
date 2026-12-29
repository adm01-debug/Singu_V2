import { describe, it, expect } from 'vitest';
import { render, screen, fireEvent } from '@testing-library/react';
import AnchorTrackingSystem from '../AnchorTrackingSystem';
import PerceptualPositions from '../PerceptualPositions';

describe('painéis de PNL sem gravação', () => {
  it('avisam que são rascunho e não prometem salvar', () => {
    render(<><AnchorTrackingSystem /><PerceptualPositions /></>);
    expect(screen.getAllByText(/não é gravado/)).toHaveLength(2);
    fireEvent.click(screen.getByRole('button', { name: 'Adicionar Âncora' }));
    expect(screen.getAllByRole('button', { name: 'Adicionar à sessão' })).toHaveLength(2);
    expect(document.body.textContent).not.toContain('Salvar');
  });
});
