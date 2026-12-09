/**
 * Regras puras (sem React, sem rede) da fatia "Notificações, favoritos e eventos".
 *
 * Cada função espelha o que o banco valida (CHECK constraints e assert_* das RPCs)
 * e acrescenta as regras que o banco NÃO valida, para falhar cedo e em português.
 *
 * RPCs cobertas: mark_all_notifications_read, mark_notification_read,
 * toggle_favorite, update_event_status, sync_conversation_status, log_whatsapp_sent.
 */

/** Erro de regra de negócio: a mensagem já está em português e é segura para o toast. */
export class ErroDeRegra extends Error {
  constructor(mensagem: string) {
    super(mensagem);
    this.name = 'ErroDeRegra';
  }
}

const UUID_RE = /^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$/i;

export function ehUuid(valor: string | null | undefined): valor is string {
  return typeof valor === 'string' && UUID_RE.test(valor);
}

function exigirUuid(valor: string | null | undefined, rotulo: string): string {
  if (!ehUuid(valor)) throw new ErroDeRegra(`${rotulo} inválido.`);
  return valor;
}

function ehObjeto(valor: unknown): valor is Record<string, unknown> {
  return typeof valor === 'object' && valor !== null && !Array.isArray(valor);
}

// ---------------------------------------------------------------------------
// Notificações (tabela notifications; RPCs mark_notification_read / mark_all_notifications_read)
// ---------------------------------------------------------------------------

/** CHECK notifications_type_check. */
export const TIPOS_NOTIFICACAO = ['info', 'warning', 'success', 'error', 'action_required'] as const;
export type TipoNotificacao = (typeof TIPOS_NOTIFICACAO)[number];

export const ROTULO_TIPO_NOTIFICACAO: Record<TipoNotificacao, string> = {
  info: 'Informação',
  warning: 'Atenção',
  success: 'Sucesso',
  error: 'Erro',
  action_required: 'Ação necessária',
};

export function rotuloTipoNotificacao(tipo: string | null | undefined): string {
  if (tipo && (TIPOS_NOTIFICACAO as readonly string[]).includes(tipo)) {
    return ROTULO_TIPO_NOTIFICACAO[tipo as TipoNotificacao];
  }
  return 'Informação';
}

export interface NotificacaoLinha {
  id: string;
  type: string;
  title: string;
  message: string | null;
  action_url: string | null;
  is_read: boolean | null;
  read_at: string | null;
  created_at: string | null;
}

export type FiltroNotificacao = 'todas' | 'nao_lidas';

export function contarNaoLidas(lista: readonly Pick<NotificacaoLinha, 'is_read'>[]): number {
  return lista.reduce((total, n) => (n.is_read ? total : total + 1), 0);
}

export function filtrarNotificacoes<T extends Pick<NotificacaoLinha, 'is_read'>>(
  lista: readonly T[],
  filtro: FiltroNotificacao,
): T[] {
  return filtro === 'nao_lidas' ? lista.filter((n) => !n.is_read) : [...lista];
}

/** O banco aceita p_user_id nulo (usa auth.uid()), mas o front sempre exige sessão. */
export function validarMarcarNotificacao(userId: string | null | undefined, notificacaoId: string) {
  return {
    userId: exigirUuid(userId, 'Usuário'),
    notificacaoId: exigirUuid(notificacaoId, 'Notificação'),
  };
}

export function validarMarcarTodas(userId: string | null | undefined, naoLidas: number): string {
  const id = exigirUuid(userId, 'Usuário');
  if (naoLidas <= 0) throw new ErroDeRegra('Não há notificações não lidas para marcar.');
  return id;
}

/** Só aceita link interno (começa com "/", sem "//"): nunca navega para domínio externo. */
export function linkInternoSeguro(url: string | null | undefined): string | null {
  if (!url) return null;
  const limpo = url.trim();
  if (!limpo.startsWith('/') || limpo.startsWith('//') || limpo.includes('\\')) return null;
  return limpo;
}

/** Resposta de mark_all_notifications_read: { success, marked_count }. */
export function lerResultadoMarcarTodas(retorno: unknown): number {
  if (!ehObjeto(retorno) || retorno.success !== true) {
    throw new ErroDeRegra('O servidor não confirmou a leitura das notificações.');
  }
  const total = retorno.marked_count;
  return typeof total === 'number' && Number.isFinite(total) && total >= 0 ? total : 0;
}

export function textoMarcadas(total: number): string {
  if (total === 0) return 'Nenhuma notificação estava pendente.';
  return total === 1 ? '1 notificação marcada como lida.' : `${total} notificações marcadas como lidas.`;
}

// ---------------------------------------------------------------------------
// Eventos de agenda (calendar_events; RPC update_event_status)
// ---------------------------------------------------------------------------

/** CHECK chk_calendar_events_status. */
export const STATUS_EVENTO = ['scheduled', 'confirmed', 'tentative', 'completed', 'cancelled'] as const;
export type StatusEvento = (typeof STATUS_EVENTO)[number];

export const ROTULO_STATUS_EVENTO: Record<StatusEvento, string> = {
  scheduled: 'Agendado',
  confirmed: 'Confirmado',
  tentative: 'Provisório',
  completed: 'Concluído',
  cancelled: 'Cancelado',
};

export function ehStatusEvento(valor: string | null | undefined): valor is StatusEvento {
  return typeof valor === 'string' && (STATUS_EVENTO as readonly string[]).includes(valor);
}

export function rotuloStatusEvento(status: string | null | undefined): string {
  return ehStatusEvento(status) ? ROTULO_STATUS_EVENTO[status] : 'Agendado';
}

/**
 * Regras do front (o banco só confere a lista e o dono do evento):
 * - não repete o status atual;
 * - evento cancelado só volta para agendado/confirmado/provisório (não "pula" para concluído);
 * - evento concluído não pode ser cancelado;
 * - não conclui evento que ainda não começou.
 */
export function validarMudancaStatusEvento(params: {
  eventoId: string;
  statusAtual: string | null | undefined;
  novoStatus: string;
  inicio: string | Date;
  agora?: Date;
}): { eventoId: string; novoStatus: StatusEvento } {
  const eventoId = exigirUuid(params.eventoId, 'Evento');
  if (!ehStatusEvento(params.novoStatus)) throw new ErroDeRegra('Status de evento inválido.');
  const atual: StatusEvento = ehStatusEvento(params.statusAtual) ? params.statusAtual : 'scheduled';
  if (params.novoStatus === atual) throw new ErroDeRegra('O evento já está com esse status.');
  if (atual === 'cancelled' && params.novoStatus === 'completed') {
    throw new ErroDeRegra('Um evento cancelado precisa ser reagendado antes de ser concluído.');
  }
  if (atual === 'completed' && params.novoStatus === 'cancelled') {
    throw new ErroDeRegra('Um evento concluído não pode ser cancelado.');
  }
  if (params.novoStatus === 'completed') {
    const inicio = params.inicio instanceof Date ? params.inicio : new Date(params.inicio);
    const agora = params.agora ?? new Date();
    if (Number.isNaN(inicio.getTime())) throw new ErroDeRegra('Data de início do evento inválida.');
    if (inicio.getTime() > agora.getTime()) {
      throw new ErroDeRegra('Não é possível concluir um evento que ainda não começou.');
    }
  }
  return { eventoId, novoStatus: params.novoStatus };
}

export function statusEventoExigeConfirmacao(novoStatus: string): boolean {
  return novoStatus === 'cancelled';
}

// ---------------------------------------------------------------------------
// Conversas (interactions; RPC sync_conversation_status)
// ---------------------------------------------------------------------------

/**
 * A RPC só altera interações em ('pendente','nao_lido','em_andamento'), e o CHECK
 * chk_interactions_status só aceita pendente/concluido/cancelado/agendado. Logo:
 * "pendente" seria uma troca sem efeito e os demais valores quebram no CHECK.
 */
export const STATUS_CONVERSA_DESTINO = ['concluido', 'cancelado', 'agendado'] as const;
export type StatusConversaDestino = (typeof STATUS_CONVERSA_DESTINO)[number];

export const ROTULO_STATUS_CONVERSA: Record<StatusConversaDestino, string> = {
  concluido: 'Concluído',
  cancelado: 'Cancelado',
  agendado: 'Agendado',
};

/** Canais com interações no banco (public.interactions.channel). */
export const CANAIS_CONVERSA = [
  'whatsapp',
  'email',
  'telefone',
  'presencial',
  'comercial',
  'redes_sociais',
  'sistema',
] as const;
export type CanalConversa = (typeof CANAIS_CONVERSA)[number];

export const ROTULO_CANAL_CONVERSA: Record<CanalConversa, string> = {
  whatsapp: 'WhatsApp',
  email: 'E-mail',
  telefone: 'Telefone',
  presencial: 'Presencial',
  comercial: 'Comercial',
  redes_sociais: 'Redes sociais',
  sistema: 'Sistema',
};

export function validarSincronizacaoConversa(params: {
  empresaId: string | null | undefined;
  novoStatus: string;
  canal: string;
}): { empresaId: string; novoStatus: StatusConversaDestino; canal: CanalConversa } {
  const empresaId = exigirUuid(params.empresaId, 'Empresa');
  if (!(STATUS_CONVERSA_DESTINO as readonly string[]).includes(params.novoStatus)) {
    throw new ErroDeRegra('Escolha um status de destino: concluído, cancelado ou agendado.');
  }
  if (!(CANAIS_CONVERSA as readonly string[]).includes(params.canal)) {
    throw new ErroDeRegra('Canal inválido.');
  }
  return {
    empresaId,
    novoStatus: params.novoStatus as StatusConversaDestino,
    canal: params.canal as CanalConversa,
  };
}

export function textoConversasAtualizadas(total: number): string {
  if (total <= 0) return 'Nenhuma conversa pendente neste canal.';
  return total === 1 ? '1 conversa atualizada.' : `${total} conversas atualizadas.`;
}

// ---------------------------------------------------------------------------
// Favoritos (favorites; RPC toggle_favorite)
// ---------------------------------------------------------------------------

/** O banco não restringe entity_type; o front só trabalha com estes dois (ver useFavoriteEntities). */
export const TIPOS_FAVORITO = ['company', 'contact'] as const;
export type TipoFavorito = (typeof TIPOS_FAVORITO)[number];

export function validarFavorito(
  tipo: string,
  entidadeId: string,
  userId: string | null | undefined,
): { tipo: TipoFavorito; entidadeId: string; userId: string } {
  if (!(TIPOS_FAVORITO as readonly string[]).includes(tipo)) {
    throw new ErroDeRegra('Só empresas e contatos podem ser favoritados.');
  }
  return {
    tipo: tipo as TipoFavorito,
    entidadeId: exigirUuid(entidadeId, 'Registro'),
    userId: exigirUuid(userId, 'Usuário'),
  };
}

/** Resposta de toggle_favorite: { action: 'added'|'removed', is_favorite }. */
export function lerResultadoFavorito(retorno: unknown): boolean {
  if (!ehObjeto(retorno) || typeof retorno.is_favorite !== 'boolean') {
    throw new ErroDeRegra('Resposta inesperada ao atualizar o favorito.');
  }
  return retorno.is_favorite;
}

// ---------------------------------------------------------------------------
// Registro de WhatsApp enviado (interactions; RPC log_whatsapp_sent)
// ---------------------------------------------------------------------------

export const LIMITE_MENSAGEM_WHATSAPP = 4000;

/** Mantém só dígitos. */
export function somenteDigitos(valor: string): string {
  return valor.replace(/\D+/g, '');
}

/** Telefone BR com DDD (10 ou 11 dígitos) e opcional DDI 55 (12 ou 13 dígitos). */
export function telefoneBrValido(valor: string): boolean {
  const d = somenteDigitos(valor);
  if (d.length === 10 || d.length === 11) return !d.startsWith('0');
  if (d.length === 12 || d.length === 13) return d.startsWith('55');
  return false;
}

export interface RegistroWhatsappEntrada {
  empresaId: string | null | undefined;
  contatoId?: string | null;
  telefone: string;
  mensagem: string;
  userId: string | null | undefined;
}

export interface RegistroWhatsappValidado {
  empresaId: string;
  contatoId: string | null;
  telefone: string;
  mensagem: string;
  userId: string;
}

/**
 * O banco aceita telefone e mensagem nulos (grava um texto genérico). O front exige
 * ambos: registro sem número ou sem texto não serve como histórico de relacionamento.
 */
export function validarRegistroWhatsapp(entrada: RegistroWhatsappEntrada): RegistroWhatsappValidado {
  const empresaId = exigirUuid(entrada.empresaId, 'Empresa');
  const userId = exigirUuid(entrada.userId, 'Usuário');
  let contatoId: string | null = null;
  if (entrada.contatoId) contatoId = exigirUuid(entrada.contatoId, 'Contato');
  const mensagem = entrada.mensagem.trim();
  if (!mensagem) throw new ErroDeRegra('Informe o texto da mensagem enviada.');
  if (mensagem.length > LIMITE_MENSAGEM_WHATSAPP) {
    throw new ErroDeRegra(`A mensagem pode ter no máximo ${LIMITE_MENSAGEM_WHATSAPP} caracteres.`);
  }
  if (!telefoneBrValido(entrada.telefone)) {
    throw new ErroDeRegra('Telefone inválido: use DDD + número (10 ou 11 dígitos), com ou sem 55.');
  }
  return { empresaId, contatoId, telefone: somenteDigitos(entrada.telefone), mensagem, userId };
}

/** Traduz erro do Supabase/Postgres (ex.: assert_* com 42501) em mensagem amigável. */
export function mensagemDeErro(erro: unknown, padrao: string): string {
  if (erro instanceof ErroDeRegra) return erro.message;
  if (ehObjeto(erro)) {
    if (erro.code === '42501') return 'Você não tem permissão para esta ação neste registro.';
    if (erro.code === '23514') return 'O valor informado não é aceito pelo sistema.';
  }
  return padrao;
}
