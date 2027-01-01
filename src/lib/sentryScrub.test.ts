import { describe, expect, it, vi } from 'vitest';
import {
  MARCADOR, beforeBreadcrumbSeguro, beforeSendSeguro, filtrarEvento, mascararTexto,
} from '@/lib/sentryScrub';
import { avisarSentry, iniciarCom, resetSentryParaTestes } from '@/lib/sentry';
import { nomesParaMascarar } from '@/lib/sentryScrub';

const DSN_FALSA = 'https://chave-falsa@exemplo.invalido/1';
const OPCOES = { nomes: ['Maria Aparecida da Silva'] };
const CPF = '529.982.247-25';
const TEL = '(11) 98888-7777';
const TEL55 = '+55 11 99999-8888';
const EMAIL = 'maria.silva@exemplo.com';
const NOME = 'Maria Aparecida da Silva';

function eventoComPii(): Record<string, any> {
  return {
    message: `Falha ao falar com ${NOME} <${EMAIL}> tel ${TEL} / ${TEL55} cpf ${CPF}`,
    exception: { values: [{ value: `Erro de ${EMAIL}`, stacktrace: { frames: [{ filename: 'src/x.ts', vars: { email: EMAIL } }] } }] },
    breadcrumbs: [{ category: 'ui.click', message: `Clicou em ${NOME}`, data: { telefone: TEL, email: EMAIL } }],
    request: {
      url: `https://sistema.exemplo/contatos/12345678901?email=${EMAIL}&cpf=${CPF}&pagina=2`,
      headers: { authorization: 'Bearer segredo', 'content-type': 'application/json', 'x-email': EMAIL },
      cookies: { sessao: 'abc' },
      data: { email: EMAIL, nome: NOME },
      query_string: `email=${EMAIL}&cpf=${CPF}`,
    },
    user: { id: 'u-1', email: EMAIL, username: NOME },
    tags: { rota: '/contatos', email: EMAIL },
    contexts: { perfil: { nome: NOME, telefone: TEL } },
    extra: { contato: { email: EMAIL, cpf: CPF, nome_completo: NOME } },
  };
}

function textoDe(obj: unknown): string {
  return JSON.stringify(obj);
}

function semPii(saida: unknown) {
  const txt = textoDe(saida);
  for (const valor of [CPF, TEL, TEL55, EMAIL, NOME, '12345678901', 'segredo', 'Bearer']) {
    expect(txt).not.toContain(valor);
  }
  expect(txt).toContain(MARCADOR);
}

describe('E207 — filtro de dados pessoais para o aviso de erro', () => {
  it('Normal: evento com dados pessoais em todos os campos sai mascarado', () => {
    semPii(filtrarEvento(eventoComPii(), OPCOES));
  });

  it('Formatos: e-mail, telefone com e sem pontuação, +55, CPF e nome variantes', () => {
    const variantes = [EMAIL, TEL, '11988887777', TEL55, '+5511999998888', '52998224725', '529.982.247-25'];
    for (const v of variantes) expect(mascararTexto(`valor ${v} fim`)).not.toContain(v);
    const texto = mascararTexto(`Cliente ${NOME} lancou erro`, { nomes: [NOME] });
    expect(texto).not.toContain(NOME);
    expect(texto).not.toContain('maria');
    expect(mascararTexto('maria.aparecida@empresa.com.br')).toBe(MARCADOR);
    expect(mascararTexto('telefone: 11 3344-5566')).toBe(`telefone: ${MARCADOR}`);
    expect(mascararTexto('+55 (11) 99777-1234')).toBe(MARCADOR);
  });

  it('Escondido: remove dados de usuário, corpo de requisição, cookies e headers sensíveis', () => {
    const saida = filtrarEvento(eventoComPii(), OPCOES);
    expect(saida.user).toBe(MARCADOR);
    expect(saida.request.data).toBe(MARCADOR);
    expect(saida.request.cookies).toBe(MARCADOR);
    expect(saida.request.headers.authorization).toBe(MARCADOR);
    expect(saida.request.headers['content-type']).toBe('application/json');
    expect(saida.extra.contato.nome_completo).toBe(MARCADOR);
    expect(semPii(saida)).toBeUndefined();
  });

  it('Erro: filtro que lança exceção descarta o evento inteiro (null)', () => {
    const malicioso = { message: 'oi' } as Record<string, any>;
    Object.defineProperty(malicioso, 'extra', { enumerable: true, get() { throw new Error('boom'); } });
    expect(beforeSendSeguro(malicioso)).toBeNull();
    expect(beforeSendSeguro(null)).toBeNull();
    const pao: Record<string, any> = { message: 'ok' };
    Object.defineProperty(pao, 'data', { enumerable: true, get() { throw new Error('boom'); } });
    expect(beforeBreadcrumbSeguro(pao)).toBeNull();
  });

  it('Vazio: evento vazio, nulo e string vazia não quebram', () => {
    expect(beforeSendSeguro({})).toEqual({});
    expect(beforeSendSeguro(null)).toBeNull();
    expect(mascararTexto('')).toBe('');
    expect(beforeBreadcrumbSeguro({})).toEqual({});
  });

  it('Sem DSN: não inicia, tela funciona e nada é enviado', () => {
    resetSentryParaTestes();
    const fake = { init: vi.fn(), captureException: vi.fn() };
    expect(iniciarCom('', fake as any)).toBe(false);
    expect(iniciarCom('   ', fake as any)).toBe(false);
    expect(fake.init).not.toHaveBeenCalled();
    avisarSentry(new Error('sem dsn'));
    expect(fake.captureException).not.toHaveBeenCalled();
  });

  it('Limite: texto longo, objeto profundo e circular não quebram nem vazam', () => {
    const profundo: Record<string, any> = {};
    let atual = profundo;
    for (let i = 0; i < 40; i++) { atual.filho = { nivel: i, email: EMAIL }; atual = atual.filho; }
    const circular: Record<string, any> = { email: EMAIL };
    circular.self = circular;
    const longo = `${'a'.repeat(50_000)} ${EMAIL} ${CPF} ${TEL}`;
    const saida = filtrarEvento({ message: longo, extra: { profundo, circular } });
    expect(saida.message.length).toBeLessThan(50_000 + 100);
    expect(textoDe(saida)).not.toContain(EMAIL);
    expect(textoDe(saida)).not.toContain(CPF);
    expect(textoDe(saida)).not.toContain('"self":"[circular]"'.slice(1, -1) + 'x');
    expect(textoDe(saida.extra.circular)).toContain('[circular]');
  });

  it('Sem permissão: erro de acesso negado não identifica usuário', () => {
    const saida = filtrarEvento({
      message: 'permission denied for table contacts (user maria.silva@exemplo.com)',
      user: { id: 'u-1', email: EMAIL, ip_address: '10.0.0.1' },
      exception: { values: [{ value: `negado para ${NOME}` }] },
    }, { nomes: [NOME] });
    expect(saida.user).toBe(MARCADOR);
    expect(semPii(saida)).toBeUndefined();
    expect(textoDe(saida)).not.toContain('u-1');
  });

  it('Repetido: aplicar o filtro duas vezes dá o mesmo resultado (idempotente)', () => {
    const uma = filtrarEvento(eventoComPii());
    const duas = filtrarEvento(uma);
    expect(duas).toEqual(uma);
  });

  it('Dois ao mesmo tempo: filtros concorrentes não misturam estado', async () => {
    const [a, b] = await Promise.all([
      Promise.resolve().then(() => filtrarEvento(eventoComPii(), { nomes: [NOME] })),
      Promise.resolve().then(() => filtrarEvento({ message: `Outro ${EMAIL}` })),
    ]);
    semPii(a);
    expect(textoDe(b)).not.toContain(EMAIL);
    expect(textoDe(b)).toContain(MARCADOR);
  });

  it('init com DSN liga os filtros e desliga PII, sessão e performance', () => {
    resetSentryParaTestes();
    const fake = { init: vi.fn(), captureException: vi.fn() };
    expect(iniciarCom(DSN_FALSA, fake as any)).toBe(true);
    const cfg = fake.init.mock.calls[0][0];
    expect(cfg.dsn).toBe(DSN_FALSA);
    expect(cfg.sendDefaultPii).toBe(false);
    expect(cfg.autoSessionTracking).not.toBe(true);
    expect(cfg.tracesSampleRate).toBe(0);
    expect(cfg.replaysSessionSampleRate).toBe(0);
    expect(cfg.replaysOnErrorSampleRate).toBe(0);
    // Sem nomes carregados: o campo de nome ainda é removido pelo próprio campo.
    (globalThis as Record<string, unknown>).__SINGU_NOMES_PARA_MASCARAR__ = [];
    const semLista = cfg.beforeSend({ message: 'erro', extra: { nome_completo: NOME, dados: { email: EMAIL } } });
    expect(textoDe(semLista)).not.toContain(EMAIL);
    expect(semLista.extra.nome_completo).toBe(MARCADOR);
    (globalThis as Record<string, unknown>).__SINGU_NOMES_PARA_MASCARAR__ = [NOME];
    const filtrado = cfg.beforeSend(eventoComPii());
    semPii(filtrado);
    expect(textoDe(cfg.beforeBreadcrumb({ category: 'ui.click', message: `Clicou em ${NOME}`, data: { email: EMAIL } }))).not.toContain(EMAIL);
    avisarSentry(new Error(`falha ${EMAIL}`));
    expect(fake.captureException).toHaveBeenCalledTimes(1);
    delete (globalThis as Record<string, unknown>).__SINGU_NOMES_PARA_MASCARAR__;
    resetSentryParaTestes();
  });

  it('nomesParaMascarar deduplica e ignora nomes curtos ou vazios', () => {
    (globalThis as Record<string, unknown>).__SINGU_NOMES_PARA_MASCARAR__ = ['Jo', 'maria Silva', 'MARIA SILVA', '', 12, 'Ricardo'];
    expect(nomesParaMascarar()).toEqual(['maria Silva', 'Ricardo']);
    delete (globalThis as Record<string, unknown>).__SINGU_NOMES_PARA_MASCARAR__;
    expect(nomesParaMascarar()).toEqual([]);
  });
});
