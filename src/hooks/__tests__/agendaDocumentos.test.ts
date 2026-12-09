import { describe, expect, it } from 'vitest';
import {
  categoriaNps, formatarTamanho, linkInternoValido, parseNota, parseTamanho, parseTokens, urlHttpsValida,
  validarAtividade, validarCusto, validarDocumento, validarEvento, validarNotificacao, validarNps, variaveisPendentes,
} from '../agendaDocumentosRegras';

const evento = { titulo: 'Reunião com cliente', inicio: '2026-12-10T09:00', fim: '', tipo: 'meeting', descricao: '', local: '' };

describe('Agenda — compromissos', () => {
  it('aceita compromisso válido, com ou sem término', () => {
    expect(validarEvento(evento)).toBeNull();
    expect(validarEvento({ ...evento, fim: '2026-12-10T10:00' })).toBeNull();
  });
  it('recusa título curto/longo, tipo inválido e data inválida', () => {
    expect(validarEvento({ ...evento, titulo: 'ab' })).toMatch(/título/);
    expect(validarEvento({ ...evento, titulo: 'x'.repeat(201) })).toMatch(/200/);
    expect(validarEvento({ ...evento, tipo: 'festa' })).toMatch(/tipo/);
    expect(validarEvento({ ...evento, inicio: '' })).toMatch(/início/);
  });
  it('término precisa ser depois do início', () => {
    expect(validarEvento({ ...evento, fim: '2026-12-10T09:00' })).toMatch(/depois do início/);
    expect(validarEvento({ ...evento, fim: '2026-12-10T08:00' })).toMatch(/depois do início/);
    expect(validarEvento({ ...evento, fim: 'amanhã' })).toMatch(/inválidas/);
  });
  it('limites de descrição e local', () => {
    expect(validarEvento({ ...evento, descricao: 'x'.repeat(1000) })).toBeNull();
    expect(validarEvento({ ...evento, descricao: 'x'.repeat(1001) })).toMatch(/1000/);
    expect(validarEvento({ ...evento, local: 'x'.repeat(201) })).toMatch(/200/);
  });
});

describe('Aviso pessoal', () => {
  const ok = { titulo: 'Ligar para o cliente', mensagem: '', tipo: 'info', link: '' };
  it('aceita aviso válido e link interno', () => {
    expect(validarNotificacao(ok)).toBeNull();
    expect(validarNotificacao({ ...ok, link: '/meu-dia' })).toBeNull();
  });
  it('recusa tipo fora do CHECK do banco, título e mensagem fora dos limites', () => {
    expect(validarNotificacao({ ...ok, tipo: 'urgent' })).toMatch(/tipo/);
    expect(validarNotificacao({ ...ok, titulo: 'a' })).toMatch(/título/);
    expect(validarNotificacao({ ...ok, titulo: 'x'.repeat(121) })).toMatch(/120/);
    expect(validarNotificacao({ ...ok, mensagem: 'x'.repeat(501) })).toMatch(/500/);
  });
  it('link só interno', () => {
    expect(linkInternoValido('')).toBe(true);
    expect(linkInternoValido('https://exemplo.com')).toBe(false);
    expect(linkInternoValido('//exemplo.com')).toBe(false);
    expect(linkInternoValido('/a b')).toBe(false);
    expect(validarNotificacao({ ...ok, link: 'javascript:alert(1)' })).toMatch(/link/);
  });
});

describe('Documentos por link', () => {
  const ok = { tipoEntidade: 'company', entidadeId: 'e1', nome: 'Contrato.pdf', url: 'https://drive.exemplo.com/arquivo', tipoArquivo: 'contract', tamanho: '', descricao: '' };
  it('aceita documento válido', () => {
    expect(validarDocumento(ok)).toBeNull();
    expect(validarDocumento({ ...ok, tamanho: '2048' })).toBeNull();
  });
  it('exige entidade, nome e link https', () => {
    expect(validarDocumento({ ...ok, entidadeId: '' })).toMatch(/empresa/);
    expect(validarDocumento({ ...ok, tipoEntidade: 'contact', entidadeId: '' })).toMatch(/contato/);
    expect(validarDocumento({ ...ok, tipoEntidade: 'deal' })).toMatch(/pertence/);
    expect(validarDocumento({ ...ok, nome: '  ' })).toMatch(/nome/);
    // eslint-disable-next-line sonarjs/no-clear-text-protocols -- o teste prova que links http são recusados
    expect(validarDocumento({ ...ok, url: 'http://x.com/a' })).toMatch(/https/);
    expect(validarDocumento({ ...ok, url: 'javascript:alert(1)' })).toMatch(/https/);
    expect(validarDocumento({ ...ok, tipoArquivo: 'exe' })).toMatch(/tipo/);
  });
  it('urlHttpsValida', () => {
    expect(urlHttpsValida('https://a.com/x')).toBe(true);
    expect(urlHttpsValida('https://localhost')).toBe(false);
    expect(urlHttpsValida('não é link')).toBe(false);
  });
  it('tamanho em bytes respeita o inteiro de 32 bits do banco', () => {
    expect(parseTamanho('')).toBeUndefined();
    expect(parseTamanho('0')).toBe(0);
    expect(parseTamanho('2147483647')).toBe(2147483647);
    expect(parseTamanho('2147483648')).toBeNull();
    expect(parseTamanho('-1')).toBeNull();
    expect(parseTamanho('1,5')).toBeNull();
    expect(validarDocumento({ ...ok, tamanho: '2147483648' })).toMatch(/tamanho/);
  });
  it('formata tamanho', () => {
    expect(formatarTamanho(null)).toBe('—');
    expect(formatarTamanho(512)).toBe('512 B');
    expect(formatarTamanho(1536)).toBe('1,5 KB');
    expect(formatarTamanho(5 * 1024 * 1024)).toBe('5,0 MB');
  });
});

describe('Modelos de mensagem', () => {
  it('lista variáveis que sobraram sem repetir', () => {
    expect(variaveisPendentes('Olá {{nome}}, valor {{valor}} e {{valor}} até {{data}}')).toEqual(['{{nome}}', '{{valor}}', '{{data}}']);
    expect(variaveisPendentes('Texto sem variável')).toEqual([]);
    expect(variaveisPendentes('{{ }} {}')).toEqual(['{{ }}']);
  });
});

describe('Atividade manual', () => {
  const ok = { tipo: 'call_made', descricao: 'Liguei e confirmei o pedido', empresaId: 'e1', contatoId: '' };
  it('aceita com empresa ou com contato', () => {
    expect(validarAtividade(ok)).toBeNull();
    expect(validarAtividade({ ...ok, empresaId: '', contatoId: 'c1' })).toBeNull();
  });
  it('recusa sem alvo, tipo fora do CHECK e descrição fora dos limites', () => {
    expect(validarAtividade({ ...ok, empresaId: '' })).toMatch(/empresa ou o contato/);
    expect(validarAtividade({ ...ok, tipo: 'login' })).toMatch(/tipo/);
    expect(validarAtividade({ ...ok, descricao: 'ok' })).toMatch(/Descreva/);
    expect(validarAtividade({ ...ok, descricao: 'x'.repeat(1001) })).toMatch(/1000/);
  });
});

describe('NPS', () => {
  it('nota inteira de 0 a 10', () => {
    expect(parseNota('0')).toBe(0);
    expect(parseNota('10')).toBe(10);
    expect(parseNota(' 7 ')).toBe(7);
    expect(parseNota('11')).toBeNull();
    expect(parseNota('-1')).toBeNull();
    expect(parseNota('7,5')).toBeNull();
    expect(parseNota('')).toBeNull();
    expect(parseNota('dez')).toBeNull();
  });
  it('categoria nos limites 6/7 e 8/9', () => {
    expect(categoriaNps(10)).toBe('promotor');
    expect(categoriaNps(9)).toBe('promotor');
    expect(categoriaNps(8)).toBe('neutro');
    expect(categoriaNps(7)).toBe('neutro');
    expect(categoriaNps(6)).toBe('detrator');
    expect(categoriaNps(0)).toBe('detrator');
  });
  it('validação e limite do comentário', () => {
    expect(validarNps({ nota: '9', comentario: '' })).toBeNull();
    expect(validarNps({ nota: '', comentario: '' })).toMatch(/nota/);
    expect(validarNps({ nota: '9', comentario: 'x'.repeat(1001) })).toMatch(/1000/);
  });
});

describe('Custo de IA', () => {
  it('tokens: aceita separador de milhar e vazio como zero', () => {
    expect(parseTokens('1.500')).toBe(1500);
    expect(parseTokens('')).toBe(0);
    expect(parseTokens('abc')).toBeNull();
    expect(parseTokens('2147483648')).toBeNull();
  });
  it('exige modelo e ao menos um token', () => {
    expect(validarCusto({ modelo: 'm', entrada: '1000', saida: '' })).toBeNull();
    expect(validarCusto({ modelo: '', entrada: '1000', saida: '10' })).toMatch(/modelo/);
    expect(validarCusto({ modelo: 'm', entrada: '', saida: '' })).toMatch(/tokens/);
    expect(validarCusto({ modelo: 'm', entrada: '0', saida: '0' })).toMatch(/tokens/);
    expect(validarCusto({ modelo: 'm', entrada: '-5', saida: '1' })).toMatch(/inteiros/);
  });
});
