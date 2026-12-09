import { describe, expect, it } from 'vitest';
import {
  ErroDeRegra,
  contarNaoLidas,
  ehStatusEvento,
  filtrarNotificacoes,
  lerResultadoFavorito,
  lerResultadoMarcarTodas,
  linkInternoSeguro,
  mensagemDeErro,
  somenteDigitos,
  telefoneBrValido,
  textoConversasAtualizadas,
  textoMarcadas,
  validarFavorito,
  validarMarcarNotificacao,
  validarMarcarTodas,
  validarMudancaStatusEvento,
  validarRegistroWhatsapp,
  validarSincronizacaoConversa,
} from '@/hooks/notificacoesEventosRegras';

const U = '11111111-1111-4111-8111-111111111111';
const E = '22222222-2222-4222-8222-222222222222';
const C = '33333333-3333-4333-8333-333333333333';
const PASSADO = '2026-01-01T10:00:00.000Z';
const AGORA = new Date('2026-06-01T12:00:00.000Z');

describe('notificações', () => {
  it('conta e filtra não lidas', () => {
    const lista = [{ is_read: false }, { is_read: true }, { is_read: null }];
    expect(contarNaoLidas(lista)).toBe(2);
    expect(filtrarNotificacoes(lista, 'nao_lidas')).toHaveLength(2);
    expect(filtrarNotificacoes(lista, 'todas')).toHaveLength(3);
    expect(contarNaoLidas([])).toBe(0);
  });

  it('valida ids ao marcar uma', () => {
    expect(validarMarcarNotificacao(U, E)).toEqual({ userId: U, notificacaoId: E });
    expect(() => validarMarcarNotificacao(null, E)).toThrow(ErroDeRegra);
    expect(() => validarMarcarNotificacao(U, 'abc')).toThrow('Notificação inválido');
  });

  it('só marca todas quando há não lidas', () => {
    expect(validarMarcarTodas(U, 3)).toBe(U);
    expect(() => validarMarcarTodas(U, 0)).toThrow('Não há notificações');
    expect(() => validarMarcarTodas(undefined, 3)).toThrow(ErroDeRegra);
  });

  it('lê o retorno de mark_all_notifications_read', () => {
    expect(lerResultadoMarcarTodas({ success: true, marked_count: 5 })).toBe(5);
    expect(lerResultadoMarcarTodas({ success: true })).toBe(0);
    expect(() => lerResultadoMarcarTodas({ success: false })).toThrow(ErroDeRegra);
    expect(() => lerResultadoMarcarTodas(null)).toThrow(ErroDeRegra);
    expect(() => lerResultadoMarcarTodas([1])).toThrow(ErroDeRegra);
  });

  it('textos de contagem', () => {
    expect(textoMarcadas(0)).toMatch(/Nenhuma/);
    expect(textoMarcadas(1)).toBe('1 notificação marcada como lida.');
    expect(textoMarcadas(4)).toBe('4 notificações marcadas como lidas.');
  });

  it('aceita só link interno', () => {
    expect(linkInternoSeguro('/contatos/1')).toBe('/contatos/1');
    expect(linkInternoSeguro('https://x.com')).toBeNull();
    expect(linkInternoSeguro('//x.com')).toBeNull();
    expect(linkInternoSeguro('/\\x.com')).toBeNull();
    expect(linkInternoSeguro(null)).toBeNull();
  });
});

describe('status de evento', () => {
  const base = { eventoId: E, inicio: PASSADO, agora: AGORA };

  it('aceita transições válidas', () => {
    expect(validarMudancaStatusEvento({ ...base, statusAtual: 'scheduled', novoStatus: 'confirmed' }))
      .toEqual({ eventoId: E, novoStatus: 'confirmed' });
    expect(validarMudancaStatusEvento({ ...base, statusAtual: 'confirmed', novoStatus: 'completed' }).novoStatus)
      .toBe('completed');
    expect(validarMudancaStatusEvento({ ...base, statusAtual: null, novoStatus: 'cancelled' }).novoStatus)
      .toBe('cancelled');
  });

  it('rejeita status fora do CHECK e id inválido', () => {
    expect(() => validarMudancaStatusEvento({ ...base, statusAtual: 'scheduled', novoStatus: 'done' }))
      .toThrow('Status de evento inválido');
    expect(() => validarMudancaStatusEvento({ ...base, eventoId: 'x', statusAtual: 'scheduled', novoStatus: 'confirmed' }))
      .toThrow('Evento inválido');
    expect(ehStatusEvento('tentative')).toBe(true);
    expect(ehStatusEvento('canceled')).toBe(false);
  });

  it('rejeita repetir o status (null conta como agendado)', () => {
    expect(() => validarMudancaStatusEvento({ ...base, statusAtual: 'confirmed', novoStatus: 'confirmed' }))
      .toThrow('já está');
    expect(() => validarMudancaStatusEvento({ ...base, statusAtual: null, novoStatus: 'scheduled' }))
      .toThrow('já está');
  });

  it('bloqueia cancelado->concluído e concluído->cancelado', () => {
    expect(() => validarMudancaStatusEvento({ ...base, statusAtual: 'cancelled', novoStatus: 'completed' }))
      .toThrow('reagendado');
    expect(() => validarMudancaStatusEvento({ ...base, statusAtual: 'completed', novoStatus: 'cancelled' }))
      .toThrow('não pode ser cancelado');
  });

  it('não conclui evento futuro; no limite exato conclui', () => {
    const futuro = '2026-06-02T12:00:00.000Z';
    expect(() => validarMudancaStatusEvento({ ...base, inicio: futuro, statusAtual: 'scheduled', novoStatus: 'completed' }))
      .toThrow('ainda não começou');
    expect(validarMudancaStatusEvento({ ...base, inicio: AGORA, statusAtual: 'scheduled', novoStatus: 'completed' }).novoStatus)
      .toBe('completed');
    expect(() => validarMudancaStatusEvento({ ...base, inicio: 'lixo', statusAtual: 'scheduled', novoStatus: 'completed' }))
      .toThrow('início do evento inválida');
  });
});

describe('sincronização de conversa', () => {
  it('aceita destinos e canais válidos', () => {
    expect(validarSincronizacaoConversa({ empresaId: C, novoStatus: 'concluido', canal: 'whatsapp' }))
      .toEqual({ empresaId: C, novoStatus: 'concluido', canal: 'whatsapp' });
    expect(validarSincronizacaoConversa({ empresaId: C, novoStatus: 'agendado', canal: 'email' }).canal).toBe('email');
  });

  it('rejeita pendente (sem efeito) e valores que quebram o CHECK', () => {
    for (const s of ['pendente', 'nao_lido', 'em_andamento', '']) {
      expect(() => validarSincronizacaoConversa({ empresaId: C, novoStatus: s, canal: 'whatsapp' }))
        .toThrow('status de destino');
    }
  });

  it('rejeita canal e empresa inválidos', () => {
    expect(() => validarSincronizacaoConversa({ empresaId: C, novoStatus: 'concluido', canal: 'fax' }))
      .toThrow('Canal inválido');
    expect(() => validarSincronizacaoConversa({ empresaId: null, novoStatus: 'concluido', canal: 'email' }))
      .toThrow('Empresa inválido');
  });

  it('texto de resultado', () => {
    expect(textoConversasAtualizadas(0)).toMatch(/Nenhuma/);
    expect(textoConversasAtualizadas(1)).toBe('1 conversa atualizada.');
    expect(textoConversasAtualizadas(7)).toBe('7 conversas atualizadas.');
  });
});

describe('favoritos', () => {
  it('valida tipo, registro e usuário', () => {
    expect(validarFavorito('company', E, U)).toEqual({ tipo: 'company', entidadeId: E, userId: U });
    expect(validarFavorito('contact', E, U).tipo).toBe('contact');
    expect(() => validarFavorito('deal', E, U)).toThrow('empresas e contatos');
    expect(() => validarFavorito('company', 'x', U)).toThrow('Registro inválido');
    expect(() => validarFavorito('company', E, null)).toThrow('Usuário inválido');
  });

  it('lê o retorno de toggle_favorite', () => {
    expect(lerResultadoFavorito({ action: 'added', is_favorite: true })).toBe(true);
    expect(lerResultadoFavorito({ action: 'removed', is_favorite: false })).toBe(false);
    expect(() => lerResultadoFavorito({ action: 'added' })).toThrow(ErroDeRegra);
    expect(() => lerResultadoFavorito('ok')).toThrow(ErroDeRegra);
  });
});

describe('registro de WhatsApp', () => {
  const ok = { empresaId: E, contatoId: C, telefone: '(11) 91234-5678', mensagem: '  Olá!  ', userId: U };

  it('normaliza telefone e mensagem', () => {
    expect(validarRegistroWhatsapp(ok)).toEqual({
      empresaId: E, contatoId: C, telefone: '11912345678', mensagem: 'Olá!', userId: U,
    });
    expect(validarRegistroWhatsapp({ ...ok, contatoId: null }).contatoId).toBeNull();
    expect(validarRegistroWhatsapp({ ...ok, contatoId: undefined }).contatoId).toBeNull();
  });

  it('valida telefone nos limites', () => {
    expect(somenteDigitos('+55 (11) 9 1234-5678')).toBe('5511912345678');
    expect(telefoneBrValido('1133334444')).toBe(true);
    expect(telefoneBrValido('11912345678')).toBe(true);
    expect(telefoneBrValido('+55 11 91234-5678')).toBe(true);
    expect(telefoneBrValido('551133334444')).toBe(true);
    expect(telefoneBrValido('113333444')).toBe(false);
    expect(telefoneBrValido('0133334444')).toBe(false);
    expect(telefoneBrValido('441133334444')).toBe(false);
    expect(telefoneBrValido('55119123456789')).toBe(false);
    expect(telefoneBrValido('')).toBe(false);
    expect(() => validarRegistroWhatsapp({ ...ok, telefone: '123' })).toThrow('Telefone inválido');
  });

  it('valida mensagem (vazia, limite)', () => {
    expect(() => validarRegistroWhatsapp({ ...ok, mensagem: '   ' })).toThrow('texto da mensagem');
    expect(validarRegistroWhatsapp({ ...ok, mensagem: 'a'.repeat(4000) }).mensagem).toHaveLength(4000);
    expect(() => validarRegistroWhatsapp({ ...ok, mensagem: 'a'.repeat(4001) })).toThrow('máximo 4000');
  });

  it('valida ids', () => {
    expect(() => validarRegistroWhatsapp({ ...ok, empresaId: null })).toThrow('Empresa inválido');
    expect(() => validarRegistroWhatsapp({ ...ok, contatoId: 'zzz' })).toThrow('Contato inválido');
    expect(() => validarRegistroWhatsapp({ ...ok, userId: undefined })).toThrow('Usuário inválido');
  });
});

describe('mensagemDeErro', () => {
  it('traduz erros conhecidos e usa o padrão nos demais', () => {
    expect(mensagemDeErro(new ErroDeRegra('x'), 'p')).toBe('x');
    expect(mensagemDeErro({ code: '42501' }, 'p')).toMatch(/permissão/);
    expect(mensagemDeErro({ code: '23514' }, 'p')).toMatch(/não é aceito/);
    expect(mensagemDeErro({ code: '99999' }, 'p')).toBe('p');
    expect(mensagemDeErro(new Error('boom'), 'p')).toBe('p');
    expect(mensagemDeErro(null, 'p')).toBe('p');
  });
});
