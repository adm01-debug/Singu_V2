// Lexicos dos analisadores de PNL. Copia fiel dos dados do front
// (src/types/vak.ts, src/types/metaprograms.ts e src/data/nlpAdvancedData.ts), porque uma edge
// nao pode importar codigo de src/ em runtime (o bundler do deploy so inclui supabase/functions).
// O teste de contrato em contrato_test.ts compara estes objetos byte a byte com os do front:
// se o front mudar e esta copia nao, o CI quebra.

export type VAKType = 'V' | 'A' | 'K' | 'D';

export type EixoMetaprograma =
  | 'toward' | 'awayFrom'
  | 'internal' | 'external'
  | 'options' | 'procedures'
  | 'general' | 'specific'
  | 'proactive' | 'reactive'
  | 'sameness' | 'difference';

export type EmotionalState =
  | 'excited' | 'interested' | 'curious' | 'hopeful' | 'confident'
  | 'neutral' | 'thoughtful' | 'analytical'
  | 'hesitant' | 'skeptical' | 'frustrated' | 'anxious' | 'resistant';

export const VAK_PREDICATES: Record<VAKType, string[]> = {
  V: [
    // Verbos visuais
    'ver', 'olhar', 'observar', 'visualizar', 'imaginar', 'enxergar', 'assistir',
    'mostrar', 'revelar', 'ilustrar', 'focar', 'examinar', 'espiar', 'notar',
    'contemplar', 'aparecer', 'brilhar', 'colorir', 'desenhar', 'esclarecer',
    // Substantivos/adjetivos visuais
    'visão', 'imagem', 'perspectiva', 'ponto de vista', 'horizonte', 'panorama',
    'cena', 'quadro', 'figura', 'aspecto', 'aparência', 'forma', 'cor',
    'claro', 'escuro', 'brilhante', 'opaco', 'transparente', 'nítido', 'turvo',
    'colorido', 'vívido', 'obscuro', 'luminoso', 'ofuscante',
    // Expressões visuais
    'a olhos vistos', 'à primeira vista', 'ao que parece', 'bem claro',
    'dar uma olhada', 'ficar de olho', 'ponto cego', 'visão geral',
    'olho nu', 'saltar aos olhos', 'ver com bons olhos', 'luz no fim do túnel',
    'clarear', 'esclarecer', 'foco', 'imagem clara', 'perspectiva',
  ],
  A: [
    // Verbos auditivos
    'ouvir', 'escutar', 'falar', 'dizer', 'contar', 'narrar', 'soar',
    'ressoar', 'ecoar', 'gritar', 'sussurrar', 'murmurar', 'cantar',
    'proclamar', 'anunciar', 'expressar', 'articular', 'pronunciar',
    // Substantivos/adjetivos auditivos
    'som', 'ruído', 'barulho', 'silêncio', 'voz', 'tom', 'volume',
    'ritmo', 'melodia', 'harmonia', 'nota', 'eco', 'música', 'conversa',
    'alto', 'baixo', 'agudo', 'grave', 'sonoro', 'ruidoso', 'silencioso',
    'estridente', 'melódico', 'harmonioso', 'dissonante',
    // Expressões auditivas
    'dar ouvidos', 'fazer ouvidos moucos', 'música para os ouvidos',
    'em alto e bom som', 'palavra por palavra', 'dar voz', 'tomar a palavra',
    'sintonizar', 'estar na mesma frequência', 'ressoar', 'cair bem',
    'tocar um sino', 'chamou atenção',
  ],
  K: [
    // Verbos cinestésicos
    'sentir', 'tocar', 'pegar', 'segurar', 'abraçar', 'apertar', 'pressionar',
    'empurrar', 'puxar', 'mover', 'mexer', 'agitar', 'sacudir', 'vibrar',
    'acariciar', 'massagear', 'esfregar', 'aquecer', 'esfriar',
    // Substantivos/adjetivos cinestésicos
    'sensação', 'sentimento', 'emoção', 'toque', 'contato', 'textura',
    'peso', 'pressão', 'tensão', 'temperatura', 'calor', 'frio',
    'suave', 'áspero', 'liso', 'rugoso', 'macio', 'duro', 'firme', 'mole',
    'pesado', 'leve', 'quente', 'gelado', 'morno', 'confortável', 'tenso',
    'relaxado', 'agitado', 'calmo', 'intenso', 'sólido', 'concreto',
    // Expressões cinestésicas
    'ter a sensação', 'pegar o jeito', 'manter contato', 'entrar em contato',
    'segurar firme', 'pisar em ovos', 'pé no chão', 'mãos à obra',
    'de coração', 'na pele', 'de arrepiar', 'ficar tocado',
    'botar a mão na massa', 'sentir na pele', 'peso nas costas',
  ],
  D: [
    // Verbos digitais/analíticos
    'pensar', 'analisar', 'considerar', 'avaliar', 'calcular', 'computar',
    'processar', 'entender', 'compreender', 'saber', 'conhecer', 'aprender',
    'estudar', 'pesquisar', 'investigar', 'questionar', 'perguntar',
    'decidir', 'concluir', 'deduzir', 'inferir', 'raciocinar',
    // Substantivos/adjetivos digitais
    'lógica', 'razão', 'motivo', 'causa', 'efeito', 'resultado', 'consequência',
    'processo', 'sistema', 'método', 'estratégia', 'plano', 'objetivo',
    'meta', 'dado', 'fato', 'informação', 'conhecimento', 'teoria',
    'conceito', 'princípio', 'regra', 'lei', 'padrão', 'estatística',
    'lógico', 'racional', 'analítico', 'sistemático', 'metódico',
    'objetivo', 'subjetivo', 'específico', 'geral', 'preciso', 'exato',
    // Expressões digitais
    'faz sentido', 'pensando bem', 'analisando', 'considerando',
    'do ponto de vista lógico', 'em termos de', 'por assim dizer',
    'na prática', 'teoricamente', 'estatisticamente', 'objetivamente',
    'de acordo com', 'baseado em', 'segundo', 'conforme',
  ],
};

export const METAPROGRAM_KEYWORDS: Record<EixoMetaprograma, string[]> = {
  toward: [
    'alcançar', 'conquistar', 'obter', 'ganhar', 'realizar', 'conseguir',
    'atingir', 'chegar', 'crescer', 'melhorar', 'avançar', 'progredir',
    'sucesso', 'objetivo', 'meta', 'sonho', 'ambição', 'desejo',
    'oportunidade', 'possibilidade', 'potencial', 'vantagem', 'benefício',
    'quero', 'preciso ter', 'meu objetivo', 'busco', 'aspiro',
    'almejo', 'pretendo', 'planejo conquistar', 'vou alcançar'
  ],
  awayFrom: [
    'evitar', 'prevenir', 'eliminar', 'resolver', 'proteger', 'escapar',
    'fugir', 'livrar', 'sair de', 'não quero', 'problema', 'dor',
    'risco', 'perigo', 'ameaça', 'medo', 'preocupação', 'cuidado',
    'dificuldade', 'obstáculo', 'barreira', 'impedimento', 'não posso',
    'não dá', 'tenho que resolver', 'preciso acabar com', 'me livrar de',
    'não suporto', 'não aguento', 'chega de', 'basta de'
  ],
  internal: [
    'eu sei', 'eu sinto', 'na minha opinião', 'eu acho', 'eu decido',
    'minha experiência', 'meu feeling', 'minha intuição', 'eu percebo',
    'para mim', 'no meu entendimento', 'eu avalio', 'eu julgo',
    'meu critério', 'minha análise', 'eu determino', 'eu escolho',
    'já me convenci', 'tenho certeza', 'eu defino', 'eu prefiro',
    'minha visão', 'do meu ponto de vista', 'pessoalmente'
  ],
  external: [
    'o que você acha', 'os outros dizem', 'todo mundo', 'as pessoas',
    'pesquisas mostram', 'dados indicam', 'estatísticas', 'estudos',
    'especialistas', 'referências', 'depoimentos', 'feedback',
    'aprovação', 'reconhecimento', 'validação', 'opinião de',
    'recomendação', 'sugestão', 'o mercado', 'a empresa',
    'meu chefe', 'minha equipe', 'clientes dizem', 'concorrência'
  ],
  options: [
    'opções', 'alternativas', 'possibilidades', 'escolhas', 'variedade',
    'flexibilidade', 'liberdade', 'depende', 'pode ser', 'ou então',
    'outra forma', 'diferentes maneiras', 'vários caminhos', 'explorar',
    'experimentar', 'testar', 'ver o que funciona', 'adaptar',
    'modificar', 'personalizar', 'customizar', 'ajustar', 'variar',
    'diversificar', 'não me prenda', 'quero poder mudar'
  ],
  procedures: [
    'processo', 'passo a passo', 'metodologia', 'sistema', 'estrutura',
    'primeiro', 'depois', 'então', 'em seguida', 'por último',
    'etapa', 'fase', 'sequência', 'ordem', 'rotina', 'padrão',
    'procedimento', 'protocolo', 'regra', 'método', 'como funciona',
    'qual o caminho', 'me explica como', 'preciso de um guia',
    'passo por passo', 'na ordem certa', 'seguindo o processo'
  ],
  general: [
    'em geral', 'no geral', 'basicamente', 'resumindo', 'conceito',
    'visão geral', 'panorama', 'big picture', 'ideia principal',
    'essencialmente', 'fundamentalmente', 'grosso modo', 'de forma ampla',
    'o todo', 'como um todo', 'a grande ideia', 'o principal é',
    'não preciso de detalhes', 'só o essencial', 'me dá o resumo'
  ],
  specific: [
    'especificamente', 'detalhadamente', 'exatamente', 'precisamente',
    'qual exatamente', 'me explica em detalhes', 'passo a passo',
    'cada detalhe', 'minuciosamente', 'com precisão', 'números exatos',
    'quanto especificamente', 'como exatamente', 'onde especificamente',
    'quero entender cada parte', 'me dá os detalhes', 'seja específico',
    'por exemplo', 'como funciona cada', 'explica melhor isso'
  ],
  proactive: [
    'vamos fazer', 'vou começar', 'já comecei', 'vou em frente',
    'tomar iniciativa', 'agir agora', 'não espero', 'faço acontecer',
    'mãos à obra', 'bora', 'partiu', 'já era para ter feito',
    'não perco tempo', 'ação imediata', 'começo já', 'vou lá',
    'iniciativa', 'liderar', 'fazer primeiro', 'não fico parado'
  ],
  reactive: [
    'preciso pensar', 'vou analisar', 'deixa eu ver', 'preciso entender',
    'vou estudar', 'me dá um tempo', 'quando estiver pronto',
    'deixa eu processar', 'vou refletir', 'preciso de mais informações',
    'vou considerar', 'depois eu vejo', 'não tenho pressa',
    'vamos com calma', 'espera um pouco', 'quando for o momento',
    'primeiro preciso', 'antes de agir', 'vou avaliar com cuidado'
  ],
  sameness: [
    'igual', 'mesmo', 'similar', 'parecido', 'como antes',
    'continuar', 'manter', 'consistente', 'estável', 'familiar',
    'conhecido', 'tradicional', 'assim como', 'da mesma forma',
    'não muda', 'sempre foi assim', 'funciona igual', 'sem mudanças',
    'mantém o padrão', 'como sempre', 'do mesmo jeito', 'idêntico'
  ],
  difference: [
    'diferente', 'novo', 'inovador', 'mudança', 'revolucionário',
    'único', 'exclusivo', 'inédito', 'original', 'melhorado',
    'atualizado', 'moderno', 'nova versão', 'completamente diferente',
    'não é igual', 'ao contrário', 'diferencia', 'se destaca',
    'o que há de novo', 'novidade', 'inovação', 'nunca visto antes'
  ]
};

export const EMOTIONAL_STATE_KEYWORDS: Record<EmotionalState, string[]> = {
  excited: [
    'incrível', 'fantástico', 'adorei', 'perfeito', 'maravilhoso', 'excelente',
    'estou animado', 'não vejo a hora', 'empolgado', 'muito bom', 'sensacional',
    'isso é ótimo', 'amei', 'show', 'top', 'demais', 'espetacular'
  ],
  interested: [
    'me conte mais', 'interessante', 'gostaria de saber', 'pode explicar',
    'como funciona', 'quero entender', 'curioso', 'faz sentido', 'legal',
    'bacana', 'isso me interessa', 'quero ver', 'me mostra'
  ],
  curious: [
    'por que', 'como assim', 'o que significa', 'pode detalhar', 'e se',
    'na prática', 'exemplo', 'tipo o que', 'como seria', 'explica melhor'
  ],
  hopeful: [
    'espero que', 'tomara', 'seria bom', 'gostaria muito', 'torço para',
    'acredito que', 'tenho fé', 'vai dar certo', 'otimista', 'esperança'
  ],
  confident: [
    'tenho certeza', 'com certeza', 'sem dúvida', 'obviamente', 'claramente',
    'definitivamente', 'absolutamente', '100%', 'pode contar', 'garantido'
  ],
  neutral: [
    'ok', 'entendi', 'certo', 'tudo bem', 'compreendo', 'aham', 'sim',
    'pode ser', 'talvez', 'vamos ver', 'deixa eu pensar'
  ],
  thoughtful: [
    'preciso pensar', 'vou analisar', 'deixa eu refletir', 'interessante ponto',
    'boa pergunta', 'nunca tinha pensado', 'faz sentido mas', 'por um lado'
  ],
  analytical: [
    'quais os dados', 'estatísticas', 'números', 'comprovação', 'evidências',
    'estudos', 'pesquisa', 'comparativo', 'métricas', 'ROI', 'custo-benefício'
  ],
  hesitant: [
    'não sei', 'talvez', 'vou ver', 'preciso pensar', 'depois a gente vê',
    'deixa eu ver', 'não tenho certeza', 'pode ser', 'quem sabe', 'vamos ver'
  ],
  skeptical: [
    'será que', 'duvido', 'não acredito', 'parece bom demais', 'tem certeza',
    'como posso confiar', 'já ouvi isso antes', 'promessas', 'na teoria'
  ],
  frustrated: [
    'não funciona', 'problema', 'difícil', 'complicado', 'estou cansado',
    'não aguento mais', 'já tentei', 'não resolve', 'perda de tempo', 'chato'
  ],
  anxious: [
    'preocupado', 'medo', 'receio', 'risco', 'e se der errado', 'incerto',
    'inseguro', 'nervoso', 'tenso', 'pressionado', 'urgente', 'deadline'
  ],
  resistant: [
    'não preciso', 'não quero', 'não agora', 'não é para mim', 'não funciona',
    'já tenho', 'não muda nada', 'sempre foi assim', 'não vale a pena'
  ]
};
