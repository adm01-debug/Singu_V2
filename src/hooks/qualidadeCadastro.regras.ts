import { ErroDeRegra } from '@/lib/erroDeRegra';

/**
 * Regras de validação da fatia "Qualidade de cadastro". Funções puras que espelham o que o
 * banco valida (e o que ele NÃO valida) nas RPCs usadas pela página /qualidade-cadastro.
 */

const UUID_RE = /^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$/i;
const INT4_MAX = 2147483647;

/** contacts.apelido é varchar(100): acima disso o banco estoura com 22001. */
export const APELIDO_MAX = 100;
/** Teto de itens por lote, para o payload jsonb e o tempo da chamada. */
export const LOTE_MAX = 500;
export const DURACAO_VISITA_MIN = 5;
export const DURACAO_VISITA_MAX = 480;
export const DURACAO_VISITA_PADRAO = 60;

export const PLATAFORMAS_SOCIAIS = [
  'linkedin',
  'instagram',
  'facebook',
  'x',
  'youtube',
  'tiktok',
  'whatsapp',
  'google_business',
  'website',
] as const;
export type PlataformaSocial = (typeof PLATAFORMAS_SOCIAIS)[number];
export type TipoEntidadeSocial = 'company' | 'contact';

export const TIPOS_VISITA = ['commercial', 'prospecção', 'relacionamento', 'demonstração', 'entrega'] as const;
export type TipoVisita = (typeof TIPOS_VISITA)[number];

export const TIPOS_CONTATO_BRIEFING = ['call', 'meeting', 'email', 'whatsapp', 'visit'] as const;
export type TipoContatoBriefing = (typeof TIPOS_CONTATO_BRIEFING)[number];

export function ehUuid(valor: string | null | undefined): boolean {
  return !!valor && UUID_RE.test(valor.trim());
}

function exigirUuid(valor: string | null | undefined, rotulo: string): string {
  if (!ehUuid(valor)) throw new ErroDeRegra(`${rotulo} inválido.`);
  return (valor as string).trim();
}

/** Apelido: obrigatório (o banco recusa vazio), aparado e com no máximo 100 caracteres. */
export function validarApelido(apelido: string | null | undefined): string {
  const limpo = (apelido ?? '').trim();
  if (!limpo) throw new ErroDeRegra('O apelido não pode ficar vazio.');
  if (limpo.length > APELIDO_MAX) {
    throw new ErroDeRegra(`O apelido pode ter no máximo ${APELIDO_MAX} caracteres.`);
  }
  return limpo;
}

export type ItemApelido = {
  id: string;
  apelido: string;
};

/**
 * Monta o payload de atualizar_apelidos_batch. O banco ignora em silêncio apelido vazio e
 * estoura o lote inteiro se algum id não for UUID, então tudo é conferido antes.
 */
export function montarLoteApelidos(linhas: ReadonlyArray<ItemApelido>): ItemApelido[] {
  const porId = new Map<string, ItemApelido>();
  for (const linha of linhas) {
    if (!linha.apelido.trim()) continue;
    const id = exigirUuid(linha.id, 'Identificador de contato');
    porId.set(id, { id, apelido: validarApelido(linha.apelido) });
  }
  if (porId.size === 0) throw new ErroDeRegra('Preencha ao menos um apelido para salvar.');
  if (porId.size > LOTE_MAX) {
    throw new ErroDeRegra(`Envie no máximo ${LOTE_MAX} apelidos por vez.`);
  }
  return [...porId.values()];
}

export type ItemBitrix = {
  bitrix_id: number;
  apelido: string;
};

export interface ResultadoLeituraBitrix {
  itens: ItemBitrix[];
  erros: string[];
}

/**
 * Lê o texto colado ("bitrix_id;apelido" por linha; aceita ; , ou tab). O banco faz cast para
 * integer e derruba o lote inteiro com id inválido, por isso cada linha é validada aqui.
 */
export function lerApelidosBitrix(texto: string): ResultadoLeituraBitrix {
  const itens = new Map<number, ItemBitrix>();
  const erros: string[] = [];
  const linhas = texto.split(/\r?\n/);
  linhas.forEach((bruta, indice) => {
    const linha = bruta.trim();
    if (!linha) return;
    const n = indice + 1;
    const corte = linha.search(/[;,\t]/);
    if (corte < 0) {
      erros.push(`Linha ${n}: use o formato "id;apelido".`);
      return;
    }
    const idTexto = linha.slice(0, corte).trim();
    const apelido = linha.slice(corte + 1).trim();
    if (/^id$/i.test(idTexto)) return; // cabeçalho
    if (!/^\d+$/.test(idTexto)) {
      erros.push(`Linha ${n}: o id do Bitrix deve ser um número inteiro.`);
      return;
    }
    const id = Number(idTexto);
    if (id < 1 || id > INT4_MAX) {
      erros.push(`Linha ${n}: id do Bitrix fora do intervalo permitido.`);
      return;
    }
    if (!apelido) {
      erros.push(`Linha ${n}: apelido vazio.`);
      return;
    }
    if (apelido.length > APELIDO_MAX) {
      erros.push(`Linha ${n}: apelido acima de ${APELIDO_MAX} caracteres.`);
      return;
    }
    itens.set(id, { bitrix_id: id, apelido });
  });
  const lista = [...itens.values()];
  if (lista.length > LOTE_MAX) {
    erros.push(`Há ${lista.length} linhas válidas; o máximo por importação é ${LOTE_MAX}.`);
  }
  return { itens: lista, erros };
}

export function validarImportacaoBitrix(texto: string): ItemBitrix[] {
  const { itens, erros } = lerApelidosBitrix(texto);
  if (erros.length > 0) throw new ErroDeRegra(erros[0]);
  if (itens.length === 0) throw new ErroDeRegra('Cole ao menos uma linha "id;apelido".');
  return itens;
}

export function validarDesativacaoRede(entrada: {
  tipo: string;
  entidadeId: string;
  plataforma: string;
}): { tipo: TipoEntidadeSocial; entidadeId: string; plataforma: PlataformaSocial } {
  if (entrada.tipo !== 'company' && entrada.tipo !== 'contact') {
    throw new ErroDeRegra('Tipo de cadastro inválido: escolha empresa ou contato.');
  }
  const entidadeId = exigirUuid(entrada.entidadeId, 'Identificador do cadastro');
  if (!(PLATAFORMAS_SOCIAIS as readonly string[]).includes(entrada.plataforma)) {
    throw new ErroDeRegra('Plataforma de rede social inválida.');
  }
  return { tipo: entrada.tipo, entidadeId, plataforma: entrada.plataforma as PlataformaSocial };
}

export interface EntradaGoogleMaps {
  empresaId: string;
  url: string;
  placeId?: string;
  handle?: string;
  latitude?: string;
  longitude?: string;
}

export interface PayloadGoogleMaps {
  empresaId: string;
  url: string;
  placeId?: string;
  handle?: string;
  latitude?: number;
  longitude?: number;
}

function lerCoordenada(texto: string | undefined, rotulo: string, limite: number): number | undefined {
  const t = (texto ?? '').trim().replace(',', '.');
  if (!t) return undefined;
  const n = Number(t);
  if (!Number.isFinite(n) || Math.abs(n) > limite) {
    throw new ErroDeRegra(`${rotulo} deve estar entre -${limite} e ${limite}.`);
  }
  return n;
}

/** Endereço do Google Maps: URL http(s) de domínio Google e coordenadas completas e válidas. */
export function validarGoogleMaps(entrada: EntradaGoogleMaps): PayloadGoogleMaps {
  const empresaId = exigirUuid(entrada.empresaId, 'Empresa');
  const url = entrada.url.trim();
  if (!url) throw new ErroDeRegra('Informe o link do Google Maps.');
  let host = '';
  try {
    const parsed = new URL(url);
    if (parsed.protocol !== 'https:' && parsed.protocol !== 'http:') throw new Error('protocolo');
    host = parsed.hostname.toLowerCase();
  } catch {
    throw new ErroDeRegra('O link do Google Maps não é uma URL válida.');
  }
  const dominioGoogle = /(^|\.)google\.[a-z.]+$/.test(host) || host === 'goo.gl' || host === 'maps.app.goo.gl';
  if (!dominioGoogle) throw new ErroDeRegra('O link precisa ser do Google Maps (google.com/maps ou maps.app.goo.gl).');
  const latitude = lerCoordenada(entrada.latitude, 'Latitude', 90);
  const longitude = lerCoordenada(entrada.longitude, 'Longitude', 180);
  if ((latitude === undefined) !== (longitude === undefined)) {
    throw new ErroDeRegra('Informe latitude e longitude juntas, ou deixe as duas em branco.');
  }
  const placeId = entrada.placeId?.trim() || undefined;
  const handle = entrada.handle?.trim() || undefined;
  return { empresaId, url, placeId, handle, latitude, longitude };
}

export interface EntradaVisita {
  empresaId: string;
  usuarioId: string | null | undefined;
  dataHoraLocal: string;
  tipo: string;
  duracaoMinutos: string;
  observacoes?: string;
  agora?: Date;
}

export interface PayloadVisita {
  empresaId: string;
  usuarioId: string;
  dataHoraIso: string;
  tipo: TipoVisita;
  duracaoMinutos: number;
  observacoes?: string;
}

/**
 * Agendamento de visita. O banco exige usuário (user_id NOT NULL) e aceita qualquer data e
 * duração; as regras de data futura e duração 5 a 480 min são do front.
 */
export function validarVisita(entrada: EntradaVisita): PayloadVisita {
  const empresaId = exigirUuid(entrada.empresaId, 'Empresa');
  if (!entrada.usuarioId) throw new ErroDeRegra('Sessão expirada: entre novamente para agendar.');
  const usuarioId = exigirUuid(entrada.usuarioId, 'Usuário');
  if (!entrada.dataHoraLocal) throw new ErroDeRegra('Informe a data e a hora da visita.');
  const data = new Date(entrada.dataHoraLocal);
  if (Number.isNaN(data.getTime())) throw new ErroDeRegra('Data e hora da visita inválidas.');
  const agora = entrada.agora ?? new Date();
  if (data.getTime() < agora.getTime()) throw new ErroDeRegra('A visita deve ser agendada para o futuro.');
  if (!(TIPOS_VISITA as readonly string[]).includes(entrada.tipo)) throw new ErroDeRegra('Tipo de visita inválido.');
  const textoDuracao = entrada.duracaoMinutos.trim();
  const duracao = /^\d+$/.test(textoDuracao) ? Number(textoDuracao) : Number.NaN;
  if (!Number.isInteger(duracao) || duracao < DURACAO_VISITA_MIN || duracao > DURACAO_VISITA_MAX) {
    throw new ErroDeRegra(`A duração deve ser de ${DURACAO_VISITA_MIN} a ${DURACAO_VISITA_MAX} minutos.`);
  }
  const observacoes = entrada.observacoes?.trim() || undefined;
  return {
    empresaId,
    usuarioId,
    dataHoraIso: data.toISOString(),
    tipo: entrada.tipo as TipoVisita,
    duracaoMinutos: duracao,
    observacoes,
  };
}

/** Converte "AAAA-MM-DDTHH:mm" (datetime-local) para ISO sem depender do fuso do servidor. */
export function dataHoraLocalParaIso(valor: string): string {
  return new Date(valor).toISOString();
}

export function validarRemocaoTag(entrada: { empresaId: string; tag: string }): { empresaId: string; tag: string } {
  const empresaId = exigirUuid(entrada.empresaId, 'Empresa');
  if (!entrada.tag.trim()) throw new ErroDeRegra('Escolha a tag que será removida.');
  return { empresaId, tag: entrada.tag };
}

export function validarBriefing(entrada: {
  contatoId: string;
  usuarioId: string | null | undefined;
  tipo: string;
}): { contatoId: string; usuarioId: string; tipo: TipoContatoBriefing } {
  const contatoId = exigirUuid(entrada.contatoId, 'Contato');
  if (!entrada.usuarioId) throw new ErroDeRegra('Sessão expirada: entre novamente para gerar o briefing.');
  const usuarioId = exigirUuid(entrada.usuarioId, 'Usuário');
  if (!(TIPOS_CONTATO_BRIEFING as readonly string[]).includes(entrada.tipo)) {
    throw new ErroDeRegra('Tipo de contato planejado inválido.');
  }
  return { contatoId, usuarioId, tipo: entrada.tipo as TipoContatoBriefing };
}

/** "AAAA-MM" (input month) para o primeiro dia do mês, que é como sales_forecasts guarda. */
export function mesParaPrimeiroDia(mes: string): string {
  const m = /^(\d{4})-(0[1-9]|1[0-2])$/.exec(mes.trim());
  if (!m) throw new ErroDeRegra('Escolha um mês válido.');
  return `${m[1]}-${m[2]}-01`;
}

/** O banco só atualiza previsões que já existem; sem elas o retorno seria "sucesso" sem efeito. */
export function validarAtualizacaoRealizado(entrada: {
  mes: string;
  usuarioId: string | null | undefined;
  mesesComPrevisao: ReadonlyArray<string>;
}): { mes: string; usuarioId: string } {
  if (!entrada.usuarioId) throw new ErroDeRegra('Sessão expirada: entre novamente para atualizar.');
  const usuarioId = exigirUuid(entrada.usuarioId, 'Usuário');
  const mes = mesParaPrimeiroDia(entrada.mes);
  if (!entrada.mesesComPrevisao.includes(mes)) {
    throw new ErroDeRegra('Não há previsão cadastrada para este mês: nada a atualizar.');
  }
  return { mes, usuarioId };
}

export function validarUsuarioMetas(usuarioId: string | null | undefined): string {
  if (!usuarioId) throw new ErroDeRegra('Sessão expirada: entre novamente para continuar.');
  return exigirUuid(usuarioId, 'Usuário');
}

export function validarResolucaoSla(violacaoId: string): string {
  return exigirUuid(violacaoId, 'Violação de SLA');
}
