import { describe, expect, it } from 'vitest';
import { NOTE_TYPES, sortNotes, validateNoteContent } from '../useContactNotes';
import type { ContactNote } from '../useContactNotes';

describe('notas do contato', () => {
  it('texto entre 2 e 5000 caracteres', () => {
    expect(validateNoteContent(' a ')).toMatch(/ao menos 2/);
    expect(validateNoteContent('x'.repeat(5001))).toMatch(/máximo 5000/);
    expect(validateNoteContent('Reunião produtiva')).toBeNull();
  });
  it('quatro tipos de nota', () => {
    expect(NOTE_TYPES.map((t) => t.value)).toEqual(['quick', 'meeting', 'call', 'insight']);
  });
  it('sortNotes: fixadas primeiro, depois as mais recentes, sem mutar', () => {
    const notas = [
      { id: 'a', is_pinned: false, created_at: '2026-12-09T10:00:00Z' },
      { id: 'b', is_pinned: true, created_at: '2026-12-01T10:00:00Z' },
      { id: 'c', is_pinned: false, created_at: '2026-12-10T10:00:00Z' },
      { id: 'd', is_pinned: true, created_at: '2026-12-05T10:00:00Z' },
    ] as unknown as ContactNote[];
    expect(sortNotes(notas).map((n) => n.id)).toEqual(['d', 'b', 'c', 'a']);
    expect(notas[0].id).toBe('a');
  });
});
