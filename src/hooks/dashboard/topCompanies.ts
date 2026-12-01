import type { Tables } from '@/integrations/supabase/types';

type Contact = Tables<'contacts'>;
type Company = Tables<'companies'>;
type Interaction = Tables<'interactions'>;

export interface TopCompany {
  id: string;
  name: string;
  contactCount: number;
  interactionCount: number;
  /** Media do relationship_score dos contatos da empresa, arredondada. */
  averageScore: number;
  lastInteraction: Date | null;
}

/**
 * CORE-052: ranking de empresas do dashboard.
 *
 * Agrega sobre as mesmas listas que `useDashboardStats` ja recebe
 * (contatos, empresas, interacoes), sem consulta nova e sem RPC — logo sem
 * migration. A base de empresas tem dezenas de milhares de linhas, entao o
 * ranking vale para o que a tela carregou, nao para o banco inteiro; o total
 * real continua vindo de `totalCompanies`.
 *
 * Ordem: mais interacoes primeiro, desempate por numero de contatos e depois
 * por score medio. Empresa sem nenhum contato carregado nao entra: nao haveria
 * o que mostrar nem como chegar nela pela tela.
 */
export function calcularTopCompanies(
  contacts: Contact[],
  companies: Company[],
  interactions: Interaction[],
  limite = 5,
): TopCompany[] {
  if (!companies.length || !contacts.length) return [];

  const empresaPorId = new Map(companies.map(c => [c.id, c]));
  const empresaDoContato = new Map<string, string>();
  const acumulado = new Map<string, { contatos: number; interacoes: number; soma: number; comScore: number; ultima: number }>();

  for (const contato of contacts) {
    const empresaId = contato.company_id;
    if (!empresaId || !empresaPorId.has(empresaId)) continue;
    empresaDoContato.set(contato.id, empresaId);

    const atual = acumulado.get(empresaId) ?? { contatos: 0, interacoes: 0, soma: 0, comScore: 0, ultima: 0 };
    atual.contatos += 1;
    if (typeof contato.relationship_score === 'number') {
      atual.soma += contato.relationship_score;
      atual.comScore += 1;
    }
    acumulado.set(empresaId, atual);
  }

  for (const interacao of interactions) {
    const contatoId = interacao.contact_id;
    if (!contatoId) continue;
    const empresaId = empresaDoContato.get(contatoId);
    if (!empresaId) continue;

    const atual = acumulado.get(empresaId);
    if (!atual) continue;
    atual.interacoes += 1;
    const quando = interacao.created_at ? new Date(interacao.created_at).getTime() : 0;
    if (quando > atual.ultima) atual.ultima = quando;
  }

  return [...acumulado.entries()]
    .map(([empresaId, dados]) => {
      const empresa = empresaPorId.get(empresaId)!;
      return {
        id: empresaId,
        name: (empresa.nome_crm ?? '').trim() || 'Empresa sem nome',
        contactCount: dados.contatos,
        interactionCount: dados.interacoes,
        averageScore: dados.comScore > 0 ? Math.round(dados.soma / dados.comScore) : 0,
        lastInteraction: dados.ultima > 0 ? new Date(dados.ultima) : null,
      };
    })
    .sort((a, b) =>
      b.interactionCount - a.interactionCount ||
      b.contactCount - a.contactCount ||
      b.averageScore - a.averageScore)
    .slice(0, limite);
}
