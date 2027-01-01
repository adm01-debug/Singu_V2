import { readFileSync } from 'node:fs';
import { resolve } from 'node:path';
import { describe, expect, it } from 'vitest';

// O Ctrl+S do AppLayout só salva formulários marcados com data-shortcut-save.
describe('Ctrl+S salva os cadastros principais', () => {
  it.each(['CompanyForm', 'ContactForm', 'InteractionForm'])('%s está marcado', (nome) => {
    const fonte = readFileSync(resolve(process.cwd(), `src/components/forms/${nome}.tsx`), 'utf8');
    expect(fonte).toMatch(/<form\s+data-shortcut-save/);
  });
});
