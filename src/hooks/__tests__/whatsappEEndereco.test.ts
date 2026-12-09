import { describe, expect, it } from 'vitest';
import { validarMensagemWhatsapp, type MensagemWhatsappEntrada } from '@/hooks/whatsappMensagem.regras';
import { montarArgsEnderecoPrincipal, podeTornarPrincipal } from '@/hooks/enderecoPrincipal.regras';
import { ErroDeRegra } from '@/hooks/notificacoesEventosRegras';

const UUID = '3f2b8c1e-9a4d-4e6f-8b7a-1c2d3e4f5a6b';
const base: MensagemWhatsappEntrada = { empresaId: UUID, contatoId: null, direcao: 'inbound', tipo: 'text', conteudo: ' Oi ', idWhatsapp: '', urlMidia: '' };

describe('validarMensagemWhatsapp', () => {
  it('normaliza campos vazios para null e apara o texto', () => {
    expect(validarMensagemWhatsapp(base)).toEqual({ empresaId: UUID, contatoId: null, direcao: 'inbound', tipo: 'text', conteudo: 'Oi', idWhatsapp: null, urlMidia: null });
  });
  it.each([
    [{ empresaId: null }, 'empresa'],
    [{ contatoId: 'x' }, 'Contato'],
    [{ direcao: 'both' }, 'recebida ou enviada'],
    [{ direcao: '__proto__' }, 'recebida ou enviada'],
    [{ tipo: 'gif' }, 'Tipo'],
    [{ conteudo: '   ' }, 'texto'],
    [{ conteudo: 'a'.repeat(4001) }, 'no máximo'],
    [{ idWhatsapp: 'x'.repeat(121) }, 'identificador'],
    [{ urlMidia: `${'http'}://x.com/a.jpg` }, 'https'],
    [{ urlMidia: 'javascript:alert(1)' }, 'https'],
    [{ urlMidia: 'nao-e-url' }, 'https'],
    [{ urlMidia: `https://x.com/${'a'.repeat(500)}` }, 'longo'],
  ])('recusa %j', (parcial, trecho) => {
    expect(() => validarMensagemWhatsapp({ ...base, ...parcial })).toThrow(ErroDeRegra);
    expect(() => validarMensagemWhatsapp({ ...base, ...parcial })).toThrow(new RegExp(trecho, 'i'));
  });
  it('aceita mídia https, contato e id', () => {
    const v = validarMensagemWhatsapp({ ...base, direcao: 'outbound', tipo: 'image', contatoId: UUID, idWhatsapp: ' wamid.1 ', urlMidia: 'https://x.com/a.jpg' });
    expect(v).toMatchObject({ direcao: 'outbound', tipo: 'image', contatoId: UUID, idWhatsapp: 'wamid.1', urlMidia: 'https://x.com/a.jpg' });
  });
});

describe('endereço principal', () => {
  it('só quem foi gravado e ainda não é principal pode virar principal', () => {
    expect(podeTornarPrincipal({ id: 'a', is_primary: false })).toBe(true);
    expect(podeTornarPrincipal({ id: 'a' })).toBe(true);
    expect(podeTornarPrincipal({ id: 'a', is_primary: true })).toBe(false);
    expect(podeTornarPrincipal({ is_primary: false })).toBe(false);
  });
  it('preserva os campos e troca vazios por indefinido', () => {
    const args = montarArgsEnderecoPrincipal('c1', { id: 'a1', company_id: 'c1', tipo: 'entrega', cep: '01001000', logradouro: 'Praça', numero: '', cidade: 'São Paulo', estado: 'SP', is_primary: false });
    expect(args).toMatchObject({ p_company_id: 'c1', p_address_id: 'a1', p_is_primary: true, p_tipo: 'entrega', p_cep: '01001000', p_cidade: 'São Paulo', p_estado: 'SP' });
    expect(args.p_numero).toBeUndefined();
  });
  it('recusa endereço sem id ou empresa vazia', () => {
    expect(() => montarArgsEnderecoPrincipal('c1', { company_id: 'c1' })).toThrow('Salve');
    expect(() => montarArgsEnderecoPrincipal('', { id: 'a', company_id: 'c1' })).toThrow('Empresa');
  });
});
