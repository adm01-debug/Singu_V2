/** Erro de validação de regra de negócio: a mensagem já está em português e pode ir direto ao usuário. */
export class ErroDeRegra extends Error {
  constructor(mensagem: string) {
    super(mensagem);
    this.name = 'ErroDeRegra';
  }
}
