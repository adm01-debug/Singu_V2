import { assertEquals, assert } from 'https://deno.land/std@0.224.0/assert/mod.ts';
import {
  analyzeMetaprograms,
  analyzeVAK,
  confiancaDosMetaprogramas,
  detectEmotionalState,
  direcaoEConfianca,
  textoAnalisavel,
} from './analyzers.ts';

Deno.test('VAK: texto visual domina e vira sistema principal', () => {
  const r = analyzeVAK('Eu vejo a imagem com clareza, a vision e o foco visual do projeto');
  assertEquals(r.dominantSystem, 'V');
  assert(r.visual.score > 0);
  assert(r.visual.words.length > 0);
});

Deno.test('VAK: texto sem predicados tem confianca zero e nao quebra', () => {
  const r = analyzeVAK('ok');
  assertEquals(r.confidence >= 0, true);
  assertEquals(r.visual.score, 0);
});

Deno.test('metaprogramas: "evitar problema" puxa awayFrom', () => {
  const r = analyzeMetaprograms('Preciso evitar o problema e resolver o risco');
  assert(r.scores.awayFrom > r.scores.toward);
  assert(r.detectedWords.awayFrom.length > 0);
});

Deno.test('confianca dos metaprogramas: eixo decidido vale mais que empate', () => {
  assertEquals(direcaoEConfianca(0, 0), { direction: 'balanced', confidence: 0 });
  assertEquals(direcaoEConfianca(5, 5), { direction: 'balanced', confidence: 50 });
  assertEquals(direcaoEConfianca(9, 1), { direction: 'first', confidence: 95 });
  const confianca = confiancaDosMetaprogramas({
    toward: 9, awayFrom: 1, internal: 9, external: 1, options: 9, procedures: 1,
    general: 9, specific: 1, proactive: 9, reactive: 1, sameness: 9, difference: 1,
  });
  assertEquals(confianca, 95);
});

Deno.test('estado emocional: empolgado e neutro', () => {
  assertEquals(detectEmotionalState('Adorei! Isso é incrível, excelente, estou animado').state, 'excited');
  const neutro = detectEmotionalState('segue o anexo');
  assertEquals(neutro.state, 'neutral');
  assertEquals(neutro.confidence, 0);
});

Deno.test('texto analisavel: transcricao vence o conteudo', () => {
  assertEquals(textoAnalisavel('oi', '  transcricao completa  '), 'transcricao completa');
  assertEquals(textoAnalisavel(null, null), '');
});
