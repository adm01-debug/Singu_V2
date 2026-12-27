/** Nome legível dos tipos conhecidos da fila de revisão; tipo novo aparece como veio (snake_case → texto). */
const NOMES_TIPO: Record<string, string> = {
  lead_bitrix_vinculo: 'Lead do Bitrix',
  lead_bitrix_ia: 'Lead do Bitrix (IA)',
  empresa_conversa_whaticket: 'Empresa citada no WhaTicket',
  contato_whaticket_empresa: 'Contato do WhaTicket sem empresa',
  pa_nome_padrao: 'Nome de PA',
  cnpj_repetido: 'CNPJ repetido',
  empresa_sem_cnpj_repetida: 'Sem CNPJ, parece repetida',
};

/** Tipos em que aprovar já muda o cadastro (migration 20261231210500; os leads estão no próprio cartão); nos demais, só registra a decisão. */
const AVISO_AO_APROVAR: Record<string, string> = {
  cnpj_repetido: 'Aprovar arquiva a repetida e leva contatos e conversas para a que fica. Recusar exige o motivo.',
  empresa_sem_cnpj_repetida: 'Aprovar arquiva a sem CNPJ e leva contatos e conversas para a que tem CNPJ. Recusar exige o motivo.',
};

export function avisoAoAprovar(tipo: string): string | null {
  return AVISO_AO_APROVAR[tipo] ?? null;
}

const PROVEDOR = /^(gmail|googlemail|hotmail|outlook|live|msn|yahoo|ymail|uol|bol|terra|ig|icloud|me)\./;
const semAcento = (t: string) => t.normalize('NFD').replace(/[\u0300-\u036f]/g, '').toLowerCase();

/** O nome do lead é o do próprio site do remetente ("Serasa" de novidades.serasa.com.br): pode ser divulgação, não uma pessoa. */
export function pareceDivulgacao(nome: unknown, emails: unknown): boolean {
  if (typeof nome !== 'string' || typeof emails !== 'string') return false;
  const partes = semAcento(nome).split(/[^a-z0-9]+/).filter((p) => p.length >= 4);
  return semAcento(emails).split(/[\s,;|]+/).some((e) => {
    const dominio = e.split('@')[1] ?? '';
    return dominio !== '' && !PROVEDOR.test(dominio) && partes.some((p) => dominio.includes(p));
  });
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
