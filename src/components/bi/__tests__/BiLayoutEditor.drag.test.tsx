import { fireEvent, render, screen } from '@testing-library/react';
import { describe, expect, it, vi } from 'vitest';
import { BiLayoutEditor, type BitTabDefinition } from '../BiLayoutEditor';

const TABS: BitTabDefinition[] = [
  { value: 'cohort', label: 'Coorte' },
  { value: 'forecast', label: 'Previsao' },
  { value: 'geo', label: 'Mapa' },
];

function setup() {
  const onChange = vi.fn();
  render(
    <BiLayoutEditor
      tabs={TABS}
      order={TABS.map((t) => t.value)}
      hidden={[]}
      onChange={onChange}
      onSave={vi.fn()}
      isSaving={false}
    />,
  );
  return { onChange };
}

describe('BiLayoutEditor', () => {
  it('arrastar a primeira aba para a ultima posicao reordena a lista', () => {
    const { onChange } = setup();
    const first = screen.getByText('Coorte').closest('[draggable="true"]')!;
    const last = screen.getByText('Mapa').closest('[draggable="true"]')!;

    fireEvent.dragStart(first, { dataTransfer: { effectAllowed: '', setData: vi.fn() } });
    fireEvent.dragOver(last, { dataTransfer: { dropEffect: '' } });
    fireEvent.drop(last, { dataTransfer: {} });

    expect(onChange).toHaveBeenCalledWith({ order: ['forecast', 'geo', 'cohort'], hidden: [] });
  });

  it('setas continuam funcionando como alternativa ao arrastar', () => {
    const { onChange } = setup();
    fireEvent.click(screen.getByRole('button', { name: 'Mover Coorte para baixo' }));
    expect(onChange).toHaveBeenCalledWith({ order: ['forecast', 'cohort', 'geo'], hidden: [] });
  });
});
