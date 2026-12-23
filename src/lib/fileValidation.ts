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
  const formatos = `Formatos aceitos: ${options.allowedMimeTypes.join(', ')}.`;

  if (file.size > options.maxSizeMB * 1024 * 1024) {
    return { valid: false, error: `Arquivo muito grande (máximo ${options.maxSizeMB}MB)` };
  }

  if (!options.allowedMimeTypes.includes(file.type)) {
    return { valid: false, error: `Tipo de arquivo não permitido (${file.type || 'desconhecido'}). ${formatos}` };
  }

  if (SEM_ASSINATURA.has(file.type)) {
    return { valid: true };
  }

  const assinaturas = ASSINATURAS[file.type];
  if (!assinaturas) {
    return { valid: false, error: `Não foi possível conferir o conteúdo deste arquivo. ${formatos}` };
  }

  const header = await lerAssinatura(file);
  if (!assinaturas.some(assinatura => header.startsWith(assinatura))) {
    return { valid: false, error: `O conteúdo do arquivo não corresponde ao tipo ${file.type}. ${formatos}` };
  }

  if (
    file.type === 'image/webp' &&
    header.slice(WEBP_MARCA_INICIO, WEBP_MARCA_INICIO + WEBP_MARCA_HEX.length) !== WEBP_MARCA_HEX
  ) {
    return { valid: false, error: `O conteúdo do arquivo não corresponde ao tipo ${file.type}. ${formatos}` };
  }

  return { valid: true };
}
