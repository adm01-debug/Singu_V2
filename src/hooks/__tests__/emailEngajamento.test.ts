import { describe, expect, it } from 'vitest';
import { lerEngajamento, resumoEngajamento, validarLinkClique } from '@/hooks/emailEngajamento.regras';

describe('lerEngajamento', () => {
  it('lê abertura, clique e link do metadata', () => {
    const e = lerEngajamento({ email_opened_at: '2026-12-09T10:00:00Z', email_clicked_at: '2026-12-09T10:05:00Z', clicked_link: 'https://x.com' });
    expect(e).toEqual({ abertoEm: '2026-12-09T10:00:00Z', clicadoEm: '2026-12-09T10:05:00Z', link: 'https://x.com' });
  });
  it.each([null, undefined, 'texto', 5, [], {}])('metadata %j vira tudo nulo', (m) => {
    expect(lerEngajamento(m)).toEqual({ abertoEm: null, clicadoEm: null, link: null });
  });
  it('ignora datas inválidas e textos em branco', () => {
    expect(lerEngajamento({ email_opened_at: 'ontem', email_clicked_at: '  ', clicked_link: '' })).toEqual({ abertoEm: null, clicadoEm: null, link: null });
  });
});

describe('validarLinkClique', () => {
  it('aceita https', () => expect(validarLinkClique(' https://exemplo.com/a?b=1 ')).toBeNull());
  it.each([['', 'Informe'], [`${'http'}://x.com`, 'https'], ['javascript:alert(1)', 'https'], ['x com', 'espaços'], ['https://a.com/ b', 'espaços'], [`https://x.com/${'a'.repeat(500)}`, 'longo'], ['exemplo.com', 'https']])('recusa %j', (l, trecho) => {
    expect(validarLinkClique(l)).toContain(trecho);
  });
});

describe('resumoEngajamento', () => {
  it('prioriza clique, depois abertura', () => {
    expect(resumoEngajamento({ abertoEm: 'a', clicadoEm: 'b', link: null })).toContain('clicou');
    expect(resumoEngajamento({ abertoEm: 'a', clicadoEm: null, link: null })).toContain('abriu');
    expect(resumoEngajamento({ abertoEm: null, clicadoEm: null, link: null })).toContain('Sem engajamento');
  });
});

import { mensagemErroChurn, nivelDoPercentual, percentualChurn } from '@/hooks/churnPredicao.regras';
import { lerProgressoAtualizado, validarValorMeta } from '@/hooks/useMetasPessoais';

describe('churn: percentual e nível', () => {
  it('normaliza escalas 0–1 e 0–100', () => {
    expect(percentualChurn(0.55)).toBe(55);
    expect(percentualChurn(55)).toBe(55);
    expect(percentualChurn(1)).toBe(100);
    expect(percentualChurn('72.4')).toBe(72);
    expect(percentualChurn(250)).toBe(100);
    expect(percentualChurn(0)).toBe(0);
  });
  it.each([null, undefined, -1, NaN, 'abc'])('valor inválido %j vira null', (v) => expect(percentualChurn(v as never)).toBeNull());
  it('níveis nos limites do banco', () => {
    expect([null, 0, 39, 40, 59, 60, 79, 80, 100].map((p) => nivelDoPercentual(p))).toEqual([null, 'low', 'low', 'medium', 'medium', 'high', 'high', 'critical', 'critical']);
  });
  it('traduz erros do banco', () => {
    expect(mensagemErroChurn({ code: '42501' })).toContain('responsável');
    expect(mensagemErroChurn({ code: '23502' })).toContain('sem responsável');
    expect(mensagemErroChurn(null)).toContain('Não foi possível');
  });
});

describe('progresso de meta pessoal', () => {
  it('valida o valor atual', () => {
    expect(validarValorMeta('12,5')).toBeNull();
    expect(validarValorMeta('0')).toBeNull();
    for (const v of ['', 'abc', '-1', '2000000000']) expect(validarValorMeta(v)).not.toBeNull();
  });
  it('lê a resposta da RPC', () => {
    expect(lerProgressoAtualizado({ achieved: true })).toEqual({ batida: true });
    expect(lerProgressoAtualizado({ achieved: false })).toEqual({ batida: false });
    expect(() => lerProgressoAtualizado({ error: 'Meta não encontrada' })).toThrow('Meta não encontrada');
    expect(lerProgressoAtualizado(null)).toEqual({ batida: false });
  });
});
