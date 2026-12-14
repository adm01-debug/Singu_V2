import React from 'react';
import { fireEvent, render, screen } from '@testing-library/react';
import { describe, expect, it, vi } from 'vitest';
import { useFocusTrap } from '../useFocusTrap';

function Overlay({ active, onEscape }: { active: boolean; onEscape?: () => void }) {
  const ref = useFocusTrap<HTMLDivElement>({ active, onEscape });
  return (
    <div ref={ref} tabIndex={-1} data-testid="overlay">
      <button>primeiro</button>
      <button>ultimo</button>
    </div>
  );
}

describe('useFocusTrap', () => {
  it('prende o Tab no ultimo elemento e volta ao primeiro', async () => {
    render(<Overlay active />);
    await vi.waitFor(() => expect(document.activeElement).toBe(screen.getByText('primeiro')));
    screen.getByText('ultimo').focus();
    fireEvent.keyDown(document, { key: 'Tab' });
    expect(document.activeElement).toBe(screen.getByText('primeiro'));
  });

  it('Shift+Tab no primeiro volta ao ultimo', async () => {
    render(<Overlay active />);
    await vi.waitFor(() => expect(document.activeElement).toBe(screen.getByText('primeiro')));
    fireEvent.keyDown(document, { key: 'Tab', shiftKey: true });
    expect(document.activeElement).toBe(screen.getByText('ultimo'));
  });

  it('Escape chama onEscape', () => {
    const onEscape = vi.fn();
    render(<Overlay active onEscape={onEscape} />);
    fireEvent.keyDown(document, { key: 'Escape' });
    expect(onEscape).toHaveBeenCalledTimes(1);
  });

  it('devolve o foco ao elemento anterior quando desativa', async () => {
    const outside = document.createElement('button');
    document.body.appendChild(outside);
    outside.focus();
    const { rerender } = render(<Overlay active />);
    await vi.waitFor(() => expect(document.activeElement).toBe(screen.getByText('primeiro')));
    rerender(<Overlay active={false} />);
    expect(document.activeElement).toBe(outside);
    outside.remove();
  });
});
