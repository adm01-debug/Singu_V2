// ==============================================
// Analise de perfil NLP: VAK, metaprogramas e estado emocional.
// Fonte unica: usada pelo front (hooks) e pela edge `nlp-analyzer`.
// Antes vivia apenas dentro dos hooks, o que impedia analisar
// interacoes importadas (WhatsApp, chamadas) sem abrir a tela.
// ==============================================

import { VAK_PREDICATES, type VAKAnalysisResult, type VAKType } from "../../../../src/types/vak.ts";
import {
  METAPROGRAM_KEYWORDS,
  type MetaprogramAnalysisResult,
  type MetaprogramScores,
} from "../../../../src/types/metaprograms.ts";
import { EMOTIONAL_STATE_KEYWORDS } from "../../../../src/data/nlpAdvancedData.ts";
import type { EmotionalState } from "../../../../src/types/nlp-advanced.ts";

// Texto curto nao gera sinal suficiente: menos de 100 caracteres fica de fora.
export const TAMANHO_MINIMO_TEXTO = 100;

// Apenas tipos de interacao com texto conversacional.
export const TIPOS_ANALISAVEIS: readonly string[] = ["call", "meeting", "whatsapp", "email"];

export function textoElegivel(
  tipo: string,
  content: string | null,
  transcription: string | null,
): boolean {
  if (!TIPOS_ANALISAVEIS.includes(tipo)) return false;
  const texto = transcription || content || "";
  return texto.length >= TAMANHO_MINIMO_TEXTO;
}

export function normalizarTexto(texto: string): string {
  return texto
    .toLowerCase()
    .normalize("NFD")
    .replace(/[\u0300-\u036f]/g, "")
    .replace(/[^\w\s]/g, " ")
    .replace(/\s+/g, " ")
    .trim();
}

const PREDICADOS_NORMALIZADOS: Record<VAKType, string[]> = {
  V: VAK_PREDICATES.V.map(normalizarTexto),
  A: VAK_PREDICATES.A.map(normalizarTexto),
  K: VAK_PREDICATES.K.map(normalizarTexto),
  D: VAK_PREDICATES.D.map(normalizarTexto),
};

export function analisarVAK(texto: string): VAKAnalysisResult {
  const palavras = normalizarTexto(texto).split(" ");
  const contagem: Record<VAKType, { count: number; words: string[] }> = {
    V: { count: 0, words: [] },
    A: { count: 0, words: [] },
    K: { count: 0, words: [] },
    D: { count: 0, words: [] },
  };

  palavras.forEach((palavra) => {
    if (palavra.length < 3) return;
    (Object.keys(PREDICADOS_NORMALIZADOS) as VAKType[]).forEach((tipo) => {
      const predicados = PREDICADOS_NORMALIZADOS[tipo];
      const casou = predicados.find(
        (pred) => pred === palavra || (pred.length > 4 && palavra.length > 4 && palavra.startsWith(pred.slice(0, -2))),
      );
      if (casou) {
        contagem[tipo].count++;
        if (!contagem[tipo].words.includes(palavra)) contagem[tipo].words.push(palavra);
      }
    });
  });

  const total = contagem.V.count + contagem.A.count + contagem.K.count + contagem.D.count;
  const scores = {
    visual: total > 0 ? (contagem.V.count / total) * 100 : 0,
    auditory: total > 0 ? (contagem.A.count / total) * 100 : 0,
    kinesthetic: total > 0 ? (contagem.K.count / total) * 100 : 0,
    digital: total > 0 ? (contagem.D.count / total) * 100 : 0,
  };

  const ordenados = (Object.keys(scores) as Array<keyof typeof scores>).sort((a, b) => scores[b] - scores[a]);
  const mapa: Record<string, VAKType> = { visual: "V", auditory: "A", kinesthetic: "K", digital: "D" };
  const dominante = mapa[ordenados[0]];
  const secundario = scores[ordenados[1]] > 20 ? mapa[ordenados[1]] : null;

  return {
    visual: { score: scores.visual, words: contagem.V.words },
    auditory: { score: scores.auditory, words: contagem.A.words },
    kinesthetic: { score: scores.kinesthetic, words: contagem.K.words },
    digital: { score: scores.digital, words: contagem.D.words },
    dominantSystem: dominante,
    secondarySystem: secundario,
    confidence: Math.round(
      Math.min(100, Math.max(0, total * 5 + (scores[ordenados[0]] - scores[ordenados[1]]) * 2)),
    ),
  };
}

export type EixoMetaprograma = keyof MetaprogramScores;

export function analisarMetaprogramas(texto: string): MetaprogramAnalysisResult {
  const minusculo = texto.toLowerCase();
  const resultado: MetaprogramAnalysisResult = {
    scores: {
      toward: 0, awayFrom: 0, internal: 0, external: 0,
      options: 0, procedures: 0, general: 0, specific: 0,
      proactive: 0, reactive: 0, sameness: 0, difference: 0,
    },
    detectedWords: {
      toward: [], awayFrom: [], internal: [], external: [],
      options: [], procedures: [], general: [], specific: [],
      proactive: [], reactive: [], sameness: [], difference: [],
    },
  };

  (Object.keys(METAPROGRAM_KEYWORDS) as EixoMetaprograma[]).forEach((eixo) => {
    METAPROGRAM_KEYWORDS[eixo].forEach((palavraChave) => {
      if (minusculo.includes(palavraChave.toLowerCase())) {
        resultado.scores[eixo]++;
        if (!resultado.detectedWords[eixo].includes(palavraChave)) {
          resultado.detectedWords[eixo].push(palavraChave);
        }
      }
    });
  });

  return resultado;
}

export function direcaoEConfianca(
  score1: number,
  score2: number,
): { direction: "first" | "second" | "balanced"; confidence: number } {
  const total = score1 + score2;
  if (total === 0) return { direction: "balanced", confidence: 0 };
  const ratio = Math.abs(score1 - score2) / total;
  const confidence = Math.round(ratio * 100);
  if (ratio < 0.2) return { direction: "balanced", confidence: 50 };
  return { direction: score1 > score2 ? "first" : "second", confidence: Math.min(95, 50 + confidence) };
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

export interface EstadoEmocionalDetectado {
  state: EmotionalState;
  confidence: number;
  matchedWords: string[];
}

export function detectarEstadoEmocional(texto: string): EstadoEmocionalDetectado {
  const minusculo = texto.toLowerCase();
  const pontuacao = (Object.keys(EMOTIONAL_STATE_KEYWORDS) as EmotionalState[]).reduce(
    (acc, estado) => {
      acc[estado] = { score: 0, words: [] as string[] };
      return acc;
    },
    {} as Record<EmotionalState, { score: number; words: string[] }>,
  );

  (Object.entries(EMOTIONAL_STATE_KEYWORDS) as [EmotionalState, string[]][]).forEach(([estado, palavras]) => {
    palavras.forEach((palavra) => {
      if (minusculo.includes(palavra.toLowerCase())) {
        pontuacao[estado].score += 1;
        pontuacao[estado].words.push(palavra);
      }
    });
  });

  let maiorScore = 0;
  let estadoDominante: EmotionalState = "neutral";
  let palavrasCasadas: string[] = [];

  (Object.entries(pontuacao) as [EmotionalState, { score: number; words: string[] }][]).forEach(([estado, dados]) => {
    if (dados.score > maiorScore) {
      maiorScore = dados.score;
      estadoDominante = estado;
      palavrasCasadas = dados.words;
    }
  });

  return { state: estadoDominante, confidence: Math.min(100, maiorScore * 25), matchedWords: palavrasCasadas };
}
