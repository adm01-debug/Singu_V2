// ============================================
// UX MESSAGES - Mensagens Variadas e Empáticas
// ============================================

// Error Messages empáticas
export const errorMessages = {
  network: [
    "Ops! Problema de conexão. Verificando...",
    "Não conseguimos conectar. Tentando novamente...",
    "Falha na conexão. Vamos tentar mais uma vez?",
    "Conexão instável. Por favor, aguarde...",
  ],
  save: [
    "Não foi possível salvar. Tentando novamente...",
    "Erro ao salvar. Vamos tentar de novo?",
    "Ops! Falha ao salvar. Verificando...",
  ],
  load: [
    "Não conseguimos carregar os dados. Tentando...",
    "Erro ao buscar informações. Aguarde...",
    "Falha ao carregar. Vamos tentar novamente...",
  ],
  auth: [
    "Sessão expirada. Faça login novamente.",
    "Sua sessão terminou. Por favor, reconecte.",
    "Precisamos que você faça login novamente.",
  ],
  permission: [
    "Você não tem permissão para esta ação.",
    "Acesso negado a este recurso.",
    "Esta ação requer permissões adicionais.",
  ],
  validation: [
    "Alguns campos precisam de atenção.",
    "Por favor, verifique os dados informados.",
    "Há informações que precisam ser corrigidas.",
  ],
  generic: [
    "Algo deu errado. Estamos verificando...",
    "Ops! Um erro inesperado ocorreu.",
    "Encontramos um problema. Tentando resolver...",
    "Erro inesperado. Por favor, tente novamente.",
  ],
};

// Greeting Messages
export const greetingMessages = {
  morning: [
    "Bom dia",
    "Ótima manhã",
    "Bom dia, que tal um café",
  ],
  afternoon: [
    "Boa tarde",
    "Ótima tarde",
    "Boa tarde, como está indo",
  ],
  evening: [
    "Boa noite",
    "Boa noite, finalizando o dia",
  ],
};

// Helper functions
export function getRandomMessage<T>(messages: T[]): T {
  return messages[Math.floor(Math.random() * messages.length)];
}

export function getErrorMessage(type: keyof typeof errorMessages = 'generic'): string {
  const messages = errorMessages[type] || errorMessages.generic;
  return getRandomMessage(messages);
}

export function getGreeting(name?: string): string {
  const hour = new Date().getHours();
  let period: keyof typeof greetingMessages;
  
  if (hour < 12) {
    period = 'morning';
  } else if (hour < 18) {
    period = 'afternoon';
  } else {
    period = 'evening';
  }
  
  const greeting = getRandomMessage(greetingMessages[period]);
  return name ? `${greeting}, ${name}!` : `${greeting}!`;
}
