/** Erro de validação de regra de negócio: a mensagem já está em português e pode ir direto ao usuário. */
export class ErroDeRegra extends Error {
  constructor(mensagem: string) {
    super(mensagem);
    this.name = 'ErroDeRegra';
  }
}

/**
 * Recusa quando o banco não devolveu nenhuma linha alterada: sem isso o RLS barra
 * em silêncio e a tela diz "salvo" sem ter salvo nada.
 */
export function exigirAlteracao<T>(
  linhas: T[] | null | undefined,
  mensagem = 'Nada foi alterado: você não tem permissão para isso ou o registro não existe mais.',
): T[] {
  if (!linhas || linhas.length === 0) throw new ErroDeRegra(mensagem);
  return linhas;
}
