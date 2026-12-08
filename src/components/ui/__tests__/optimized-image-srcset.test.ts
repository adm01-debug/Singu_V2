import { describe, expect, it } from 'vitest';
import { construirSrcSet, varianteResponsiva } from '../optimized-image';

const BASE = 'https://xyz.supabase.co';
const PUBLICO = `${BASE}/storage/v1/object/public/contact-avatars/logos/acme.png`;

describe('imagens responsivas', () => {
  it('monta variantes render/image para objetos publicos do Storage', () => {
    expect(varianteResponsiva(PUBLICO, 96)).toBe(
      `${BASE}/storage/v1/render/image/public/contact-avatars/logos/acme.png?width=96&quality=75&resize=contain`,
    );
  });

  it('preserva querystring original ao transformar', () => {
    expect(varianteResponsiva(`${PUBLICO}?v=3`, 48)).toContain('v=3');
    expect(varianteResponsiva(`${PUBLICO}?v=3`, 48)).toContain('width=48');
  });

  it('nao inventa variante para URL externa ou vazia', () => {
    expect(varianteResponsiva('https://cdn.exemplo.com/a.png', 96)).toBeNull();
    expect(varianteResponsiva(undefined, 96)).toBeNull();
    expect(construirSrcSet('https://cdn.exemplo.com/a.png')).toBeUndefined();
  });

  it('gera srcSet ordenado por largura', () => {
    const srcSet = construirSrcSet(PUBLICO, [48, 192]) ?? '';
    const larguras = srcSet.split(', ').map((item) => item.split(' ')[1]);
    expect(larguras).toEqual(['48w', '192w']);
  });
});
