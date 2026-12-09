/** Regras da chave geral do rodízio (RODIZIO_LIBERADO) — funções puras. */

export interface RespostaLiberado { status?: unknown; code?: unknown; message?: unknown; liberado?: unknown; trava_atual?: unknown }
export interface ResultadoLiberado { liberado: boolean; trava: string | null }

/** Lê o texto da configuração: só 'true' liga; ausência conta como desligado (igual ao banco). */
export function lerLiberado(valor: string | null | undefined): boolean {
  return (valor ?? '').trim().toLowerCase() === 'true';
}

/** Interpreta o jsonb devolvido por rodizio_definir_liberado; erro de regra vira mensagem em português. */
export function interpretarRespostaLiberado(resposta: unknown): ResultadoLiberado {
  const r = (resposta && typeof resposta === 'object' ? resposta : {}) as RespostaLiberado;
  if (r.status === 'success' && typeof r.liberado === 'boolean') {
    return { liberado: r.liberado, trava: typeof r.trava_atual === 'string' && r.trava_atual ? r.trava_atual : null };
  }
  if (r.code === 'SEM_PERMISSAO') throw new Error('Só administrador ou gestor liga ou desliga o rodízio automático.');
  if (r.code === 'PARAMETRO_INVALIDO') throw new Error('Valor inválido para a chave do rodízio.');
  throw new Error(typeof r.message === 'string' && r.message ? r.message : 'Resposta inesperada do banco. Tente de novo.');
}

export function textoConfirmacaoLiberado(ligar: boolean): string {
  return ligar
    ? 'Ligar o rodízio automático: as próximas rodadas passam a redistribuir clientes entre SDRs e closers sozinhas.'
    : 'Desligar o rodízio automático: nenhuma rodada automática roda até você ligar de novo. Ações manuais continuam valendo.';
}
