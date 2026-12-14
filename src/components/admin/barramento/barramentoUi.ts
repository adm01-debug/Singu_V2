/** Formatação e rótulos compartilhados pelo painel do barramento. */

export function fmtData(valor: string | null | undefined): string {
  if (!valor) return '—';
  const d = new Date(valor);
  if (Number.isNaN(d.getTime())) return '—';
  return d.toLocaleString('pt-BR', { dateStyle: 'short', timeStyle: 'short' });
}

/**
 * As RPCs sobem 42501 ('barramento: somente admin') e 22023 (regra de negócio).
 * O supabase-js entrega as duas como `message`; aqui a mensagem crua é a melhor
 * informação que o operador pode ter — ela já vem escrita em português pela função.
 */
export function mensagemDoErro(erro: unknown): string {
  if (erro instanceof Error && erro.message) return erro.message;
  if (typeof erro === 'string' && erro) return erro;
  return 'Falha ao falar com o banco.';
}

export const CLASSE_BADGE: Record<string, string> = {
  pendente: 'bg-amber-500/10 text-amber-600 border-amber-500/30',
  enviando: 'bg-sky-500/10 text-sky-600 border-sky-500/30',
  erro: 'bg-orange-500/10 text-orange-600 border-orange-500/30',
  entregue: 'bg-emerald-500/10 text-emerald-600 border-emerald-500/30',
  morto: 'bg-destructive/10 text-destructive border-destructive/30',
};
