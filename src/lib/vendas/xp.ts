/**
 * Regras puras do desempenho do vendedor (XP, nível, meta × realizado).
 *
 * A curva é a MESMA da migration 20261209174600
 * (`public.fn_xp_limiar` / `public.fn_xp_nivel`): alcançar o nível L exige
 * `50 * L * (L - 1)` XP acumulados — nível 2 em 100, nível 3 em 300, nível 4
 * em 600. Cada nível custa 100 XP mais que o anterior. Repetir a conta aqui
 * deixa a barra de progresso sem ida ao banco; os testes travam as duas pontas.
 */

/** Migration que tira as 8 tabelas do schema `_dormant` e liga os produtores. */
export const DESEMPENHO_MIGRATION = '20261209174600_vendas_desempenho_e_historico_do_negocio';

/** Teto de nível, igual ao da função do banco. */
export const NIVEL_MAXIMO = 100;

export const CANAIS = ['calls', 'emails', 'meetings', 'linkedin', 'whatsapp'] as const;
export type Canal = (typeof CANAIS)[number];

export const CANAL_LABEL: Record<Canal, string> = {
  calls: 'Ligações',
  emails: 'E-mails',
  meetings: 'Reuniões',
  linkedin: 'LinkedIn',
  whatsapp: 'WhatsApp',
};

/** Pesos de XP por atividade — espelham `fn_sales_activities_xp` da migration. */
export const XP_POR_CANAL: Record<Canal, number> = {
  meetings: 15,
  calls: 5,
  linkedin: 3,
  whatsapp: 3,
  emails: 2,
};

export const SONS = ['default', 'aplauso', 'sino', 'moeda', 'silencioso'] as const;
export type Som = (typeof SONS)[number];

export const SOM_LABEL: Record<Som, string> = {
  default: 'Padrão',
  aplauso: 'Aplauso',
  sino: 'Sino',
  moeda: 'Moeda',
  silencioso: 'Silencioso',
};

export const META_MAXIMA = 500;

export interface PainelDesempenho {
  salespersonId: string;
  nome: string;
  totalXp: number;
  nivel: number;
  xpProximoNivel: number;
  metas: Record<Canal, number>;
  realizado: Record<Canal, number>;
  somAtivo: boolean;
  volume: number;
  somCelebracao: Som;
  somNotificacao: Som;
  conquistas: number;
  vendasGanhas: number;
  vendasPerdidas: number;
}

export interface LinhaExtratoXp {
  id: string;
  xp: number;
  origem: string;
  descricao: string | null;
  em: string;
}

export interface LinhaEstagio {
  id: string;
  saleId: string | null;
  estagio: string;
  entrouEm: string;
  saiuEm: string | null;
}

export interface LinhaDesfecho {
  id: string;
  saleId: string | null;
  desfecho: 'won' | 'lost';
  motivo: string;
  notas: string | null;
  em: string;
}

export interface LinhaPergunta {
  id: string;
  dealId: string;
  pergunta: string;
  resposta: string | null;
  em: string;
}

export interface LinhaCategoria {
  dia: string;
  categoria: string;
  percentual: number;
}

export const CATEGORIA_LABEL: Record<string, string> = {
  subscription: 'Assinatura',
  service: 'Serviço',
  project: 'Projeto',
  other: 'Outros',
};

export const ESTAGIO_LABEL: Record<string, string> = {
  lead: 'Lead',
  discovery: 'Descoberta',
  qualification: 'Qualificação',
  proposal: 'Proposta',
  negotiation: 'Negociação',
  pending: 'Pendente',
  completed: 'Concluída',
  cancelled: 'Cancelada',
};

export const ORIGEM_XP_LABEL: Record<string, string> = {
  venda: 'Venda',
  atividade: 'Atividade',
  conquista: 'Conquista',
  ajuste: 'Ajuste',
};

/** XP acumulado necessário para alcançar o nível informado: `50 * L * (L - 1)`. */
export function limiarDoNivel(nivel: number): number {
  if (!Number.isFinite(nivel) || nivel <= 1) return 0;
  const n = Math.min(Math.floor(nivel), NIVEL_MAXIMO + 1);
  return 50 * n * (n - 1);
}

/** Nível correspondente ao XP acumulado, com teto em `NIVEL_MAXIMO`. */
export function nivelDoXp(total: number): number {
  if (!Number.isFinite(total) || total <= 0) return 1;
  let nivel = 1;
  while (nivel < NIVEL_MAXIMO && total >= limiarDoNivel(nivel + 1)) nivel += 1;
  return nivel;
}

/** Quanto falta para o próximo nível. No teto, 0. */
export function faltaProximoNivel(total: number): number {
  const nivel = nivelDoXp(total);
  if (nivel >= NIVEL_MAXIMO) return 0;
  return Math.max(0, limiarDoNivel(nivel + 1) - Math.max(0, total));
}

/** Percentual percorrido dentro do nível atual (0–100). */
export function progressoDoNivel(total: number): number {
  const nivel = nivelDoXp(total);
  if (nivel >= NIVEL_MAXIMO) return 100;
  const base = limiarDoNivel(nivel);
  const teto = limiarDoNivel(nivel + 1);
  if (teto <= base) return 100;
  const pct = ((Math.max(0, total) - base) / (teto - base)) * 100;
  return Math.max(0, Math.min(100, Math.round(pct)));
}

/** Percentual da meta diária já cumprido no canal (0–100). Meta 0 conta como cumprida. */
export function percentualDaMeta(realizado: number, meta: number): number {
  if (!Number.isFinite(meta) || meta <= 0) return 100;
  return Math.max(0, Math.min(100, Math.round((Math.max(0, realizado) / meta) * 100)));
}

/** Canais cuja meta do dia ainda não foi batida, em ordem de maior falta. */
export function canaisEmFalta(p: Pick<PainelDesempenho, 'metas' | 'realizado'>): Canal[] {
  return CANAIS
    .filter((c) => p.metas[c] > 0 && p.realizado[c] < p.metas[c])
    .sort((a, b) => (p.metas[b] - p.realizado[b]) - (p.metas[a] - p.realizado[a]));
}

/** XP que o vendedor ainda ganha hoje se fechar todas as metas em falta. */
export function xpPotencialDoDia(p: Pick<PainelDesempenho, 'metas' | 'realizado'>): number {
  return CANAIS.reduce((soma, c) => {
    const falta = Math.max(0, p.metas[c] - p.realizado[c]);
    return soma + falta * XP_POR_CANAL[c];
  }, 0);
}

export function validarMetas(metas: Record<Canal, number>): string | null {
  for (const c of CANAIS) {
    const v = metas[c];
    if (!Number.isInteger(v)) return `A meta de ${CANAL_LABEL[c].toLowerCase()} precisa ser um número inteiro.`;
    if (v < 0) return `A meta de ${CANAL_LABEL[c].toLowerCase()} não pode ser negativa.`;
    if (v > META_MAXIMA) return `A meta de ${CANAL_LABEL[c].toLowerCase()} não pode passar de ${META_MAXIMA}.`;
  }
  return null;
}

export function validarPreferencias(volume: number, celebracao: string, notificacao: string): string | null {
  if (!Number.isFinite(volume) || volume < 0 || volume > 1) return 'O volume precisa ficar entre 0 e 1.';
  if (!(SONS as readonly string[]).includes(celebracao)) return 'Escolha um som de celebração da lista.';
  if (!(SONS as readonly string[]).includes(notificacao)) return 'Escolha um som de notificação da lista.';
  return null;
}

export function validarMotivoDesfecho(motivo: string): string | null {
  const m = motivo.trim();
  if (m.length < 3) return 'Escreva o motivo (ao menos 3 caracteres).';
  if (m.length > 500) return 'O motivo pode ter no máximo 500 caracteres.';
  return null;
}

export function validarPergunta(pergunta: string): string | null {
  const p = pergunta.trim();
  if (p.length < 3) return 'Escreva a pergunta (ao menos 3 caracteres).';
  if (p.length > 2000) return 'A pergunta pode ter no máximo 2000 caracteres.';
  return null;
}

/** Dias que a venda passou no estágio; aberto conta até agora. */
export function diasNoEstagio(linha: Pick<LinhaEstagio, 'entrouEm' | 'saiuEm'>, agora: Date): number {
  const inicio = new Date(linha.entrouEm).getTime();
  const fim = linha.saiuEm ? new Date(linha.saiuEm).getTime() : agora.getTime();
  if (!Number.isFinite(inicio) || !Number.isFinite(fim) || fim < inicio) return 0;
  return Math.floor((fim - inicio) / 86_400_000);
}

/** Mensagem de erro para o usuário, nomeando a migration quando ela ainda não foi aplicada. */
export function descreverErroDesempenho(erro: unknown): string {
  const e = erro as { code?: string; message?: string } | null;
  const codigo = e?.code ?? '';
  const msg = e?.message ?? '';
  if (codigo === 'PGRST202' || codigo === '42883' || /does not exist/i.test(msg)) {
    return `O banco ainda não tem o módulo de desempenho. Aplique a migration ${DESEMPENHO_MIGRATION}.`;
  }
  if (codigo === '42P01') {
    return `As tabelas de desempenho ainda estão no schema _dormant. Aplique a migration ${DESEMPENHO_MIGRATION}.`;
  }
  if (codigo === '42501') return 'Seu usuário não está ligado a um cadastro de vendedor.';
  if (codigo === '22023') return msg || 'Valor fora da faixa permitida.';
  return msg || 'Não foi possível carregar o desempenho.';
}
