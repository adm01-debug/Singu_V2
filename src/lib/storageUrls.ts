import { supabase } from '@/integrations/supabase/client';

/** Link curto: some sozinho depois de 5 min, em vez de ficar um ano valido no navegador. */
export const TTL_URL_ASSINADA = 300;

const PADRAO_URL_STORAGE = /\/storage\/v1\/object\/(?:sign|public|authenticated)\/([^/]+)\/(.+)$/;

/**
 * Caminho de dentro do bucket a partir do que esta gravado no banco.
 * Registro antigo guardou a URL assinada inteira; registro novo, so o caminho.
 */
export function caminhoNoBucket(valor: string | null | undefined, bucket: string): string | null {
  const bruto = (valor ?? '').trim();
  if (!bruto) return null;
  if (!bruto.startsWith('http')) {
    const caminho = bruto.replace(/^\/+/, '');
    return caminho || null;
  }
  const achado = PADRAO_URL_STORAGE.exec(bruto.split('?')[0]);
  if (!achado) return null;
  const [, bucketDaUrl, caminho] = achado;
  if (bucketDaUrl !== bucket) return null;
  try {
    return decodeURIComponent(caminho);
  } catch {
    return caminho;
  }
}

/**
 * Assina em lote os valores de um bucket privado: mapa valor gravado -> URL curta.
 * Valor que nao e desse bucket (link externo) fica de fora, e quem chama mantem o original.
 */
export async function assinarUrls(
  bucket: string,
  valores: ReadonlyArray<string | null | undefined>,
): Promise<Map<string, string>> {
  const mapa = new Map<string, string>();
  const caminhos = new Map<string, string>();
  for (const valor of valores) {
    if (!valor || caminhos.has(valor)) continue;
    const caminho = caminhoNoBucket(valor, bucket);
    if (caminho) caminhos.set(valor, caminho);
  }
  if (caminhos.size === 0) return mapa;

  const { data, error } = await supabase.storage
    .from(bucket)
    .createSignedUrls([...caminhos.values()], TTL_URL_ASSINADA);
  if (error || !data) return mapa;

  const urlsPorCaminho = new Map<string, string>();
  for (const item of data) {
    if (!item || item.error || !item.signedUrl) continue;
    if (item.path) urlsPorCaminho.set(item.path, item.signedUrl);
  }
  for (const [valor, caminho] of caminhos) {
    const url = urlsPorCaminho.get(caminho);
    if (url) mapa.set(valor, url);
  }
  return mapa;
}

/** URL curta quando o banco tinha o arquivo do bucket; senao, o valor original (nunca deixa a tela sem link). */
export function urlCurta(mapa: Map<string, string>, valor: string | null | undefined): string {
  if (!valor) return '';
  return mapa.get(valor) ?? valor;
}
