/** Regras das rotinas manuais de WhatsApp e automações (sistema-admin) — funções puras. */

export const STATUS_WHATSAPP = {
  pending: 'Pendente', sent: 'Enviada', delivered: 'Entregue', read: 'Lida', played: 'Reproduzida', failed: 'Falhou',
} as const;
export type StatusWhatsapp = keyof typeof STATUS_WHATSAPP;
export const ehStatusWhatsapp = (v: string): v is StatusWhatsapp => Object.prototype.hasOwnProperty.call(STATUS_WHATSAPP, v);

export const ENTIDADES_AUTOMACAO = { company: 'Empresa', contact: 'Contato', deal: 'Negócio', interaction: 'Interação' } as const;
export type EntidadeAutomacao = keyof typeof ENTIDADES_AUTOMACAO;
export const ehEntidadeAutomacao = (v: string): v is EntidadeAutomacao => Object.prototype.hasOwnProperty.call(ENTIDADES_AUTOMACAO, v);

const UUID = /^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$/i;

export function validarIdWhatsapp(id: string): string | null {
  const t = id.trim();
  if (t.length < 3) return 'Informe o identificador da mensagem no WhatsApp (ao menos 3 caracteres).';
  return t.length > 200 ? 'O identificador pode ter no máximo 200 caracteres.' : null;
}

export function validarExecucaoAutomacao(regraId: string, entidadeId: string): string | null {
  if (!UUID.test(regraId.trim())) return 'Escolha a regra de automação.';
  return UUID.test(entidadeId.trim()) ? null : 'Informe o identificador (UUID) do registro.';
}

/** A função devolve true quando achou a mensagem; false quando nenhum registro tem aquele identificador. */
export function resumoStatusWhatsapp(resultado: unknown, status: StatusWhatsapp): string {
  return resultado === true
    ? `Mensagem marcada como "${STATUS_WHATSAPP[status]}".`
    : 'Nenhuma mensagem encontrada com esse identificador.';
}

/** A função devolve {success, error?, rule_name?, execution_id?}. */
export function resumoExecucaoAutomacao(resultado: unknown): { ok: boolean; texto: string } {
  const r = resultado && typeof resultado === 'object' ? (resultado as Record<string, unknown>) : {};
  if (r.success === true) {
    const nome = typeof r.rule_name === 'string' ? ` "${r.rule_name}"` : '';
    return { ok: true, texto: `Execução da regra${nome} registrada.` };
  }
  return { ok: false, texto: typeof r.error === 'string' ? r.error : 'A execução não foi registrada.' };
}

export const PALAVRA_ANONIMIZAR = 'ANONIMIZAR';

export function confirmouAnonimizacao(digitado: string): boolean {
  return digitado.trim().toUpperCase() === PALAVRA_ANONIMIZAR;
}

export function validarAnonimizacao(empresaId: string, motivo: string, digitado: string): string | null {
  if (!UUID.test(empresaId.trim())) return 'Escolha a empresa.';
  const m = motivo.trim();
  if (m.length < 5) return 'Informe o motivo (ao menos 5 caracteres).';
  if (m.length > 200) return 'O motivo pode ter no máximo 200 caracteres.';
  return confirmouAnonimizacao(digitado) ? null : `Digite ${PALAVRA_ANONIMIZAR} para confirmar.`;
}

export function validarEmpresaLgpd(empresaId: string): string | null {
  return UUID.test(empresaId.trim()) ? null : 'Escolha a empresa.';
}

/** Nome do arquivo da portabilidade LGPD (sem dados pessoais no nome). */
export function nomeArquivoLgpd(empresaId: string, hoje: Date): string {
  return `lgpd-empresa-${empresaId.slice(0, 8)}-${hoje.toISOString().slice(0, 10)}.json`;
}
