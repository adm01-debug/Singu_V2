import { describe, expect, it } from 'vitest';
import { sanitizarUrl } from '@/lib/urlSegura';

const SITE = 'https://singu-v2.vercel.app';

describe('sanitizarUrl', () => {
  it('remove o fragmento do link de recuperação de senha', () => {
    expect(sanitizarUrl(`${SITE}/reset-password?forced=true#access_token=aaa&refresh_token=bbb&type=recovery`))
      .toBe(`${SITE}/reset-password?forced=true`);
  });

  it('remove os parâmetros de autenticação e preserva os demais', () => {
    expect(sanitizarUrl(`${SITE}/sso/callback?code=a&aba=2&Token=b&token_hash=c&apikey=d&access_token=e&refresh_token=f`))
      .toBe(`${SITE}/sso/callback?aba=2`);
  });

  it.each(['survey', 'dr', 'signature'])('tira o token do caminho público /%s', (rota) => {
    expect(sanitizarUrl(`${SITE}/${rota}/segredo123?x=1`)).toBe(`${SITE}/${rota}/removido?x=1`);
    expect(sanitizarUrl(`/${rota}/segredo123`)).toBe(`/${rota}/removido`);
  });

  it('não altera uma URL sem credencial', () => {
    expect(sanitizarUrl(`${SITE}/contatos/123/ficha-360?q=ana+maria&canais=email`))
      .toBe(`${SITE}/contatos/123/ficha-360?q=ana+maria&canais=email`);
  });
});
