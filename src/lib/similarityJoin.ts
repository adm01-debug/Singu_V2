/** Linha reaproveitada entre as verificações, para não alocar um vetor por par. */
const row: number[] = [];

/**
 * A distância de edição entre `a` (o mais curto) e `b` é no máximo `max`? Ignora o
 * começo e o fim iguais, calcula só a faixa em torno da diagonal e para assim que
 * o limite estoura: são milhões de verificações numa base de 25 mil nomes.
 */
function withinEdits(a: string, b: string, max: number): boolean {
  let start = 0;
  while (start < a.length && a[start] === b[start]) start++;
  let endA = a.length;
  let endB = b.length;
  while (endA > start && a[endA - 1] === b[endB - 1]) { endA--; endB--; }
  const n = endA - start;
  const m = endB - start;
  if (!n || m - n > max) return m <= max;

  for (let j = 0; j <= m; j++) row[j] = j;
  for (let i = 1; i <= n; i++) {
    const from = Math.max(1, i - max);
    const to = Math.min(m, i + max);
    const code = a.charCodeAt(start + i - 1);
    let diagonal = row[from - 1];
    let left = from === 1 ? i : max + 1;
    let best = left;
    row[from - 1] = left;
    for (let j = from; j <= to; j++) {
      const up = row[j];
      let value = diagonal + (code === b.charCodeAt(start + j - 1) ? 0 : 1);
      if (up + 1 < value) value = up + 1;
      if (left + 1 < value) value = left + 1;
      diagonal = up;
      row[j] = left = value;
      if (value < best) best = value;
    }
    if (best > max) return false;
  }
  return row[m] <= max;
}

/** Trechos em que um texto de `length` letras é cortado: `edits + 1` pedaços contíguos. */
function segments(length: number, edits: number) {
  return Array.from({ length: edits + 1 }, (_, i) => {
    const start = Math.floor((i * length) / (edits + 1));
    return { start, size: Math.floor(((i + 1) * length) / (edits + 1)) - start };
  });
}

/**
 * Aponta todos os pares de `values` cuja similaridade de Levenshtein é >= `minimum`
 * (>= 0.75), sem comparar todos contra todos e sem perder par: se a distância é no
 * máximo k, ao menos um dos k+1 pedaços do texto maior aparece intacto no menor,
 * deslocado no máximo k posições. Textos vazios são ignorados.
 */
export function similarPairs(values: string[], minimum: number, add: (i: number, j: number) => void) {
  const groups = new Map<string, number[]>();
  values.forEach((value, i) => {
    if (!value) return;
    const group = groups.get(value);
    if (group) group.push(i);
    else groups.set(value, [i]);
  });

  const maxEdits = (length: number) => Math.floor((1 - minimum) * length + 1e-9);
  const index = new Map<string, string[]>();
  const lengths = new Set<number>();

  // Do maior para o menor: quem já está no índice nunca é mais curto que o texto da vez.
  for (const value of Array.from(groups.keys()).sort((a, b) => b.length - a.length)) {
    const own = groups.get(value)!;
    for (let x = 0; x < own.length; x++) {
      for (let y = x + 1; y < own.length; y++) add(own[x], own[y]);
    }

    const candidates = new Set<string>();
    for (let length = value.length; length - maxEdits(length) <= value.length; length++) {
      if (!lengths.has(length)) continue;
      const edits = maxEdits(length);
      segments(length, edits).forEach(({ start, size }, part) => {
        const last = Math.min(value.length - size, start + edits);
        for (let at = Math.max(0, start - edits); at <= last; at++) {
          index.get(`${length}:${part}:${value.slice(at, at + size)}`)?.forEach(c => candidates.add(c));
        }
      });
    }

    for (const other of candidates) {
      if (!withinEdits(value, other, maxEdits(other.length))) continue;
      for (const i of own) for (const j of groups.get(other)!) add(i, j);
    }

    lengths.add(value.length);
    segments(value.length, maxEdits(value.length)).forEach(({ start, size }, part) => {
      const key = `${value.length}:${part}:${value.slice(start, start + size)}`;
      const bucket = index.get(key);
      if (bucket) bucket.push(value);
      else index.set(key, [value]);
    });
  }
}
