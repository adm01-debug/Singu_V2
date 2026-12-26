export interface MensagemParaKpi {
  from_me: boolean;
  timestamp: string;
}

export interface KpisWhatsApp {
  enviadas: number;
  recebidas: number;
  tempoRespostaSegundos: number | null;
}

/**
 * Indicadores calculados direto das mensagens, em ordem cronológica.
 * Tempo de resposta: da primeira mensagem recebida ainda sem resposta até o próximo envio.
 * Usa a mediana: poucas retomadas de conversa após dias distorceriam a média.
 */
export function calcularKpisWhatsApp(mensagens: MensagemParaKpi[]): KpisWhatsApp | null {
  if (mensagens.length === 0) return null;

  let enviadas = 0;
  let aguardandoDesde: number | null = null;
  const esperasMs: number[] = [];

  for (const mensagem of mensagens) {
    const momento = Date.parse(mensagem.timestamp);
    if (!mensagem.from_me) {
      aguardandoDesde ??= momento;
      continue;
    }
    enviadas += 1;
    if (aguardandoDesde !== null) {
      esperasMs.push(momento - aguardandoDesde);
      aguardandoDesde = null;
    }
  }

  esperasMs.sort((a, b) => a - b);
  const meio = (esperasMs.length - 1) / 2;
  const medianaMs = (esperasMs[Math.floor(meio)] + esperasMs[Math.ceil(meio)]) / 2;

  return {
    enviadas,
    recebidas: mensagens.length - enviadas,
    tempoRespostaSegundos: esperasMs.length > 0 ? Math.round(medianaMs / 1000) : null,
  };
}
