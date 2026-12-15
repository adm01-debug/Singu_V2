/**
 * Contrato do perfil NLP usado pela edge `nlp-analyzer` e pelo front.
 * O calculo vive em `supabase/functions/_shared/nlp/perfil-nlp.ts`; aqui
 * garantimos que a analise de texto (VAK, metaprogramas, estado emocional)
 * e a elegibilidade da interacao seguem as mesmas regras nos dois lados.
 */
import { describe, expect, it } from 'vitest';
import {
  analisarMetaprogramas,
  analisarVAK,
  confiancaDosMetaprogramas,
  detectarEstadoEmocional,
  textoElegivel,
  TAMANHO_MINIMO_TEXTO,
} from '../../../supabase/functions/_shared/nlp/perfil-nlp';

const TEXTO_VISUAL =
  'Olha, eu visualizei o layout e a imagem ficou clara. Consigo enxergar o panorama, ' +
  'a perspectiva do brinde e o brilho do material. Quero ver o mockup e a cor final.';

const TEXTO_SUFICIENTE =
  'O cliente pediu para evitar atrasos, sair do problema atual e manter a estrutura. ' +
  'Ele prefere procedimentos definidos, passo a passo, com regras claras de aprovação.';

describe('perfil NLP - VAK', () => {
  it('detecta sistema visual predominante em texto com predicados visuais', () => {
    const resultado = analisarVAK(TEXTO_VISUAL);
    expect(resultado.dominantSystem).toBe('V');
    expect(resultado.visual.score).toBeGreaterThan(0);
    expect(resultado.visual.words.length).toBeGreaterThan(0);
  });

  it('distribui os scores em percentual e calcula confianca limitada a 100', () => {
    const resultado = analisarVAK(TEXTO_VISUAL);
    const soma = resultado.visual.score + resultado.auditory.score +
      resultado.kinesthetic.score + resultado.digital.score;
    expect(Math.round(soma)).toBe(100);
    expect(resultado.confidence).toBeGreaterThanOrEqual(0);
    expect(resultado.confidence).toBeLessThanOrEqual(100);
  });

  it('texto sem predicados nao elege sistema secundario', () => {
    const resultado = analisarVAK('abc def ghi');
    expect(resultado.secondarySystem).toBeNull();
  });
});

describe('perfil NLP - metaprogramas', () => {
  it('conta palavras-chave por eixo e preserva a palavra detectada', () => {
    const resultado = analisarMetaprogramas(TEXTO_SUFICIENTE);
    expect(resultado.scores.procedures).toBeGreaterThan(0);
    expect(resultado.detectedWords.procedures.length).toBe(resultado.scores.procedures);
  });

  it('confianca media dos seis eixos fica entre 0 e 95', () => {
    const resultado = analisarMetaprogramas(TEXTO_SUFICIENTE);
    const confianca = confiancaDosMetaprogramas(resultado.scores);
    expect(confianca).toBeGreaterThanOrEqual(0);
    expect(confianca).toBeLessThanOrEqual(95);
  });
});

describe('perfil NLP - estado emocional', () => {
  it('identifica estado a partir das palavras e devolve a palavra que disparou', () => {
    const resultado = detectarEstadoEmocional('Estou muito animado e empolgado com a proposta');
    expect(resultado.state).not.toBe('neutral');
    expect(resultado.confidence).toBeGreaterThan(0);
    expect(resultado.matchedWords.length).toBeGreaterThan(0);
  });

  it('texto neutro fica em neutral com confianca zero', () => {
    const resultado = detectarEstadoEmocional('segue o documento em anexo');
    expect(resultado.state).toBe('neutral');
    expect(resultado.confidence).toBe(0);
  });
});

describe('perfil NLP - elegibilidade da interacao', () => {
  it('aceita apenas tipos conversacionais', () => {
    expect(textoElegivel('whatsapp', TEXTO_SUFICIENTE, null)).toBe(true);
    expect(textoElegivel('note', TEXTO_SUFICIENTE, null)).toBe(false);
  });

  it('exige texto com o tamanho minimo, dando preferencia a transcricao', () => {
    expect(textoElegivel('call', 'curto', null)).toBe(false);
    expect(textoElegivel('call', null, TEXTO_SUFICIENTE)).toBe(true);
    expect(textoElegivel('call', TEXTO_SUFICIENTE.slice(0, TAMANHO_MINIMO_TEXTO - 1), null)).toBe(false);
  });
});
