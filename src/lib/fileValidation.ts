/**
 * Validação de upload: o tipo MIME precisa estar na allowlist do chamador e o
 * conteúdo real do arquivo (magic bytes) precisa bater com o tipo declarado.
 * Falha fechada: tipo fora da lista, ou sem assinatura conhecida, é recusado.
 */

/** Imagens aceitas em avatar/logo (buckets públicos) e na busca visual. */
export const MIME_IMAGEM = ['image/png', 'image/jpeg', 'image/webp'] as const;

/**
 * Documentos e anexos de interação (buckets privados `documents` e
 * `interaction-attachments`). Precisa bater com allowed_mime_types dos dois
 * buckets (supabase/migrations/20261223184000_hardening_buckets_mime.sql),
 * senão o front aceita um arquivo que o Storage recusa com erro cru.
 */
export const MIME_DOCUMENTO = [
  'application/pdf',
  'application/msword',
  'application/vnd.openxmlformats-officedocument.wordprocessingml.document',
  'application/vnd.ms-excel',
  'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet',
  'application/vnd.ms-powerpoint',
  'application/vnd.openxmlformats-officedocument.presentationml.presentation',
  'application/zip',
  'application/x-zip-compressed',
  'text/csv',
  'text/plain',
  'image/gif',
  ...MIME_IMAGEM,
] as const;

/** Lista pronta para o atributo `accept` de um `<input type="file">`. */
export const ACCEPT_DOCUMENTO = MIME_DOCUMENTO.join(',');

const ASSINATURA_OLE = ['D0CF11E0'];
const ASSINATURA_ZIP = ['504B0304', '504B0506', '504B0708'];

const ASSINATURAS: Record<string, string[]> = {
  'image/png': ['89504E47'],
  'image/jpeg': ['FFD8FF'],
  'image/webp': ['52494646'],
  'image/gif': ['47494638'],
  'application/pdf': ['25504446'],
  'application/zip': ASSINATURA_ZIP,
  'application/x-zip-compressed': ASSINATURA_ZIP,
  'application/msword': ASSINATURA_OLE,
  'application/vnd.ms-excel': ASSINATURA_OLE,
  'application/vnd.ms-powerpoint': ASSINATURA_OLE,
  'application/vnd.openxmlformats-officedocument.wordprocessingml.document': ASSINATURA_ZIP,
  'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet': ASSINATURA_ZIP,
  'application/vnd.openxmlformats-officedocument.presentationml.presentation': ASSINATURA_ZIP,
  'audio/webm': ['1A45DFA3'],
};

/**
 * O navegador deixa file.type vazio em casos legítimos (zip e csv em parte dos
 * sistemas). Recusar por isso barraria arquivo do cliente, então o tipo é
 * deduzido da extensão — a conferência de assinatura abaixo continua valendo.
 */
const MIME_POR_EXTENSAO: Record<string, string> = {
  pdf: 'application/pdf',
  zip: 'application/zip',
  csv: 'text/csv',
  txt: 'text/plain',
  doc: 'application/msword',
  docx: 'application/vnd.openxmlformats-officedocument.wordprocessingml.document',
  xls: 'application/vnd.ms-excel',
  xlsx: 'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet',
  ppt: 'application/vnd.ms-powerpoint',
  pptx: 'application/vnd.openxmlformats-officedocument.presentationml.presentation',
  png: 'image/png',
  jpg: 'image/jpeg',
  jpeg: 'image/jpeg',
  webp: 'image/webp',
  gif: 'image/gif',
};

function tipoDeclarado(file: File): string {
  if (file.type) return file.type;
  const ext = file.name.split('.').pop()?.toLowerCase() ?? '';
  return MIME_POR_EXTENSAO[ext] ?? '';
}

/** Texto puro não tem assinatura binária; vale o MIME declarado. */
const SEM_ASSINATURA = new Set(['text/csv', 'text/plain']);

/**
 * 'RIFF' sozinho também é WAV e AVI: um .wav renomeado passaria como webp e
 * iria para bucket público. O webp real tem 'WEBP' nos bytes 8-11.
 */
const WEBP_MARCA_HEX = '57454250';
const WEBP_MARCA_INICIO = 16;

async function lerAssinatura(file: File): Promise<string> {
  const buffer = await new Promise<ArrayBuffer>((resolve, reject) => {
    const reader = new FileReader();
    reader.onload = () => resolve(reader.result as ArrayBuffer);
    reader.onerror = reject;
    reader.readAsArrayBuffer(file.slice(0, 12));
  });

  return Array.from(new Uint8Array(buffer))
    .map(b => b.toString(16).padStart(2, '0'))
    .join('')
    .toUpperCase();
}

export async function validateFileUpload(
  file: File,
  options: { maxSizeMB: number; allowedMimeTypes: readonly string[] },
): Promise<{ valid: boolean; error?: string }> {
  const tipo = tipoDeclarado(file);
  const formatos = `Formatos aceitos: ${options.allowedMimeTypes.join(', ')}.`;

  if (file.size > options.maxSizeMB * 1024 * 1024) {
    return { valid: false, error: `Arquivo muito grande (máximo ${options.maxSizeMB}MB)` };
  }

  if (!options.allowedMimeTypes.includes(tipo)) {
    return { valid: false, error: `Tipo de arquivo não permitido (${tipo || 'desconhecido'}). ${formatos}` };
  }

  if (SEM_ASSINATURA.has(tipo)) {
    return { valid: true };
  }

  const assinaturas = ASSINATURAS[tipo];
  if (!assinaturas) {
    return { valid: false, error: `Não foi possível conferir o conteúdo deste arquivo. ${formatos}` };
  }

  const header = await lerAssinatura(file);
  if (!assinaturas.some(assinatura => header.startsWith(assinatura))) {
    return { valid: false, error: `O conteúdo do arquivo não corresponde ao tipo ${tipo}. ${formatos}` };
  }

  if (
    tipo === 'image/webp' &&
    header.slice(WEBP_MARCA_INICIO, WEBP_MARCA_INICIO + WEBP_MARCA_HEX.length) !== WEBP_MARCA_HEX
  ) {
    return { valid: false, error: `O conteúdo do arquivo não corresponde ao tipo ${tipo}. ${formatos}` };
  }

  return { valid: true };
}

export const MIDIA_AUDIO = {
  prefixo: 'audio/',
  // Há sistema que informa .ogg como video/ogg ou não informa tipo nenhum: a extensão também vale.
  extensoes: ['ogg', 'oga', 'opus', 'mp3', 'm4a', 'aac', 'amr', 'wav', 'webm', 'flac', '3gp'],
  maxSizeMB: 50,
  rotulo: 'áudio',
};

export const MIDIA_VIDEO = {
  prefixo: 'video/',
  extensoes: ['mp4', 'm4v', 'mov', 'webm', 'mkv', 'avi', 'wmv', 'mpg', 'mpeg', 'ogv', '3gp'],
  // Mesmo teto do bucket fornecedor-gravacoes-pix.
  maxSizeMB: 500,
  rotulo: 'vídeo',
};

/** Tamanho e família de áudio/vídeo, sem conferir assinatura. Devolve o motivo da recusa ou `null`. */
export function motivoRecusaMidia(file: File, midia: typeof MIDIA_AUDIO): string | null {
  if (file.size > midia.maxSizeMB * 1024 * 1024) {
    return `Arquivo muito grande (máximo ${midia.maxSizeMB}MB)`;
  }
  const extensao = file.name.split('.').pop()?.toLowerCase() ?? '';
  if (file.type.startsWith(midia.prefixo) || midia.extensoes.includes(extensao)) return null;
  return `Escolha um arquivo de ${midia.rotulo}.`;
}

/** O serviço de arquivos recusa acento, "º" e outros símbolos no caminho. O nome que a pessoa vê não muda. */
export const nomeParaArquivo = (nome: string) =>
  nome.normalize('NFD').replace(/[\u0300-\u036f]/g, '').replace(/[^\w.-]+/g, '_');
