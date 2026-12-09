import { ErroDeRegra, ehUuid, LIMITE_MENSAGEM_WHATSAPP } from '@/hooks/notificacoesEventosRegras';

export const DIRECOES_WHATSAPP = { inbound: 'Recebida do cliente', outbound: 'Enviada por nós' } as const;
export type DirecaoWhatsapp = keyof typeof DIRECOES_WHATSAPP;

export const TIPOS_MENSAGEM_WHATSAPP = {
  text: 'Texto', image: 'Imagem', audio: 'Áudio', video: 'Vídeo', document: 'Documento', location: 'Localização', contact: 'Contato', sticker: 'Figurinha',
} as const;
export type TipoMensagemWhatsapp = keyof typeof TIPOS_MENSAGEM_WHATSAPP;

export const LIMITE_ID_WHATSAPP = 120;
export const LIMITE_URL_MIDIA = 500;

export function ehDirecaoWhatsapp(v: string): v is DirecaoWhatsapp {
  return Object.prototype.hasOwnProperty.call(DIRECOES_WHATSAPP, v);
}
export function ehTipoMensagemWhatsapp(v: string): v is TipoMensagemWhatsapp {
  return Object.prototype.hasOwnProperty.call(TIPOS_MENSAGEM_WHATSAPP, v);
}

export interface MensagemWhatsappEntrada {
  empresaId: string | null;
  contatoId: string | null;
  direcao: string;
  tipo: string;
  conteudo: string;
  idWhatsapp: string;
  urlMidia: string;
}

export interface MensagemWhatsappValidada {
  empresaId: string;
  contatoId: string | null;
  direcao: DirecaoWhatsapp;
  tipo: TipoMensagemWhatsapp;
  conteudo: string;
  idWhatsapp: string | null;
  urlMidia: string | null;
}

/** Valida o registro de uma mensagem de WhatsApp (recebida ou enviada); lança ErroDeRegra com texto em português. */
export function validarMensagemWhatsapp(e: MensagemWhatsappEntrada): MensagemWhatsappValidada {
  if (!ehUuid(e.empresaId)) throw new ErroDeRegra('Escolha a empresa.');
  if (e.contatoId && !ehUuid(e.contatoId)) throw new ErroDeRegra('Contato inválido.');
  if (!ehDirecaoWhatsapp(e.direcao)) throw new ErroDeRegra('Informe se a mensagem foi recebida ou enviada.');
  if (!ehTipoMensagemWhatsapp(e.tipo)) throw new ErroDeRegra('Tipo de mensagem inválido.');
  const conteudo = e.conteudo.trim();
  if (!conteudo) throw new ErroDeRegra('Informe o texto da mensagem (ou uma legenda, no caso de mídia).');
  if (conteudo.length > LIMITE_MENSAGEM_WHATSAPP) throw new ErroDeRegra(`A mensagem pode ter no máximo ${LIMITE_MENSAGEM_WHATSAPP} caracteres.`);
  const id = e.idWhatsapp.trim();
  if (id.length > LIMITE_ID_WHATSAPP) throw new ErroDeRegra(`O identificador do WhatsApp pode ter no máximo ${LIMITE_ID_WHATSAPP} caracteres.`);
  const url = e.urlMidia.trim();
  if (url) {
    if (url.length > LIMITE_URL_MIDIA) throw new ErroDeRegra('O link da mídia está longo demais.');
    let ok = false;
    try { ok = new URL(url).protocol === 'https:'; } catch { ok = false; }
    if (!ok) throw new ErroDeRegra('O link da mídia precisa começar com https://.');
  }
  return { empresaId: e.empresaId, contatoId: e.contatoId || null, direcao: e.direcao, tipo: e.tipo, conteudo, idWhatsapp: id || null, urlMidia: url || null };
}
