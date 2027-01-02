import { afterAll, beforeAll, describe, expect, it } from 'vitest';
import * as Sentry from '@sentry/react';
import { avisarSentry, iniciarCom, resetSentryParaTestes } from '@/lib/sentry';

/**
 * E207 ponta a ponta: SDK real do Sentry, com as opções reais do sistema. Só o transporte é
 * trocado, então `enviados` é exatamente o que sairia pela rede. Nenhum nome é informado ao filtro.
 */
const NOME = 'Zuleica Quixabeira';
const EMAIL = 'zuleica.quixabeira@exemplo.invalido';
const CPF = '529.982.247-25';
const TEL = '(11) 98888-7777';
const FICTICIOS = [
  NOME, 'Zuleica', 'Quixabeira', EMAIL, CPF, '52998224725', TEL, '98888-7777', '11988887777',
];

const enviados: string[] = [];

function eventos() {
  return enviados
    .flatMap((envelope) => envelope.split('\n'))
    .filter((linha) => linha.startsWith('{') && linha.includes('"exception"'))
    .map((linha) => JSON.parse(linha));
}

beforeAll(() => {
  resetSentryParaTestes();
  iniciarCom('https://chavefalsa@exemplo.invalido/1', {
    init: (opcoes) => Sentry.init({
      ...opcoes,
      transport: (t) => Sentry.createTransport(t, async (pedido) => {
        enviados.push(typeof pedido.body === 'string' ? pedido.body : new TextDecoder().decode(pedido.body));
        return { statusCode: 200 };
      }),
    }),
    captureException: Sentry.captureException,
  });
});

afterAll(async () => {
  await Sentry.close();
  resetSentryParaTestes();
});

describe('E207 — o que sai para o Sentry com o SDK real', () => {
  it('nome em arquivo do armazenamento e em número solto também não sai', async () => {
    avisarSentry(new Error('Failed to fetch'), { tentativa: { numero: Number('11988887777') } });
    Sentry.addBreadcrumb({
      category: 'fetch',
      data: { url: 'https://api.exemplo.invalido/storage/v1/object/public/anexos/Zuleica-Quixabeira.pdf' },
    });
    avisarSentry(new Error('Load failed'));
    await Sentry.flush(2000);
    expect(eventos()).toHaveLength(2);
    for (const valor of [...FICTICIOS, 'Quixabeira.pdf']) expect(enviados.join('\n'), valor).not.toContain(valor);
    enviados.length = 0;
  });

  it('erro provocado chega com tipo e pilha, sem nenhum dos valores fictícios', async () => {
    const botao = document.createElement('button');
    botao.setAttribute('aria-label', `Editar ${NOME}`);
    botao.setAttribute('title', `${NOME} ${TEL}`);
    document.body.appendChild(botao);
    botao.addEventListener('click', () => {});
    botao.click();
    console.error(`Falha ao salvar ${NOME}`, { email: EMAIL, cpf: CPF });
    window.history.pushState({}, '', `/contatos?busca=${encodeURIComponent(NOME)}`);
    Sentry.addBreadcrumb({
      category: 'fetch',
      data: { method: 'GET', status_code: 403, url: `https://api.exemplo.invalido/rest/v1/contacts?full_name=ilike.*Zuleica*&phone=eq.11988887777` },
    });

    avisarSentry(new TypeError(`Não foi possível salvar ${NOME} <${EMAIL}>, CPF ${CPF}, tel ${TEL}`), {
      source: 'tanstack-query',
      queryKey: ['contacts', { busca: NOME }],
      detalhe: `Contato ${NOME}`,
      componentStack: '\n    at FichaDoContato (https://sistema.exemplo.invalido/assets/index.js:1:2)',
    });
    await Sentry.flush(2000);

    const [evento] = eventos();
    expect(evento.extra.queryKey[0]).toBe('contacts');
    expect(evento.contexts.trace.trace_id).toMatch(/^[0-9a-f]{32}$/);
    expect(evento.request.url).toMatch(/\/contatos$/);
    expect(evento.event_id).toMatch(/^[0-9a-f]{32}$/);
    expect(evento.exception.values[0].type).toBe('TypeError');
    expect(evento.exception.values[0].stacktrace.frames.length).toBeGreaterThan(0);
    expect(evento.extra.componentStack).toContain('FichaDoContato');
    const tudo = enviados.join('\n');
    for (const valor of FICTICIOS) expect(tudo, valor).not.toContain(valor);
    expect(tudo).not.toContain(encodeURIComponent(NOME));
  });

  it('mensagem técnica conhecida continua legível', async () => {
    enviados.length = 0;
    const tecnicas = [
      "Cannot read properties of undefined (reading 'map')",
      'Failed to fetch',
      'permission denied for table contacts',
      'new row violates row-level security policy for table "contacts"',
      '[Web Vital] LCP above threshold: 4200.5 > 4000',
    ];
    for (const texto of tecnicas) avisarSentry(new Error(texto));
    await Sentry.flush(2000);
    expect(eventos().map((e) => e.exception.values[0].value)).toEqual(tecnicas);
  });

  it('rejeição de promessa com objeto não leva o conteúdo', async () => {
    enviados.length = 0;
    Sentry.captureException({ contato: NOME, observacao: `ligar para ${NOME}` });
    await Sentry.flush(2000);
    expect(eventos()).toHaveLength(1);
    expect(enviados.join('\n')).not.toContain('Quixabeira');
  });
});
