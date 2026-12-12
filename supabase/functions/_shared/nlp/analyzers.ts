import {
  EMOTIONAL_STATE_KEYWORDS,
  type EixoMetaprograma,
  METAPROGRAM_KEYWORDS,
  type EmotionalState,
  VAK_PREDICATES,
  type VAKType,
} from './lexicons.ts';

/**
 * Analisadores de PNL (VAK, metaprogramas e estado emocional).
 *
 * Mesma conta que o front fazia em src/hooks/useVAKAnalysis.ts,
 * src/hooks/useMetaprogramAnalysis.ts e src/hooks/useEmotionalStates.ts — a diferenca e que aqui
 * rodam no servidor, para o import de WhatsApp e o cron analisarem o historico inteiro (antes as
 * tabelas vak_analysis_history, metaprogram_analysis e emotional_states_history ficavam vazias
 * porque so a criacao manual de interacao, no navegador, disparava a analise).
 */

const normalizar = (texto: string): string =>
  texto.toLowerCase().normalize('NFD').replace(/[\u0300-\u036f]/g, '')
    .replace(/[^\w\s]/g, ' ').replace(/\s+/g, ' ').trim();

export interface VAKAnalysis {
  visual: { score: number; words: string[] };
  auditory: { score: number; words: string[] };
  kinesthetic: { score: number; words: string[] };
  digital: { score: number; words: string[] };
  dominantSystem: VAKType;
  secondarySystem: VAKType | null;
  confidence: number;
}

export function analyzeVAK(texto: string): VAKAnalysis {
  const palavras = normalizar(texto).split(' ');
  const achados: Record<VAKType, { count: number; words: string[] }> = {
    V: { count: 0, words: [] }, A: { count: 0, words: [] },
    K: { count: 0, words: [] }, D: { count: 0, words: [] },
  };
  for (const palavra of palavras) {
    if (palavra.length < 3) continue;
    for (const tipo of Object.keys(VAK_PREDICATES) as VAKType[]) {
      const predicados = VAK_PREDICATES[tipo].map(p => normalizar(p));
      const achado = predicados.find(pred =>
        pred === palavra || (pred.length > 4 && palavra.length > 4 && palavra.startsWith(pred.slice(0, -2)))
      );
      if (achado) {
        achados[tipo].count++;
        if (!achados[tipo].words.includes(palavra)) achados[tipo].words.push(palavra);
      }
    }
  }

  const total = achados.V.count + achados.A.count + achados.K.count + achados.D.count;
  const scores = {
    visual: total > 0 ? (achados.V.count / total) * 100 : 0,
    auditory: total > 0 ? (achados.A.count / total) * 100 : 0,
    kinesthetic: total > 0 ? (achados.K.count / total) * 100 : 0,
    digital: total > 0 ? (achados.D.count / total) * 100 : 0,
  };
  const ordenado = (Object.keys(scores) as Array<keyof typeof scores>).sort((a, b) => scores[b] - scores[a]);
  const mapa: Record<string, VAKType> = { visual: 'V', auditory: 'A', kinesthetic: 'K', digital: 'D' };
  return {
    visual: { score: scores.visual, words: achados.V.words },
    auditory: { score: scores.auditory, words: achados.A.words },
    kinesthetic: { score: scores.kinesthetic, words: achados.K.words },
    digital: { score: scores.digital, words: achados.D.words },
    dominantSystem: mapa[ordenado[0]],
    secondarySystem: scores[ordenado[1]] > 20 ? mapa[ordenado[1]] : null,
    confidence: Math.round(Math.min(100, Math.max(0,
      (total * 5) + ((scores[ordenado[0]] - scores[ordenado[1]]) * 2)))),
  };
}

export type MetaprogramScores = Record<EixoMetaprograma, number>;
export type MetaprogramPalavras = Record<EixoMetaprograma, string[]>;

export interface MetaprogramAnalysis {
  scores: MetaprogramScores;
  detectedWords: MetaprogramPalavras;
}

export function analyzeMetaprograms(texto: string): MetaprogramAnalysis {
  const lower = texto.toLowerCase();
  const scores: MetaprogramScores = {
    toward: 0, awayFrom: 0, internal: 0, external: 0, options: 0, procedures: 0,
    general: 0, specific: 0, proactive: 0, reactive: 0, sameness: 0, difference: 0,
  };
  const detectedWords: MetaprogramPalavras = {
    toward: [], awayFrom: [], internal: [], external: [], options: [], procedures: [],
    general: [], specific: [], proactive: [], reactive: [], sameness: [], difference: [],
  };
  for (const eixo of Object.keys(METAPROGRAM_KEYWORDS) as EixoMetaprograma[]) {
    for (const palavra of METAPROGRAM_KEYWORDS[eixo]) {
      if (lower.includes(palavra.toLowerCase())) {
        scores[eixo]++;
        if (!detectedWords[eixo].includes(palavra)) detectedWords[eixo].push(palavra);
      }
    }
  }
  return { scores, detectedWords };
}

/** Direcao e confianca de um eixo; empate tecnico (margem < 20%) fica em 50. */
export function direcaoEConfianca(score1: number, score2: number): {
  direction: 'first' | 'second' | 'balanced';
  confidence: number;
} {
  const total = score1 + score2;
  if (total === 0) return { direction: 'balanced', confidence: 0 };
  const razao = Math.abs(score1 - score2) / total;
  const confianca = Math.round(razao * 100);
  if (razao < 0.2) return { direction: 'balanced', confidence: 50 };
  return { direction: score1 > score2 ? 'first' : 'second', confidence: Math.min(95, 50 + confianca) };
}

export function confiancaDosMetaprogramas(scores: MetaprogramScores): number {
  const eixos = [
    direcaoEConfianca(scores.toward, scores.awayFrom),
    direcaoEConfianca(scores.internal, scores.external),
    direcaoEConfianca(scores.options, scores.procedures),
    direcaoEConfianca(scores.general, scores.specific),
    direcaoEConfianca(scores.proactive, scores.reactive),
    direcaoEConfianca(scores.sameness, scores.difference),
  ];
  return Math.round(eixos.reduce((soma, eixo) => soma + eixo.confidence, 0) / eixos.length);
}

export interface EmotionalAnalysis {
  state: EmotionalState;
  confidence: number;
  matchedWords: string[];
}

export function detectEmotionalState(texto: string): EmotionalAnalysis {
  const lower = texto.toLowerCase();
  let maxScore = 0;
  let estado: EmotionalState = 'neutral';
  let palavras: string[] = [];
  for (const [chave, palavrasChave] of Object.entries(EMOTIONAL_STATE_KEYWORDS) as [EmotionalState, string[]][]) {
    const achadas = palavrasChave.filter(p => lower.includes(p.toLowerCase()));
    if (achadas.length > maxScore) {
      maxScore = achadas.length;
      estado = chave;
      palavras = achadas;
    }
  }
  return { state: estado, confidence: Math.min(100, maxScore * 25), matchedWords: palavras };
}

/** Texto que vale analisar: transcricao tem prioridade sobre o conteudo digitado. */
export function textoAnalisavel(
  conteudo: string | null | undefined,
  transcricao: string | null | undefined,
): string {
  return (transcricao || conteudo || '').trim();
}
