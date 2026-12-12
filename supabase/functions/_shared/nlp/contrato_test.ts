import { assertEquals, assert } from 'https://deno.land/std@0.224.0/assert/mod.ts';
import { EMOTIONAL_STATE_KEYWORDS, METAPROGRAM_KEYWORDS, VAK_PREDICATES } from './lexicons.ts';

/**
 * A edge nao consegue importar src/ em runtime (o deploy so empacota supabase/functions), entao
 * os lexicos sao copiados. Este teste le os arquivos do front como texto e compara os valores
 * um a um: se alguem melhorar um predicado no front e esquecer a copia, o CI quebra aqui.
 */
async function ler(caminho: string): Promise<string> {
  return await Deno.readTextFile(new URL(caminho, import.meta.url));
}

/** Extrai o literal `{ ... }` que comeca no primeiro `{` apos o marcador. */
function literalDe(texto: string, marcador: string): string {
  const i = texto.indexOf(marcador);
  assert(i >= 0, `marcador nao encontrado: ${marcador}`);
  const inicio = texto.indexOf('{', i);
  let profundidade = 0;
  for (let k = inicio; k < texto.length; k++) {
    if (texto[k] === '{') profundidade++;
    else if (texto[k] === '}') {
      profundidade--;
      if (profundidade === 0) return texto.slice(inicio, k + 1);
    }
  }
  throw new Error(`literal sem fechamento: ${marcador}`);
}

function avaliar(literal: string): Record<string, string[]> {
  return new Function(`return (${literal});`)() as Record<string, string[]>;
}

Deno.test('VAK_PREDICATES do servidor == front', async () => {
  const front = avaliar(literalDe(await ler('../../../../src/types/vak.ts'), 'export const VAK_PREDICATES'));
  assertEquals(VAK_PREDICATES, front);
});

Deno.test('METAPROGRAM_KEYWORDS do servidor == front', async () => {
  const front = avaliar(literalDe(await ler('../../../../src/types/metaprograms.ts'), 'export const METAPROGRAM_KEYWORDS'));
  assertEquals(METAPROGRAM_KEYWORDS, front);
});

Deno.test('EMOTIONAL_STATE_KEYWORDS do servidor == front', async () => {
  const front = avaliar(literalDe(
    await ler('../../../../src/data/nlpAdvancedData.ts'),
    'export const EMOTIONAL_STATE_KEYWORDS',
  ));
  assertEquals(EMOTIONAL_STATE_KEYWORDS, front);
});
