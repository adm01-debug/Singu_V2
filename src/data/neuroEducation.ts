// ==============================================
// NEURO EDUCATION - texto educativo por conceito
// Usado pelos tooltips de neuromarketing.
// ==============================================

import { BrainSystem, PrimalStimulus, Neurochemical } from '@/types/neuromarketing';

export const BRAIN_EDUCATION: Record<BrainSystem, { science: string; salesTip: string }> = {
  reptilian: {
    science: 'O cérebro reptiliano (tronco cerebral) evoluiu há 500 milhões de anos. É responsável por decisões de sobrevivência e reage a ameaças em milissegundos.',
    salesTip: 'Para ativar: use urgência genuína, mostre perdas por inação, ofereça garantias de segurança.'
  },
  limbic: {
    science: 'O sistema límbico evoluiu há 150 milhões de anos. Processa emoções, memórias e é crucial para formação de confiança e conexões sociais.',
    salesTip: 'Para ativar: construa rapport primeiro, use storytelling, mostre valores compartilhados.'
  },
  neocortex: {
    science: 'O neocórtex é a parte mais recente do cérebro (2-3 milhões de anos). Responsável por pensamento abstrato, linguagem e análise lógica.',
    salesTip: 'Para ativar: forneça dados, comparações e tempo para análise. Nunca pressione.'
  }
};

export const STIMULUS_EDUCATION: Record<PrimalStimulus, { science: string; example: string }> = {
  self_centered: {
    science: 'O cérebro primitivo é fundamentalmente egocêntrico - evoluiu para garantir a sobrevivência individual.',
    example: 'Use "você" em vez de "nós". Fale sobre os problemas DELE, não sobre seu produto.'
  },
  contrast: {
    science: 'O cérebro detecta contrastes rapidamente porque mudanças no ambiente podem significar ameaças.',
    example: 'Mostre ANTES vs DEPOIS, COM vs SEM, PROBLEMA vs SOLUÇÃO.'
  },
  tangible: {
    science: 'O cérebro primitivo não entende conceitos abstratos - evoluiu para processar o mundo físico.',
    example: 'Use números específicos, prazos exatos, provas concretas e demonstrações.'
  },
  memorable: {
    science: 'Devido ao efeito de primazia e recência, lembramos melhor o início e o fim das experiências.',
    example: 'Capriche na abertura e no fechamento. O meio pode ser esquecido.'
  },
  visual: {
    science: '50% do cérebro é dedicado ao processamento visual. Imagens são processadas 60.000x mais rápido que texto.',
    example: 'Use imagens, gráficos, demonstrações visuais e metáforas visuais.'
  },
  emotional: {
    science: 'Decisões são tomadas emocionalmente e depois justificadas racionalmente. Emoção = Motion (movimento).',
    example: 'Conecte sua solução a uma emoção forte: alívio, orgulho, segurança, alegria.'
  }
};

export const CHEMICAL_EDUCATION: Record<Neurochemical, { function: string; trigger: string }> = {
  dopamine: {
    function: 'Neurotransmissor do prazer e recompensa. Cria antecipação e desejo.',
    trigger: 'Promessas de novidade, exclusividade, surpresas positivas, gamificação.'
  },
  oxytocin: {
    function: 'Hormônio da confiança e conexão. Fortalece laços sociais.',
    trigger: 'Contato visual, aperto de mão, histórias pessoais, vulnerabilidade.'
  },
  cortisol: {
    function: 'Hormônio do estresse. Aumenta foco e urgência para ação.',
    trigger: 'Escassez, prazo limitado, risco de perda, ameaças competitivas.'
  },
  serotonin: {
    function: 'Neurotransmissor do bem-estar e status. Gera confiança e calma.',
    trigger: 'Reconhecimento, status, exclusividade, pertencimento a grupo seleto.'
  },
  endorphin: {
    function: 'Analgésico natural. Gera prazer e reduz dor/desconforto.',
    trigger: 'Humor, risadas, alívio de dor, exercício, conquistas.'
  },
  adrenaline: {
    function: 'Hormônio de ação. Prepara para luta ou fuga.',
    trigger: 'Desafios, competição, urgência extrema, aventura.'
  }
};
