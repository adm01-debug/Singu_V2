import { describe, expect, it } from 'vitest';
import { parseSocialProfileUrl } from '../socialPlatform';

describe('parseSocialProfileUrl', () => {
  it('deduz linkedin, twitter/x e instagram pelo domínio', () => {
    expect(parseSocialProfileUrl('https://www.linkedin.com/in/fulano')?.platform).toBe('linkedin');
    expect(parseSocialProfileUrl('https://br.linkedin.com/in/fulano')?.platform).toBe('linkedin');
    expect(parseSocialProfileUrl('https://x.com/fulano')?.platform).toBe('twitter');
    expect(parseSocialProfileUrl('https://mobile.twitter.com/fulano')?.platform).toBe('twitter');
    expect(parseSocialProfileUrl('https://www.instagram.com/fulano/')?.platform).toBe('instagram');
  });

  it('aceita URL sem protocolo e devolve profileUrl completa', () => {
    expect(parseSocialProfileUrl('  instagram.com/fulano ')).toEqual({
      platform: 'instagram',
      profileUrl: 'https://instagram.com/fulano',
    });
  });

  it('recusa domínio de outra rede, domínio parecido e texto que não é URL', () => {
    expect(parseSocialProfileUrl('https://facebook.com/fulano')).toBeNull();
    expect(parseSocialProfileUrl('https://notlinkedin.com/in/fulano')).toBeNull();
    expect(parseSocialProfileUrl('https://linkedin.com.golpe.io/in/x')).toBeNull();
    expect(parseSocialProfileUrl('fulano de tal')).toBeNull();
    expect(parseSocialProfileUrl('')).toBeNull();
  });
});
