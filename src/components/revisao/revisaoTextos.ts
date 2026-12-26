/** Nome legível dos tipos conhecidos da fila de revisão; tipo novo aparece como veio (snake_case → texto). */
const NOMES_TIPO: Record<string, string> = {
  lead_bitrix_vinculo: 'Lead do Bitrix',
  lead_bitrix_ia: 'Lead do Bitrix (IA)',
  empresa_conversa_whaticket: 'Empresa citada no WhaTicket',
  contato_whaticket_empresa: 'Contato do WhaTicket sem empresa',
  pa_nome_padrao: 'Nome de PA',
};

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
