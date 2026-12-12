import { describe, it, expect, vi, beforeEach } from 'vitest';

const assinarLote = vi.fn();

vi.mock('@/integrations/supabase/client', () => ({
  supabase: { storage: { from: () => ({ createSignedUrls: assinarLote }) } },
}));

const { caminhoNoBucket, assinarUrls, urlCurta, TTL_URL_ASSINADA } = await import('@/lib/storageUrls');

const BASE = 'https://projeto.supabase.co/storage/v1/object';

describe('caminhoNoBucket', () => {
  it('extrai o caminho de uma URL assinada do bucket certo', () => {
    expect(caminhoNoBucket(`${BASE}/sign/documents/uid/company/123/arquivo.pdf?token=abc`, 'documents'))
      .toBe('uid/company/123/arquivo.pdf');
  });

  it('extrai o caminho de uma URL publica', () => {
    expect(caminhoNoBucket(`${BASE}/public/documents/a%20b/c.pdf`, 'documents')).toBe('a b/c.pdf');
  });

  it('recusa URL de outro bucket e link externo', () => {
    expect(caminhoNoBucket(`${BASE}/sign/documents/x/y.pdf?token=t`, 'whatsapp-audio')).toBeNull();
    expect(caminhoNoBucket('https://exemplo.invalid/audio.ogg', 'whatsapp-audio')).toBeNull();
  });

  it('aceita caminho puro e recusa vazio', () => {
    expect(caminhoNoBucket('/uid/audio.ogg', 'whatsapp-audio')).toBe('uid/audio.ogg');
    expect(caminhoNoBucket('   ', 'documents')).toBeNull();
    expect(caminhoNoBucket(null, 'documents')).toBeNull();
  });
});

describe('assinarUrls', () => {
  beforeEach(() => assinarLote.mockReset());

  it('assina em lote e devolve a URL curta por valor gravado', async () => {
    assinarLote.mockResolvedValue({
      data: [{ path: 'uid/a.pdf', signedUrl: `${BASE}/sign/documents/uid/a.pdf?token=novo`, error: null }],
      error: null,
    });
    const gravado = `${BASE}/sign/documents/uid/a.pdf?token=antigo`;
    const mapa = await assinarUrls('documents', [gravado, gravado, null]);
    expect(assinarLote).toHaveBeenCalledWith(['uid/a.pdf'], TTL_URL_ASSINADA);
    expect(mapa.get(gravado)).toContain('token=novo');
    expect(urlCurta(mapa, gravado)).toContain('token=novo');
  });

  it('nao chama o storage quando nada e do bucket', async () => {
    const mapa = await assinarUrls('documents', ['https://exemplo.invalid/x.pdf', null]);
    expect(assinarLote).not.toHaveBeenCalled();
    expect(mapa.size).toBe(0);
    expect(urlCurta(mapa, 'https://exemplo.invalid/x.pdf')).toBe('https://exemplo.invalid/x.pdf');
  });

  it('mantem o valor original quando a assinatura falha', async () => {
    assinarLote.mockResolvedValue({ data: null, error: new Error('sem rede') });
    const gravado = 'uid/b.pdf';
    const mapa = await assinarUrls('documents', [gravado]);
    expect(mapa.size).toBe(0);
    expect(urlCurta(mapa, gravado)).toBe(gravado);
    expect(urlCurta(mapa, null)).toBe('');
  });
});
