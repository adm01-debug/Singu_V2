/**
 * Família do contato — formato padrão:
 * - parentes estruturados (cônjuge, filhos, pai, mãe…) moram em `contact_relatives`;
 * - `contacts.family_info` é só observação em texto livre.
 *
 * Formatos antigos que ainda podem estar em `family_info` (leitura tolerante, nada é descartado):
 * - JSON `{"spouse": "...", "children": ["..."]}` gravado pela Ficha 360;
 * - JSON `{"nome_mae": "...", "nome_pai": "..."}` vindo da importação.
 * `observacao` é a chave usada por `modeloFamiliaFicha360` para levar o texto livre junto.
 */

export interface FamiliaLegada {
  /** Texto livre (ou o que sobrou de um JSON desconhecido, em "chave: valor"). */
  texto: string;
  conjuge?: string;
  filhos: string[];
  mae?: string;
  pai?: string;
}

const textoOuVazio = (v: unknown) => (typeof v === 'string' ? v.trim() : '');

/** Lê `family_info` em qualquer dos formatos conhecidos. */
export function parseFamilyInfo(raw: string | null | undefined): FamiliaLegada {
  const bruto = (raw ?? '').trim();
  const vazio: FamiliaLegada = { texto: '', filhos: [] };
  if (!bruto) return vazio;
  if (!bruto.startsWith('{')) return { ...vazio, texto: bruto };

  let obj: unknown;
  try {
    obj = JSON.parse(bruto);
  } catch {
    return { ...vazio, texto: bruto };
  }
  if (!obj || typeof obj !== 'object' || Array.isArray(obj)) return { ...vazio, texto: bruto };

  const rec = obj as Record<string, unknown>;
  const conhecidas = new Set(['spouse', 'children', 'nome_mae', 'nome_pai', 'observacao']);
  const filhos = Array.isArray(rec.children) ? rec.children.map(textoOuVazio).filter(Boolean) : [];
  const resto = Object.entries(rec)
    .filter(([k, v]) => !conhecidas.has(k) && v !== null && v !== '' && typeof v !== 'object')
    .map(([k, v]) => `${k}: ${String(v)}`)
    .join(' · ');

  return {
    texto: [textoOuVazio(rec.observacao), resto].filter(Boolean).join(' · '),
    conjuge: textoOuVazio(rec.spouse) || undefined,
    filhos,
    mae: textoOuVazio(rec.nome_mae) || undefined,
    pai: textoOuVazio(rec.nome_pai) || undefined,
  };
}

/** Texto legível para exibir `family_info` (nunca mostra JSON cru). */
export function formatFamilyInfo(raw: string | null | undefined): string {
  const f = parseFamilyInfo(raw);
  const partes = [
    f.conjuge && `Cônjuge: ${f.conjuge}`,
    f.filhos.length > 0 && `Filhos: ${f.filhos.join(', ')}`,
    f.mae && `Mãe: ${f.mae}`,
    f.pai && `Pai: ${f.pai}`,
    f.texto,
  ].filter((p): p is string => typeof p === 'string' && p.length > 0);
  return partes.join(' · ');
}

export interface ParenteResumo {
  name?: unknown;
  relationship_type?: unknown;
}

const TIPOS_CONJUGE = new Set(['conjuge', 'cônjuge', 'esposa', 'esposo', 'marido', 'spouse']);
const TIPOS_FILHO = new Set(['filho', 'filha', 'child']);

/** Cônjuge e filhos a partir de `contact_relatives` (o que a Ficha 360 mostra e edita). */
export function conjugeEFilhos(relatives: ParenteResumo[] | null | undefined): { conjuge: string; filhos: string[] } {
  let conjuge = '';
  const filhos: string[] = [];
  for (const r of relatives ?? []) {
    const nome = textoOuVazio(r.name);
    const tipo = textoOuVazio(r.relationship_type).toLowerCase();
    if (!nome) continue;
    if (TIPOS_CONJUGE.has(tipo) && !conjuge) conjuge = nome;
    else if (TIPOS_FILHO.has(tipo)) filhos.push(nome);
  }
  return { conjuge, filhos };
}

/**
 * Modelo que o card Dados Pessoais da Ficha 360 entende (`family_info` em JSON
 * `{spouse, children}`), montado a partir de `contact_relatives`; sem parente cadastrado,
 * cai no formato antigo. O texto livre vai em `observacao`.
 */
export function modeloFamiliaFicha360(
  familyInfo: string | null | undefined,
  relatives: ParenteResumo[] | null | undefined,
): string | undefined {
  const legado = parseFamilyInfo(familyInfo);
  const atual = conjugeEFilhos(relatives);
  const spouse = atual.conjuge || legado.conjuge || '';
  const children = atual.filhos.length > 0 ? atual.filhos : legado.filhos;
  if (!spouse && children.length === 0) return familyInfo ?? undefined;
  const observacao = [legado.mae && `Mãe: ${legado.mae}`, legado.pai && `Pai: ${legado.pai}`, legado.texto]
    .filter(Boolean)
    .join(' · ');
  return JSON.stringify({ spouse, children, ...(observacao ? { observacao } : {}) });
}

/** Se `family_info` veio no formato do card da Ficha 360, devolve cônjuge e filhos editados. */
export function lerEdicaoFicha360(familyInfo: unknown): { conjuge: string; filhos: string[] } | null {
  if (typeof familyInfo !== 'string' || !familyInfo.trim().startsWith('{')) return null;
  try {
    const obj = JSON.parse(familyInfo) as Record<string, unknown>;
    if (!obj || typeof obj !== 'object' || !('spouse' in obj || 'children' in obj)) return null;
    const filhos = Array.isArray(obj.children) ? obj.children.map(textoOuVazio).filter(Boolean) : [];
    return { conjuge: textoOuVazio(obj.spouse), filhos: [...new Set(filhos)] };
  } catch {
    return null;
  }
}
