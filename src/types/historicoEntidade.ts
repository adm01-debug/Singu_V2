/**
 * Regras do histórico de alterações de uma entidade.
 *
 * `get_entity_history` e `compare_entity_versions` existiam com EXECUTE para `authenticated`,
 * sem nenhum chamador — e lendo `entity_change_logs`, que tem 0 linhas e nenhum escritor
 * possível (a única função que insere ali é SECURITY INVOKER e a tabela não tem GRANT de
 * INSERT). O log vivo é `audit_log`, com as mesmas nove colunas mais quatro, lido hoje pela
 * tela /admin/audit-trail. A migration 20261209180000 aponta as duas funções para lá.
 *
 * Quem vê o quê, pela RLS de `audit_log`: o vendedor vê as alterações que ele mesmo fez
 * (`user_id = auth.uid()`); o admin vê todas. São duas policies PERMISSIVE, então somam.
 */
import { z } from 'zod';

export const ACOES_HISTORICO = ['INSERT', 'UPDATE', 'DELETE', 'EXTERNAL_SYNC'] as const;
export type AcaoHistorico = (typeof ACOES_HISTORICO)[number];

export const ROTULO_ACAO: Record<string, string> = {
  INSERT: 'Criação',
  UPDATE: 'Alteração',
  DELETE: 'Exclusão',
  EXTERNAL_SYNC: 'Sincronização externa',
};

export function rotuloDaAcao(acao: string | null | undefined): string {
  if (!acao) return 'Alteração';
  return ROTULO_ACAO[acao] ?? acao;
}

export const versaoDaEntidadeSchema = z.object({
  log_id: z.string(),
  action: z.string().nullable(),
  changed_fields: z.array(z.string()).nullable(),
  old_value: z.unknown().nullable(),
  new_value: z.unknown().nullable(),
  changed_by: z.string().nullable(),
  changed_at: z.string().nullable(),
});
export type VersaoDaEntidade = z.infer<typeof versaoDaEntidadeSchema>;

export interface DiferencaDeCampo {
  campo: string;
  de: unknown;
  para: unknown;
}

function objeto(valor: unknown): Record<string, unknown> {
  return typeof valor === 'object' && valor !== null && !Array.isArray(valor)
    ? (valor as Record<string, unknown>)
    : {};
}

/**
 * Diferenças entre dois instantâneos, pela união das chaves: uma chave presente só num lado
 * também é diferença. Mesma regra do `differences` que a função passa a devolver, para a tela
 * mostrar o mesmo resultado antes e depois de 20261209180000 ser aplicada.
 */
export function diferencasEntreVersoes(a: unknown, b: unknown): DiferencaDeCampo[] {
  const esquerda = objeto(a);
  const direita = objeto(b);
  const chaves = Array.from(new Set([...Object.keys(esquerda), ...Object.keys(direita)])).sort();
  const diferencas: DiferencaDeCampo[] = [];
  for (const campo of chaves) {
    const de = esquerda[campo];
    const para = direita[campo];
    if (JSON.stringify(de ?? null) !== JSON.stringify(para ?? null)) {
      diferencas.push({ campo, de, para });
    }
  }
  return diferencas;
}

/** Texto curto de um valor jsonb para caber na tabela de comparação. */
export function valorResumido(valor: unknown, limite = 120): string {
  if (valor === null || valor === undefined) return '—';
  if (typeof valor === 'string') return valor.length === 0 ? '(vazio)' : valor.slice(0, limite);
  const texto = JSON.stringify(valor);
  return texto.length > limite ? `${texto.slice(0, limite)}…` : texto;
}

/** Campos que poluem a comparação e não dizem nada a quem usa o sistema. */
export const CAMPOS_TECNICOS = ['search_vector', 'updated_at', 'version'] as const;

export function semCamposTecnicos(diferencas: readonly DiferencaDeCampo[]): DiferencaDeCampo[] {
  return diferencas.filter((d) => !(CAMPOS_TECNICOS as readonly string[]).includes(d.campo));
}

/** O que a função devolve em `compare_entity_versions`. */
export const comparacaoSchema = z.object({
  error: z.string().optional(),
  entity_type: z.string().optional(),
  entity_id: z.string().optional(),
  version1: z.object({ id: z.string(), action: z.string().nullable(), data: z.unknown().nullable(), date: z.string().nullable() }).optional(),
  version2: z.object({ id: z.string(), action: z.string().nullable(), data: z.unknown().nullable(), date: z.string().nullable() }).optional(),
  differences: z.record(z.string(), z.object({ de: z.unknown().nullable(), para: z.unknown().nullable() })).optional(),
});
export type Comparacao = z.infer<typeof comparacaoSchema>;

/**
 * Normaliza o retorno: usa `differences` quando a função já traz (depois de 20261209180000)
 * e, quando não traz, calcula o mesmo em TypeScript a partir dos dois instantâneos. Assim a
 * tela funciona nos dois estados do banco, sem mentir sobre nenhum deles.
 */
export function diferencasDaComparacao(c: Comparacao): DiferencaDeCampo[] {
  if (c.differences) {
    return Object.entries(c.differences)
      .map(([campo, par]) => ({ campo, de: par.de, para: par.para }))
      .sort((x, y) => x.campo.localeCompare(y.campo));
  }
  return diferencasEntreVersoes(c.version1?.data, c.version2?.data);
}
