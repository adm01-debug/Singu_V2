/** Erro de validação de regra de negócio: a mensagem já está em português e pode ir direto ao usuário. */
export class ErroDeRegra extends Error {
  constructor(mensagem: string) {
    super(mensagem);
    this.name = 'ErroDeRegra';
  }
}

/** O banco aceita a alteração de uma linha que a pessoa não pode mudar, mas não muda nenhuma: aqui isso vira erro, e não sucesso. */
export function exigirAlteracao(linhas: unknown[] | null, mensagem = 'Só quem criou, ou a gestão, pode alterar.'): void {
  if (!linhas?.length) throw new ErroDeRegra(mensagem);
}
