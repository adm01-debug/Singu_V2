/** Situação da empresa na Receita, como aparece na ficha e nas listas (dono, 06/12/2026: motivo com data). */
export function situacaoReceitaAtiva(situacao: string | null | undefined): boolean {
  return (situacao ?? '').trim().toUpperCase() === 'ATIVA';
}

/** "Ativa" · "Baixada na Receita em 12/03/2024" · "Inapta na Receita" (sem data). */
export function textoSituacaoReceita(situacao: string, data?: string | null): string {
  const s = situacao.trim();
  const nome = s.charAt(0).toUpperCase() + s.slice(1).toLowerCase();
  if (situacaoReceitaAtiva(s)) return nome;
  const [, ano, mes, dia] = /^(\d{4})-(\d{2})-(\d{2})/.exec(data ?? '') ?? [];
  return ano ? `${nome} na Receita em ${dia}/${mes}/${ano}` : `${nome} na Receita`;
}
