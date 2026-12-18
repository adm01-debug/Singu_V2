import { describe, expect, it } from 'vitest';
import { buildZappConversaUrl, normalizarTelefoneZapp, zappBaseUrl } from '@/lib/zappWeb';

describe('normalizarTelefoneZapp', () => {
  it('aceita celular com 11 digitos e devolve com o 55 na frente', () => {
    expect(normalizarTelefoneZapp('(11) 98888-7777')).toBe('5511988887777');
  });

  it('nao duplica o 55 de quem ja veio em E.164', () => {
    expect(normalizarTelefoneZapp('+55 11 98888-7777')).toBe('5511988887777');
  });

  it('aceita fixo com 10 digitos', () => {
    expect(normalizarTelefoneZapp('1133334444')).toBe('551133334444');
  });

  it('recusa numero incompleto, vazio ou ausente', () => {
    expect(normalizarTelefoneZapp('1234')).toBeNull();
    expect(normalizarTelefoneZapp('')).toBeNull();
    expect(normalizarTelefoneZapp(null)).toBeNull();
    expect(normalizarTelefoneZapp(undefined)).toBeNull();
  });

  it('recusa numero com digitos demais', () => {
    expect(normalizarTelefoneZapp('5511988887777123')).toBeNull();
  });
});

describe('zappBaseUrl', () => {
  it('aponta para o endereco vivo do Zapp, sem barra no fim', () => {
    expect(zappBaseUrl()).toBe('https://app.zappweb.app.br');
  });
});

describe('buildZappConversaUrl', () => {
  it('abre a caixa de entrada do Zapp com telefone e origem singu', () => {
    expect(buildZappConversaUrl('11988887777')).toBe(
      'https://app.zappweb.app.br/?view=inbox&telefone=5511988887777&origem=singu',
    );
  });

  it('carrega a referencia do registro de origem', () => {
    expect(buildZappConversaUrl('11988887777', { ref: 'contato-1' })).toBe(
      'https://app.zappweb.app.br/?view=inbox&telefone=5511988887777&origem=singu&ref=contato-1',
    );
  });

  it('deixa a mensagem no input quando recebe texto', () => {
    expect(buildZappConversaUrl('11988887777', { texto: 'Ola, Ana' })).toBe(
      'https://app.zappweb.app.br/?view=inbox&telefone=5511988887777&origem=singu&texto=Ola%2C+Ana',
    );
  });

  it('corta o texto em 2000 caracteres, o teto do Zapp', () => {
    const url = buildZappConversaUrl('11988887777', { texto: 'a'.repeat(2500) });
    expect(new URL(url!).searchParams.get('texto')).toHaveLength(2000);
  });

  it('ignora texto que e so espaco', () => {
    expect(buildZappConversaUrl('11988887777', { texto: '   ' })).toBe(
      'https://app.zappweb.app.br/?view=inbox&telefone=5511988887777&origem=singu',
    );
  });

  it('devolve null quando o telefone nao serve', () => {
    expect(buildZappConversaUrl('1234')).toBeNull();
    expect(buildZappConversaUrl(null)).toBeNull();
  });
});
