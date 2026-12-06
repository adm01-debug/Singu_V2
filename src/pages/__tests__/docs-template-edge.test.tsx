import { describe, expect, it } from 'vitest';
import { readFileSync } from 'node:fs';
import { resolve } from 'node:path';

const fonte = readFileSync(resolve(__dirname, '../DocsPage.tsx'), 'utf8');

describe('template de edge function na documentacao', () => {
  it('nao ensina import por esm.sh (bloqueado por check-edge-imports)', () => {
    expect(fonte).not.toMatch(/https:\/\/esm\.sh/);
  });

  it('nao ensina CORS com wildcard (bloqueado por check-edge-cors)', () => {
    expect(fonte).not.toMatch(/"Access-Control-Allow-Origin":\s*"\*"/);
  });

  it('usa npm: para dependencia e scopedCorsHeaders para CORS', () => {
    expect(fonte).toContain('npm:@supabase/supabase-js@2');
    expect(fonte).toContain('scopedCorsHeaders');
  });
});
