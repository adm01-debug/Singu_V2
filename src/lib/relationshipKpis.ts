export interface ResumoTaxaDeRetorno {
  /** % dos contatos com alguma interação que tiveram atividade nos últimos 30 dias. */
  retornoRate: number | null;
  interagiram30d: number;
  comInteracao: number;
}

const JANELA_DIAS = 30;
const MS_POR_DIA = 24 * 60 * 60 * 1000;

/**
 * Calcula a taxa de retorno a partir dos contatos reais: denominador são os
 * contatos que já tiveram alguma interação (`last_interaction_at` preenchido),
 * numerador são os que voltaram a interagir nos últimos 30 dias.
 */
export function resumoTaxaDeRetorno(
  contatos: Array<{ last_interaction_at?: string | null }>,
  agora: Date = new Date(),
): ResumoTaxaDeRetorno {
  const limite = agora.getTime() - JANELA_DIAS * MS_POR_DIA;
  const comInteracao = contatos.filter((c) => !!c.last_interaction_at).length;
  const interagiram30d = contatos.filter((c) => {
    if (!c.last_interaction_at) return false;
    const quando = new Date(c.last_interaction_at).getTime();
    return Number.isFinite(quando) && quando >= limite;
  }).length;

  return {
    retornoRate: comInteracao > 0 ? Math.round((interagiram30d / comInteracao) * 100) : null,
    interagiram30d,
    comInteracao,
  };
}
