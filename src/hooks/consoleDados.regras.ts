/** Regras do Console de dados (funções singu_query/insert/update/delete) — funções puras. */

import type { Json } from '@/integrations/supabase/types';

export const LIMITE_LINHAS_MAXIMO = 200;
export const LIMITE_LINHAS_PADRAO = 50;
const IDENTIFICADOR = /^[a-z][a-z0-9_]{0,62}$/;
const UUID = /^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$/i;
/** Campos que o banco ignora ou protege nas gravações (dono e identidade da linha). */
export const CAMPOS_PROTEGIDOS = ['id', 'user_id', 'created_at'] as const;

export function validarTabelaPermitida(tabela: string, permitidas: readonly string[]): string | null {
  if (!tabela) return 'Escolha a tabela.';
  return permitidas.includes(tabela) ? null : 'Tabela não permitida no console.';
}

export function validarIdentificador(valor: string, rotulo: string): string | null {
  return IDENTIFICADOR.test(valor.trim()) ? null : `${rotulo}: use só letras minúsculas, números e _ (começando por letra).`;
}

export function validarLinhas(texto: string): string | null {
  const t = texto.trim();
  if (!/^\d+$/.test(t)) return 'Linhas: use um número inteiro.';
  const n = Number(t);
  return n >= 1 && n <= LIMITE_LINHAS_MAXIMO ? null : `Linhas: de 1 a ${LIMITE_LINHAS_MAXIMO}.`;
}

export function validarPosicaoInicial(texto: string): string | null {
  const t = texto.trim();
  if (!t) return null;
  return /^\d+$/.test(t) && Number(t) <= 1_000_000 ? null : 'Início: use um número inteiro de 0 a 1.000.000.';
}

export function validarUuid(id: string): string | null {
  return UUID.test(id.trim()) ? null : 'Identificador (id) inválido.';
}

export type Filtros = Record<string, string>;

/** Um filtro por linha, no formato campo=valor (igualdade). Devolve os filtros ou a mensagem de erro. */
export function lerFiltros(texto: string): { filtros: Filtros } | { erro: string } {
  const filtros: Filtros = {};
  for (const linha of texto.split('\n').map((l) => l.trim()).filter(Boolean)) {
    const i = linha.indexOf('=');
    if (i < 1) return { erro: `Filtro inválido: "${linha}". Use campo=valor.` };
    const campo = linha.slice(0, i).trim();
    const erro = validarIdentificador(campo, `Campo "${campo}"`);
    if (erro) return { erro };
    if (campo === 'user_id') return { erro: 'O filtro por user_id é automático (só aparecem as suas linhas).' };
    filtros[campo] = linha.slice(i + 1).trim();
  }
  if (Object.keys(filtros).length > 10) return { erro: 'No máximo 10 filtros.' };
  return { filtros };
}

/** Texto JSON → objeto simples (não lista) com nomes de campo válidos, até 40 campos. */
export function lerObjetoJson(texto: string): { dados: Record<string, Json> } | { erro: string } {
  let valor: unknown;
  try { valor = JSON.parse(texto); } catch { return { erro: 'JSON inválido.' }; }
  if (!valor || typeof valor !== 'object' || Array.isArray(valor)) return { erro: 'Informe um objeto JSON, por exemplo {"campo": "valor"}.' };
  const chaves = Object.keys(valor);
  if (chaves.length === 0) return { erro: 'Informe ao menos um campo.' };
  if (chaves.length > 40) return { erro: 'No máximo 40 campos por gravação.' };
  const ruim = chaves.find((k) => !IDENTIFICADOR.test(k));
  if (ruim) return { erro: `Nome de campo inválido: "${ruim}".` };
  return { dados: valor as Record<string, Json> };
}

/** Campos protegidos que o usuário digitou e o banco vai descartar (aviso, não erro). */
export function camposDescartados(dados: Record<string, unknown>): string[] {
  return CAMPOS_PROTEGIDOS.filter((c) => c in dados);
}

export function mensagemErroConsole(e: unknown): string {
  const t = e && typeof e === 'object' && 'message' in e ? String((e as { message: unknown }).message) : '';
  if (/not allowed/i.test(t)) return 'Tabela não permitida no console.';
  if (/Authentication required/i.test(t)) return 'Faça login para usar o console.';
  if (/column .* does not exist/i.test(t)) return 'Algum campo informado não existe nesta tabela.';
  if (/violates (not-null|check|foreign key|unique)/i.test(t)) return 'O banco recusou os dados: confira campos obrigatórios, valores aceitos e duplicidade.';
  if (/invalid input syntax/i.test(t)) return 'Algum valor está no formato errado para o tipo do campo.';
  return 'Não foi possível concluir a operação.';
}
