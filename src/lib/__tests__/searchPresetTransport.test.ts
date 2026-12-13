import { describe, expect, it, vi, afterEach } from 'vitest';
import {
  PRESET_KIND,
  PRESET_VERSION,
  base64UrlToBundle,
  buildBundle,
  bundleToBase64Url,
  dedupeNameAgainst,
  downloadBundleAsFile,
  findSimilarPresetName,
  normalizePresetName,
  parseBundle,
  type ExportablePreset,
} from '@/lib/searchPresetTransport';

const preset = (extra: Partial<ExportablePreset> = {}): ExportablePreset => ({
  name: 'Clientes quentes',
  filters: { etapa: ['negociacao'], canal: ['email', 'whatsapp'] },
  sortBy: 'score',
  sortOrder: 'desc',
  ...extra,
});

afterEach(() => {
  vi.restoreAllMocks();
});

describe('buildBundle', () => {
  it('carimba versão, tipo e data de exportação', () => {
    const bundle = buildBundle([preset()]);
    expect(bundle.v).toBe(PRESET_VERSION);
    expect(bundle.kind).toBe(PRESET_KIND);
    expect(new Date(bundle.exportedAt).getTime()).not.toBeNaN();
    expect(bundle.presets).toHaveLength(1);
  });
});

describe('parseBundle', () => {
  it('recusa JSON malformado', () => {
    expect(parseBundle('{nao é json')).toEqual({ ok: false, reason: 'JSON inválido' });
  });

  it('recusa valor que não é objeto', () => {
    expect(parseBundle('null')).toEqual({ ok: false, reason: 'Formato inválido' });
    expect(parseBundle('"texto"')).toEqual({ ok: false, reason: 'Formato inválido' });
  });

  it('recusa versão não suportada', () => {
    expect(parseBundle(JSON.stringify({ v: 99, kind: PRESET_KIND, presets: [preset()] })))
      .toEqual({ ok: false, reason: `Versão não suportada (esperado ${PRESET_VERSION})` });
  });

  it('recusa tipo de bundle inesperado', () => {
    expect(parseBundle(JSON.stringify({ v: PRESET_VERSION, kind: 'outro', presets: [preset()] })))
      .toEqual({ ok: false, reason: 'Tipo de bundle inesperado' });
  });

  it('recusa presets que não são array', () => {
    expect(parseBundle(JSON.stringify({ v: PRESET_VERSION, kind: PRESET_KIND, presets: {} })))
      .toEqual({ ok: false, reason: 'Campo "presets" deve ser um array' });
  });

  it('limpa presets inválidos e normaliza os válidos', () => {
    const resultado = parseBundle(JSON.stringify({
      v: PRESET_VERSION, kind: PRESET_KIND, exportedAt: '2026-12-01T00:00:00.000Z',
      presets: [
        { name: '  Com espaços  ', filters: { etapa: ['x'] }, sortBy: 'nome', sortOrder: 'asc', isFavorite: true },
        { name: '', filters: {}, sortBy: 'x', sortOrder: 'desc' },
        { name: 'Filtro ruim', filters: { etapa: 'nao-array' } },
        { name: 'Sem filtros', filters: [] },
        { name: 'A'.repeat(120), filters: {}, sortOrder: 'invalido' },
        null,
        42,
      ],
    }));
    expect(resultado.ok).toBe(true);
    if (!resultado.ok) return;
    expect(resultado.bundle.exportedAt).toBe('2026-12-01T00:00:00.000Z');
    expect(resultado.bundle.presets).toHaveLength(2);
    expect(resultado.bundle.presets[0]).toEqual({
      name: 'Com espaços', filters: { etapa: ['x'] }, sortBy: 'nome', sortOrder: 'asc', isFavorite: true,
    });
    expect(resultado.bundle.presets[1].name).toHaveLength(80);
    expect(resultado.bundle.presets[1].sortBy).toBe('');
    expect(resultado.bundle.presets[1].sortOrder).toBe('desc');
    expect(resultado.bundle.presets[1].isFavorite).toBeUndefined();
  });

  it('recusa bundle sem nenhum preset válido', () => {
    expect(parseBundle(JSON.stringify({ v: PRESET_VERSION, kind: PRESET_KIND, presets: [{ name: '' }] })))
      .toEqual({ ok: false, reason: 'Nenhum preset válido encontrado' });
  });

  it('gera data de exportação quando ausente', () => {
    const resultado = parseBundle(JSON.stringify({ v: PRESET_VERSION, kind: PRESET_KIND, presets: [preset()] }));
    expect(resultado.ok).toBe(true);
    if (resultado.ok) expect(new Date(resultado.bundle.exportedAt).getTime()).not.toBeNaN();
  });
});

describe('base64url', () => {
  it('faz ida e volta preservando acentos', () => {
    const bundle = buildBundle([preset({ name: 'Objeção · preço' })]);
    const codificado = bundleToBase64Url(bundle);
    expect(codificado).not.toMatch(/[+/=]/);
    expect(base64UrlToBundle(codificado)).toEqual(bundle);
  });

  it('devolve nulo para conteúdo inválido', () => {
    expect(base64UrlToBundle('@@@nao-base64@@@')).toBeNull();
    expect(base64UrlToBundle(btoa('{"v":2}'))).toBeNull();
  });
});

describe('slugify via download', () => {
  it('nomeia arquivo único pelo preset', () => {
    const cliques = vi.spyOn(HTMLAnchorElement.prototype, 'click').mockImplementation(() => {});
    const objetoUrl = vi.spyOn(URL, 'createObjectURL').mockReturnValue('blob:x');
    vi.spyOn(URL, 'revokeObjectURL').mockImplementation(() => {});
    downloadBundleAsFile(buildBundle([preset({ name: 'Objeção de Preço!' })]));
    const ancora = cliques.mock.instances[0] as unknown as HTMLAnchorElement;
    expect(ancora.download).toBe('busca-objecao-de-preco.json');
    expect(objetoUrl).toHaveBeenCalled();
  });

  it('usa contagem quando há vários presets e respeita nome informado', () => {
    const cliques = vi.spyOn(HTMLAnchorElement.prototype, 'click').mockImplementation(() => {});
    vi.spyOn(URL, 'createObjectURL').mockReturnValue('blob:x');
    vi.spyOn(URL, 'revokeObjectURL').mockImplementation(() => {});
    downloadBundleAsFile(buildBundle([preset(), preset({ name: 'Outro' })]));
    expect((cliques.mock.instances[0] as unknown as HTMLAnchorElement).download).toBe('buscas-2.json');

    downloadBundleAsFile(buildBundle([preset()]), 'meu-arquivo');
    expect((cliques.mock.instances[1] as unknown as HTMLAnchorElement).download).toBe('meu-arquivo.json');
  });

  it('cai para "busca" quando o nome não gera slug', () => {
    const cliques = vi.spyOn(HTMLAnchorElement.prototype, 'click').mockImplementation(() => {});
    vi.spyOn(URL, 'createObjectURL').mockReturnValue('blob:x');
    vi.spyOn(URL, 'revokeObjectURL').mockImplementation(() => {});
    downloadBundleAsFile(buildBundle([preset({ name: '!!!' })]));
    expect((cliques.mock.instances[0] as unknown as HTMLAnchorElement).download).toBe('busca-busca.json');
  });
});

describe('normalizePresetName', () => {
  it('remove acento, pontuação e espaços extras', () => {
    expect(normalizePresetName('  Objeção · Preço / 2026  ')).toBe('objecao preco 2026');
    expect(normalizePresetName('A—B|C:D')).toBe('a b c d');
  });
});

describe('dedupeNameAgainst', () => {
  it('mantém o nome quando não há colisão', () => {
    expect(dedupeNameAgainst(['Outro'], 'Novo')).toBe('Novo');
  });

  it('devolve vazio quando a proposta é vazia', () => {
    expect(dedupeNameAgainst(['Outro'], '   ')).toBe('');
  });

  it('sufixa numericamente até ficar único', () => {
    expect(dedupeNameAgainst(['Objecao Preco', 'Objeção Preço (2)'], 'Objeção Preço')).toBe('Objeção Preço (3)');
  });
});

describe('findSimilarPresetName', () => {
  it('detecta colisão aproximada', () => {
    expect(findSimilarPresetName(['Objeção · preço'], 'objecao preco')).toEqual({ conflict: true, matched: 'Objeção · preço' });
  });

  it('ignora proposta vazia', () => {
    expect(findSimilarPresetName(['Algo'], '  ')).toEqual({ conflict: false, matched: null });
  });

  it('informa ausência de colisão', () => {
    expect(findSimilarPresetName(['Algo'], 'Outro nome')).toEqual({ conflict: false, matched: null });
  });
});
