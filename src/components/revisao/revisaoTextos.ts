/** Nome legível dos tipos conhecidos da fila de revisão; tipo novo aparece como veio (snake_case → texto). */
const NOMES_TIPO: Record<string, string> = {
  lead_bitrix_vinculo: 'Lead do Bitrix',
  lead_bitrix_ia: 'Lead do Bitrix (IA)',
  empresa_conversa_whaticket: 'Empresa citada no WhaTicket',
  contato_whaticket_empresa: 'Contato do WhaTicket sem empresa',
  pa_nome_padrao: 'Nome de PA',
  cnpj_repetido: 'CNPJ repetido',
  empresa_sem_cnpj_repetida: 'Sem CNPJ, parece repetida',
  cadastro_empresa: 'Pedido de cadastro',
};

/** Tipos em que aprovar já muda o cadastro (migrations 20261231210500 e 20270101100000); nos demais, só registra a decisão. */
const AVISO_AO_APROVAR: Record<string, string> = {
  cnpj_repetido: 'Aprovar arquiva a repetida e leva contatos e conversas para a que fica. Recusar exige o motivo.',
  empresa_sem_cnpj_repetida: 'Aprovar arquiva a sem CNPJ e leva contatos e conversas para a que tem CNPJ. Recusar exige o motivo.',
  cadastro_empresa: 'Aprovar cria a empresa na hora. Recusar exige o motivo. Quem pediu é avisado nos dois casos.',
};

export function avisoAoAprovar(tipo: string): string | null {
  return AVISO_AO_APROVAR[tipo] ?? null;
}

export function nomeDoTipo(tipo: string): string {
  if (NOMES_TIPO[tipo]) return NOMES_TIPO[tipo];
  const texto = tipo.replace(/_/g, ' ');
  return texto.charAt(0).toUpperCase() + texto.slice(1);
}

/** Texto curto de um valor do payload (lista vira "a, b"; objeto vira JSON); vazio quando não há o que mostrar. */
export function textoDoValor(valor: unknown): string {
  if (valor === null || valor === undefined) return '';
  if (typeof valor === 'string') return valor.trim();
  if (typeof valor === 'number' || typeof valor === 'boolean') return String(valor);
  if (Array.isArray(valor)) return valor.map(textoDoValor).filter(Boolean).join(', ');
  const json = JSON.stringify(valor);
  return json === '{}' ? '' : json.length > 300 ? `${json.slice(0, 297)}...` : json;
}
