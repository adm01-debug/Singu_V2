import { describe, expect, it } from 'vitest';
import { ErroDeRegra } from '@/lib/erroDeRegra';
import {
  marcadoresPendentes,
  mensagemErroModelo,
  normalizarTags,
  notasParaRpc,
  validarModelo,
  validarRegistroInteracao,
} from '@/hooks/useModelosInteracao';
import {
  gerarSegredo,
  lerCabecalhos,
  normalizarEventos,
  urlResumida,
  validarEventos,
  validarSegredo,
  validarUrlWebhook,
  validarWebhook,
} from '@/hooks/useWebhooksSaida';

const modeloOk = { nome: 'Follow-up pós visita', tipo: 'email', assunto: '', conteudo: 'Olá, {{nome_empresa}}!', tags: ['visita'] };

describe('validarModelo', () => {
  it('aceita modelo válido', () => expect(validarModelo(modeloOk)).toBeNull());
  it('exige nome com 3+ letras e no máximo 120', () => {
    expect(validarModelo({ ...modeloOk, nome: ' ab ' })).toMatch(/nome/i);
    expect(validarModelo({ ...modeloOk, nome: 'a'.repeat(121) })).toMatch(/120/);
    expect(validarModelo({ ...modeloOk, nome: 'a'.repeat(120) })).toBeNull();
  });
  it('só aceita tipos que o banco aceita em interactions e que são manuais', () => {
    expect(validarModelo({ ...modeloOk, tipo: '' })).toMatch(/tipo/i);
    expect(validarModelo({ ...modeloOk, tipo: 'system' })).toMatch(/tipo/i);
    expect(validarModelo({ ...modeloOk, tipo: 'sdr_alert' })).toMatch(/tipo/i);
    expect(validarModelo({ ...modeloOk, tipo: 'whatsapp' })).toBeNull();
  });
  it('exige texto e limita em 5000', () => {
    expect(validarModelo({ ...modeloOk, conteudo: '   ' })).toMatch(/texto/i);
    expect(validarModelo({ ...modeloOk, conteudo: 'x'.repeat(5001) })).toMatch(/5000/);
    expect(validarModelo({ ...modeloOk, conteudo: 'x'.repeat(5000) })).toBeNull();
  });
  it('limita assunto e etiquetas', () => {
    expect(validarModelo({ ...modeloOk, assunto: 'x'.repeat(201) })).toMatch(/assunto/i);
    expect(validarModelo({ ...modeloOk, tags: Array.from({ length: 11 }, (_, i) => `t${i}`) })).toMatch(/etiquetas/i);
    expect(validarModelo({ ...modeloOk, tags: ['x'.repeat(31)] })).toMatch(/etiqueta/i);
  });
});

describe('normalizarTags', () => {
  it('apara, põe em minúsculas e remove repetidas e vazias', () => {
    expect(normalizarTags([' Visita ', 'visita', '', 'VIP'])).toEqual(['visita', 'vip']);
  });
});

describe('marcadoresPendentes', () => {
  it('lista marcadores {{x}} sem repetir', () => {
    expect(marcadoresPendentes('Oi {{nome_contato}}, {{ nome_empresa }} e {{nome_contato}}')).toEqual(['{{nome_contato}}', '{{ nome_empresa }}']);
  });
  it('devolve vazio sem marcadores', () => expect(marcadoresPendentes('Texto simples { }')).toEqual([]));
});

describe('notasParaRpc', () => {
  it('vazio ou só espaços vira undefined, para o banco usar o texto do modelo', () => {
    expect(notasParaRpc('')).toBeUndefined();
    expect(notasParaRpc('   ')).toBeUndefined();
  });
  it('mantém texto aparado', () => expect(notasParaRpc('  ligar amanhã ')).toBe('ligar amanhã'));
});

describe('validarRegistroInteracao', () => {
  const base = { tipoModelo: 'whatsapp', conteudoModelo: 'Olá', companyId: 'emp-1', contactId: '', notas: '' };
  it('aceita empresa + texto do modelo', () => expect(validarRegistroInteracao(base)).toBeNull());
  it('exige empresa', () => expect(validarRegistroInteracao({ ...base, companyId: '' })).toMatch(/empresa/i));
  it('recusa tipo fora do CHECK de interactions', () => {
    expect(validarRegistroInteracao({ ...base, tipoModelo: 'fax' })).toMatch(/tipo/i);
  });
  it('modelo sem texto exige observações', () => {
    expect(validarRegistroInteracao({ ...base, conteudoModelo: null })).toMatch(/sem texto/i);
    expect(validarRegistroInteracao({ ...base, conteudoModelo: '  ' })).toMatch(/sem texto/i);
    expect(validarRegistroInteracao({ ...base, conteudoModelo: null, notas: 'Falei com o cliente' })).toBeNull();
  });
  it('limita observações em 5000', () => {
    expect(validarRegistroInteracao({ ...base, notas: 'x'.repeat(5001) })).toMatch(/5000/);
  });
});

describe('mensagemErroModelo', () => {
  it('ErroDeRegra passa direto', () => expect(mensagemErroModelo(new ErroDeRegra('Oi'), 'x')).toBe('Oi'));
  it('mapeia códigos do Postgres', () => {
    expect(mensagemErroModelo({ code: '42501', message: 'Unauthorized: x' }, 'x')).toMatch(/permissão/i);
    expect(mensagemErroModelo({ code: '23514', message: 'check' }, 'x')).toMatch(/não é aceito/i);
  });
  it('template inexistente e desconhecido', () => {
    expect(mensagemErroModelo({ message: 'Template não encontrado' }, 'x')).toMatch(/não encontrado/i);
    expect(mensagemErroModelo({ message: 'boom' }, 'padrão')).toBe('padrão');
  });
});

describe('validarUrlWebhook', () => {
  it('aceita https público', () => expect(validarUrlWebhook('https://exemplo.com.br/hook?x=1')).toBeNull());
  it('recusa vazio, texto solto e http', () => {
    expect(validarUrlWebhook('  ')).toMatch(/informe/i);
    expect(validarUrlWebhook('exemplo')).toMatch(/inválida/i);
    // eslint-disable-next-line sonarjs/no-clear-text-protocols -- o teste prova que o validador recusa http
    expect(validarUrlWebhook('http://exemplo.com/hook')).toMatch(/https/i);
  });
  it('recusa endereços internos e locais', () => {
    for (const u of ['https://localhost/x', 'https://127.0.0.1/x', 'https://10.0.0.5/x', 'https://192.168.1.1/x', 'https://172.16.0.1/x',
      'https://169.254.169.254/x', 'https://[::1]/x', 'https://srv.internal/x', 'https://impressora.local/x', 'https://[fd00::1]/x']) {
      expect(validarUrlWebhook(u), u).toMatch(/público/i);
    }
    expect(validarUrlWebhook('https://172.32.0.1/x')).toBeNull();
  });
  it('recusa usuário e senha na URL e host sem domínio', () => {
    expect(validarUrlWebhook('https://user:pass@exemplo.com/x')).toMatch(/usuário/i);
    expect(validarUrlWebhook('https://intranet/x')).toMatch(/domínio/i);
  });
  it('limita a 2048 caracteres', () => {
    expect(validarUrlWebhook(`https://exemplo.com/${'a'.repeat(2048)}`)).toMatch(/2048/);
  });
});

describe('eventos', () => {
  it('normaliza e remove repetidos', () => expect(normalizarEventos([' Contact.Created ', 'contact.created', ''])).toEqual(['contact.created']));
  it('exige ao menos um', () => expect(validarEventos([])).toMatch(/pelo menos/i));
  it('aceita notação com ponto, _ e *', () => expect(validarEventos(['contact.created', 'deal.stage_changed', 'lead.*'])).toBeNull());
  it('recusa formato inválido', () => {
    expect(validarEventos(['Contato Criado'])).toMatch(/inválido/i);
    expect(validarEventos(['1evento'])).toMatch(/inválido/i);
    expect(validarEventos(['a..b'])).toMatch(/inválido/i);
  });
  it('limita a 20 eventos', () => {
    expect(validarEventos(Array.from({ length: 21 }, (_, i) => `e${i}`))).toMatch(/20/);
    expect(validarEventos(Array.from({ length: 20 }, (_, i) => `e${i}`))).toBeNull();
  });
});

describe('validarSegredo', () => {
  it('vazio é permitido', () => expect(validarSegredo('  ')).toBeNull());
  it('exige 16 a 256 caracteres', () => {
    expect(validarSegredo('curto')).toMatch(/16/);
    expect(validarSegredo('x'.repeat(16))).toBeNull();
    expect(validarSegredo('x'.repeat(257))).toMatch(/256/);
  });
  it('gerarSegredo cumpre a própria regra e varia', () => {
    const a = gerarSegredo();
    expect(a).toMatch(/^[0-9a-f]{48}$/);
    expect(validarSegredo(a)).toBeNull();
    expect(gerarSegredo()).not.toBe(a);
  });
});

describe('lerCabecalhos', () => {
  it('vazio vira objeto vazio', () => expect(lerCabecalhos('  \n ')).toEqual({}));
  it('lê Nome: valor, inclusive valor com dois-pontos', () => {
    expect(lerCabecalhos('X-Token: abc\nAuthorization: Bearer a:b')).toEqual({ 'X-Token': 'abc', Authorization: 'Bearer a:b' });
  });
  it('recusa linha sem nome ou valor', () => {
    expect(() => lerCabecalhos('sem-dois-pontos')).toThrow(ErroDeRegra);
    expect(() => lerCabecalhos(': valor')).toThrow(ErroDeRegra);
    expect(() => lerCabecalhos('Nome:')).toThrow(ErroDeRegra);
  });
  it('recusa nome inválido, cabeçalho do sistema e repetido (sem diferenciar maiúsculas)', () => {
    expect(() => lerCabecalhos('X Token: a')).toThrow(/inválido/);
    expect(() => lerCabecalhos('Host: a')).toThrow(/sistema/);
    expect(() => lerCabecalhos('content-type: a')).toThrow(/sistema/);
    expect(() => lerCabecalhos('X-A: 1\nx-a: 2')).toThrow(/repetido/);
  });
  it('limita quantidade e tamanho do valor', () => {
    const onze = Array.from({ length: 11 }, (_, i) => `X-${i}: v`).join('\n');
    expect(() => lerCabecalhos(onze)).toThrow(/10/);
    expect(() => lerCabecalhos(`X-A: ${'v'.repeat(501)}`)).toThrow(/longo/);
  });
});

describe('validarWebhook', () => {
  const ok = { nome: 'ERP', url: 'https://exemplo.com.br/hook', eventos: ['contact.created'], segredo: '', cabecalhos: 'X-A: 1' };
  it('devolve os cabeçalhos lidos', () => expect(validarWebhook(ok)).toEqual({ 'X-A': '1' }));
  it('exige nome de 3 a 100 letras', () => {
    expect(() => validarWebhook({ ...ok, nome: 'ab' })).toThrow(/nome/i);
    expect(() => validarWebhook({ ...ok, nome: 'a'.repeat(101) })).toThrow(/100/);
  });
  it('propaga erro de URL, evento e segredo como ErroDeRegra', () => {
    // eslint-disable-next-line sonarjs/no-clear-text-protocols -- o teste prova que o validador recusa http
    expect(() => validarWebhook({ ...ok, url: 'http://x.com' })).toThrow(ErroDeRegra);
    expect(() => validarWebhook({ ...ok, eventos: [] })).toThrow(ErroDeRegra);
    expect(() => validarWebhook({ ...ok, segredo: 'curto' })).toThrow(ErroDeRegra);
  });
});

describe('urlResumida', () => {
  it('esconde a query string, que costuma levar token', () => {
    expect(urlResumida('https://exemplo.com/hook?token=abc')).toBe('exemplo.com/hook?…');
    expect(urlResumida('https://exemplo.com/')).toBe('exemplo.com');
  });
  it('URL quebrada não explode', () => expect(urlResumida('???')).toBe('URL inválida'));
});
