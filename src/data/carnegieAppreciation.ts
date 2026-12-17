// ==============================================
// APPRECIATION TRACKER - DATA
// "Give honest and sincere appreciation" - Dale Carnegie
// ==============================================

import { AppreciationType } from '@/types/carnegie';

// ============================================
// APPRECIATION TEMPLATES BY TYPE
// ============================================
export const APPRECIATION_TEMPLATES: Record<AppreciationType, {
  name: string;
  description: string;
  examples: string[];
  whenToUse: string[];
  impact: 'low' | 'medium' | 'high' | 'very_high';
}> = {
  sincere_compliment: {
    name: 'Elogio Sincero',
    description: 'Um elogio genuíno e específico sobre uma qualidade pessoal',
    examples: [
      'Admiro muito sua forma de pensar sobre esse assunto.',
      'Você tem uma energia contagiante que ilumina qualquer conversa.',
      'Sua inteligência emocional é realmente impressionante.',
      'Você tem um dom natural para se conectar com as pessoas.'
    ],
    whenToUse: [
      'Ao iniciar um relacionamento',
      'Quando percebe uma qualidade genuína',
      'Para fortalecer a conexão emocional'
    ],
    impact: 'high'
  },
  
  specific_recognition: {
    name: 'Reconhecimento Específico',
    description: 'Reconhecimento de uma ação ou comportamento específico',
    examples: [
      'A forma como você conduziu aquela reunião foi exemplar.',
      'Aquela sua ideia sobre [X] fez toda a diferença no projeto.',
      'Notei como você lidou com aquela situação difícil - foi muito profissional.',
      'A solução que você encontrou para [X] foi brilhante.'
    ],
    whenToUse: [
      'Após uma ação específica que você presenciou',
      'Quando quer reforçar um comportamento positivo',
      'Para mostrar que você presta atenção'
    ],
    impact: 'very_high'
  },
  
  effort_acknowledgment: {
    name: 'Reconhecimento de Esforço',
    description: 'Valorização do esforço, independente do resultado',
    examples: [
      'Sei o quanto você se dedicou a isso, e isso é admirável.',
      'O esforço que você colocou nisso não passou despercebido.',
      'Mesmo com todos os desafios, você continuou firme - isso é raro.',
      'Seu comprometimento com isso mostra muito sobre quem você é.'
    ],
    whenToUse: [
      'Quando alguém se esforçou muito, mesmo sem resultado perfeito',
      'Em situações desafiadoras',
      'Para motivar após um revés'
    ],
    impact: 'high'
  },
  
  character_praise: {
    name: 'Elogio de Caráter',
    description: 'Reconhecimento de traços de caráter e valores',
    examples: [
      'Sua integridade é algo que admiro profundamente.',
      'Você é uma das pessoas mais honestas que conheço.',
      'Sua lealdade às pessoas que você valoriza é inspiradora.',
      'A forma como você trata todos com respeito diz muito sobre você.'
    ],
    whenToUse: [
      'Após presenciar um ato de integridade',
      'Para fortalecer a relação de confiança',
      'Quando quer comunicar admiração profunda'
    ],
    impact: 'very_high'
  },
  
  achievement_celebration: {
    name: 'Celebração de Conquista',
    description: 'Reconhecimento de uma conquista ou marco alcançado',
    examples: [
      'Parabéns por essa conquista! Você realmente merece.',
      'Esse resultado é fruto do seu trabalho duro - celebre!',
      'Alcançar isso não é para qualquer um - você é excepcional.',
      'Essa vitória é sua, e que venham muitas outras!'
    ],
    whenToUse: [
      'Quando alguém atinge uma meta',
      'Em marcos importantes (promoção, fechamento, etc.)',
      'Para celebrar vitórias pequenas e grandes'
    ],
    impact: 'high'
  },
  
  growth_recognition: {
    name: 'Reconhecimento de Crescimento',
    description: 'Valorização da evolução e desenvolvimento pessoal',
    examples: [
      'Percebo o quanto você evoluiu nos últimos meses.',
      'A mudança em você é visível e inspiradora.',
      'Você realmente cresceu nessa área - é notável.',
      'De onde você começou até onde está agora... que jornada!'
    ],
    whenToUse: [
      'Quando percebe evolução ao longo do tempo',
      'Após alguém superar uma limitação',
      'Para motivar continuidade do desenvolvimento'
    ],
    impact: 'high'
  },
  
  contribution_thanks: {
    name: 'Agradecimento por Contribuição',
    description: 'Gratidão sincera por uma ajuda ou contribuição',
    examples: [
      'Muito obrigado por sua ajuda com [X] - fez toda diferença.',
      'Sua contribuição foi fundamental para o sucesso disso.',
      'Sem você, isso não teria sido possível. Obrigado de verdade.',
      'Agradeço não só pela ajuda, mas pela forma como você a ofereceu.'
    ],
    whenToUse: [
      'Após receber ajuda ou suporte',
      'Quando alguém contribuiu para seu sucesso',
      'Para fortalecer reciprocidade'
    ],
    impact: 'medium'
  },
  
  quality_admiration: {
    name: 'Admiração por Qualidade',
    description: 'Expressão de admiração por uma habilidade ou qualidade específica',
    examples: [
      'Sua habilidade de [X] é realmente admirável.',
      'Fico impressionado toda vez que vejo você fazer [X].',
      'Você tem uma capacidade única de [X] que poucos têm.',
      'Queria ter sua habilidade em [X] - é inspirador.'
    ],
    whenToUse: [
      'Quando presencia uma habilidade excepcional',
      'Para criar rapport através de admiração',
      'Ao identificar pontos fortes únicos'
    ],
    impact: 'medium'
  }
};
