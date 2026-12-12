import { describe, expect, it } from 'vitest';
import { buildHelloChamadaUrl, helloBaseUrl, normalizarTelefoneHello } from '@/lib/helloWeb';

describe('normalizarTelefoneHello', () => {
  it('aceita celular com 11 digitos e devolve com o 55 na frente', () => {
    expect(normalizarTelefoneHello('(11) 98888-7777')).toBe('5511988887777');
  });

  it('nao duplica o 55 de quem ja veio em E.164', () => {
    expect(normalizarTelefoneHello('+55 11 98888-7777')).toBe('5511988887777');
  });

  it('aceita fixo com 10 digitos', () => {
    expect(normalizarTelefoneHello('1133334444')).toBe('551133334444');
  });

  it('recusa numero incompleto, vazio ou ausente', () => {
    expect(normalizarTelefoneHello('1234')).toBeNull();
    expect(normalizarTelefoneHello('')).toBeNull();
    expect(normalizarTelefoneHello(null)).toBeNull();
    expect(normalizarTelefoneHello(undefined)).toBeNull();
  });

  it('recusa numero com digitos demais', () => {
    expect(normalizarTelefoneHello('5511988887777999')).toBeNull();
  });
});

describe('buildHelloChamadaUrl', () => {
  it('monta a rota do softphone com origem singu', () => {
    expect(buildHelloChamadaUrl('(11) 98888-7777')).toBe(
      'https://hello-v3.vercel.app/calls?tel=5511988887777&origem=singu',
    );
  });

  it('leva o contato de origem em ref e o nome no rotulo', () => {
    const url = buildHelloChamadaUrl('11988887777', { ref: 'ct-1', nome: 'Ana & Cia' });
    expect(url).toBe(
      'https://hello-v3.vercel.app/calls?tel=5511988887777&origem=singu&ref=ct-1&nome=Ana+%26+Cia',
    );
  });

  it('omite ref e nome quando nao vieram', () => {
    const url = buildHelloChamadaUrl('11988887777', { ref: null, nome: undefined });
    expect(url).not.toContain('ref=');
    expect(url).not.toContain('nome=');
  });

  it('devolve null quando o telefone cadastrado esta incompleto', () => {
    expect(buildHelloChamadaUrl('1234')).toBeNull();
    expect(buildHelloChamadaUrl(null)).toBeNull();
  });
});

describe('helloBaseUrl', () => {
  it('usa o endereco de producao quando VITE_HELLO_URL nao esta definida', () => {
    expect(helloBaseUrl()).toBe('https://hello-v3.vercel.app');
  });
});
