import { describe, expect, it } from 'vitest';
import { createElement } from 'react';
import { render, screen } from '@testing-library/react';
import {
  buildHighlightRegex,
  extractObjectionTerms,
  normalizeText,
  pickSnippet,
  renderHighlighted,
} from '../objection-examples-text';
import { bucketOf, sentimentBucketOf, sentimentStyle } from '../objection-examples-buckets';

describe('buckets de tipo e sentimento', () => {
  it('normaliza variacoes de type para o bucket de filtro', () => {
    // `voice` e checado antes de `call`: voice_call cai em audio de proposito.
    expect(bucketOf('voice_call')).toBe('audio');
    expect(bucketOf('phone')).toBe('call');
    expect(bucketOf('audio_message')).toBe('audio');
    expect(bucketOf('meeting_transcript')).toBe('transcript');
    expect(bucketOf('e-mail')).toBe('email');
    expect(bucketOf(null)).toBe('other');
  });

  it('normaliza sentimento e mapeia estilo', () => {
    expect(sentimentBucketOf('Positivo')).toBe('positive');
    expect(sentimentBucketOf('ruim')).toBe('negative');
    expect(sentimentBucketOf('')).toBe('unknown');
    expect(sentimentStyle('negativo').cls).toBe('text-destructive');
    expect(sentimentStyle('indefinido').label).toBe('indefinido');
  });
});

describe('normalizeText', () => {
  it('remove acentos e caixa', () => {
    expect(normalizeText('Preço é Alto')).toBe('preco e alto');
    expect(normalizeText(null)).toBe('');
  });
});

describe('extractObjectionTerms', () => {
  it('descarta stopwords, curtos e repetidos, longos primeiro', () => {
    const termos = extractObjectionTerms('O preço é muito alto para o nosso orçamento, preço');
    expect(termos).not.toContain('para');
    expect(termos).not.toContain('muito');
    expect(termos.filter((t) => t === 'preco')).toHaveLength(1);
    expect(termos[0]).toBe('orcamento');
  });
});

describe('pickSnippet', () => {
  const longo = `${'a'.repeat(200)} orçamento apertado ${'b'.repeat(400)}`;

  it('centra a janela no termo encontrado e sinaliza prefixo/sufixo', () => {
    const { snippet, prefix, suffix } = pickSnippet(longo, ['orcamento'], 120);
    expect(snippet).toContain('orçamento');
    expect(prefix).toBe(true);
    expect(suffix).toBe(true);
    expect(snippet.length).toBeLessThanOrEqual(120);
  });

  it('sem termo, devolve o inicio do conteudo', () => {
    const { snippet, prefix } = pickSnippet(longo, ['inexistente'], 120);
    expect(snippet.startsWith('a'.repeat(20))).toBe(true);
    expect(prefix).toBe(false);
  });

  it('conteudo curto volta inteiro', () => {
    expect(pickSnippet('curto', ['x'], 280)).toEqual({ snippet: 'curto', prefix: false, suffix: false });
  });
});

describe('renderHighlighted', () => {
  it('marca o termo literal', () => {
    const regex = buildHighlightRegex(extractObjectionTerms('preço'));
    const node = renderHighlighted('o preço subiu', regex, 'marca', createElement);
    render(<div data-testid="alvo">{node}</div>);
    expect(screen.getByTestId('alvo').innerHTML).toContain('<mark class="marca">preço</mark>');
  });
});
