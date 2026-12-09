/** Regras do engajamento de e-mail registrado na interação (abertura e clique) — funções puras. */

export const LIMITE_LINK_CLIQUE = 500;

export interface EngajamentoEmail { abertoEm: string | null; clicadoEm: string | null; link: string | null }

const texto = (v: unknown): string | null => (typeof v === 'string' && v.trim() ? v : null);
const dataValida = (v: string | null): string | null => (v && !Number.isNaN(Date.parse(v)) ? v : null);

/** Lê abertura e clique do `metadata` da interação (gravados por track_email_open / track_email_click). */
export function lerEngajamento(metadata: unknown): EngajamentoEmail {
  const m = (metadata && typeof metadata === 'object' && !Array.isArray(metadata) ? metadata : {}) as Record<string, unknown>;
  return { abertoEm: dataValida(texto(m.email_opened_at)), clicadoEm: dataValida(texto(m.email_clicked_at)), link: texto(m.clicked_link) };
}

/** Link clicado: só https, sem espaços, até 500 caracteres. Devolve mensagem de erro ou null. */
export function validarLinkClique(link: string): string | null {
  const t = link.trim();
  if (!t) return 'Informe o link que o cliente clicou.';
  if (t.length > LIMITE_LINK_CLIQUE) return 'O link está longo demais.';
  if (/\s/.test(t)) return 'O link não pode ter espaços.';
  try {
    return new URL(t).protocol === 'https:' ? null : 'O link precisa começar com https://.';
  } catch {
    return 'O link precisa começar com https://.';
  }
}

export function resumoEngajamento(e: EngajamentoEmail): string {
  if (e.clicadoEm) return 'Cliente clicou em um link';
  if (e.abertoEm) return 'Cliente abriu o e-mail';
  return 'Sem engajamento registrado';
}
