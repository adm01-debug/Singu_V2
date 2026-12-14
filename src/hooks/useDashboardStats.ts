import { useMemo } from 'react';
import { startOfWeek, endOfWeek, subWeeks } from 'date-fns';
import type { Tables } from '@/integrations/supabase/types';
import { calcularTopCompanies, type TopCompany } from './dashboard/topCompanies';
import type { InteractionTotals } from './useDashboardInteractions';
import { closingScoreWeight } from '@/domain/relationshipStages';

type Contact = Tables<'contacts'>;
type Company = Tables<'companies'>;
type Interaction = Tables<'interactions'>;

interface TopContact {
  id: string;
  firstName: string;
  lastName: string;
  avatar: string | null;
  companyName: string;
  role: string;
  relationshipScore: number;
  sentiment: string;
  interactionCount: number;
  lastInteraction: Date | null;
  lastInteractionSummary?: string;
}

interface RecentActivity {
  id: string;
  entityName: string;
  description: string;
  createdAt: Date;
  type: string;
  contactId: string;
}

export interface DashboardStats {
  totalCompanies: number;
  totalContacts: number;
  weeklyInteractions: number;
  averageScore: number;
  averageClosingScore: number;
  companyChange: string;
  contactChange: string;
  interactionChange: string;
  scoreChange: string;
  topContacts: TopContact[];
  topCompanies: TopCompany[];
  recentActivities: RecentActivity[];
  interactionSparkline: number[];
  loading: boolean;
}


interface UseDashboardStatsParams {
  contacts: Contact[];
  companies: Company[];
  interactions: Interaction[];
  loading: boolean;
  /** Total real de empresas do servidor (independente de quantas foram carregadas em memória). */
  totalCompanies?: number;
  /** FRON-003: contagens reais por semana, quando o servidor já respondeu. */
  interactionTotals?: InteractionTotals | null;
  /** FRON-003: ranking de empresas agregado no servidor. */
  topCompaniesServidor?: TopCompany[] | null;
}

export function useDashboardStats({
  contacts = [],
  companies = [],
  interactions = [],
  loading = true,
  totalCompanies,
  interactionTotals = null,
  topCompaniesServidor = null,
}: UseDashboardStatsParams = {} as UseDashboardStatsParams): DashboardStats {
  const stats = useMemo(() => {
    if (loading) {
      return {
        totalCompanies: 0,
        totalContacts: 0,
        weeklyInteractions: 0,
        averageScore: 0,
        averageClosingScore: 0,
        companyChange: '',
        contactChange: '',
        interactionChange: '',
        scoreChange: '',
        topContacts: [],
        topCompanies: [],
        recentActivities: [],
        interactionSparkline: [],
        loading: true,
      };
    }


    const now = new Date();
    const thisWeekStart = startOfWeek(now, { weekStartsOn: 1 });
    const thisWeekEnd = endOfWeek(now, { weekStartsOn: 1 });
    const lastWeekStart = subWeeks(thisWeekStart, 1);
    const lastWeekEnd = subWeeks(thisWeekEnd, 1);
    const thisMonthStart = new Date(now.getFullYear(), now.getMonth(), 1);

    const companiesThisMonth = companies.filter(c => 
      new Date(c.created_at ?? 0) >= thisMonthStart
    ).length;
    
    const contactsThisMonth = contacts.filter(c => 
      new Date(c.created_at ?? 0) >= thisMonthStart
    ).length;

    // FRON-003: `interactions` traz só a primeira página (50 linhas). Quando o
    // servidor já contou, o número exato dele manda; senão cai no que foi carregado.
    const thisWeekInteractions = interactionTotals
      ? interactionTotals.thisWeek
      : interactions.filter(i => {
          const date = new Date(i.created_at ?? 0);
          return date >= thisWeekStart && date <= thisWeekEnd;
        }).length;

    const lastWeekInteractions = interactionTotals
      ? interactionTotals.lastWeek
      : interactions.filter(i => {
          const date = new Date(i.created_at ?? 0);
          return date >= lastWeekStart && date <= lastWeekEnd;
        }).length;

    const interactionDiff = thisWeekInteractions - lastWeekInteractions;

    // Real sparkline: count interactions per week for last 7 weeks
    const interactionSparkline: number[] = interactionTotals ? [...interactionTotals.sparkline] : [];
    for (let w = 6; w >= 0 && !interactionTotals; w--) {
      const wStart = subWeeks(thisWeekStart, w);
      const wEnd = subWeeks(thisWeekEnd, w);
      const count = interactions.filter(i => {
        const d = new Date(i.created_at ?? 0);
        return d >= wStart && d <= wEnd;
      }).length;
      interactionSparkline.push(count);
    }
    const scoresWithValue = contacts.filter(c => c.relationship_score !== null && c.relationship_score !== undefined);
    const avgScore = scoresWithValue.length > 0
      ? Math.round(scoresWithValue.reduce((sum, c) => sum + (c.relationship_score || 0), 0) / scoresWithValue.length)
      : 0;

    // HF-07: a variacao do score era o texto fixo '+0% vs mes anterior'. Nao
    // existe historico de score no banco, entao a comparacao honesta e entre a
    // carteira que ja existia no mes anterior (created_at) e a atual: mostra se
    // a media subiu, caiu ou ficou estavel em vez de afirmar zero sempre.
    const mesAnteriorFim = new Date(now.getFullYear(), now.getMonth(), 0, 23, 59, 59, 999);
    const scoresAnteriores = scoresWithValue.filter(c => c.created_at && new Date(c.created_at) <= mesAnteriorFim);
    const avgScoreAnterior = scoresAnteriores.length > 0
      ? Math.round(scoresAnteriores.reduce((sum, c) => sum + (c.relationship_score || 0), 0) / scoresAnteriores.length)
      : null;
    const scoreChange = avgScoreAnterior === null || scoresWithValue.length === 0
      ? 'Sem historico'
      : avgScore === avgScoreAnterior
        ? '+0% vs mes anterior'
        : `${avgScore > avgScoreAnterior ? '+' : ''}${Math.round(((avgScore - avgScoreAnterior) / avgScoreAnterior) * 100)}% vs mes anterior`;

    // Calculo de Score de Fechamento (estimado para o dashboard)
    const closingScores = contacts
      .filter(c => c.relationship_score !== null && c.relationship_score !== undefined)
      .map(c => {
        // Peso do estágio real do funil (CLOSING_STAGE_WEIGHTS) x score de relacionamento
        return (c.relationship_score || 0) * closingScoreWeight(c.relationship_stage);
      });
    
    const avgClosingScore = closingScores.length > 0
      ? Math.round(closingScores.reduce((sum, s) => sum + s, 0) / closingScores.length)
      : 0;


    const interactionCountByContact = new Map<string, number>();
    const latestInteractionByContact = new Map<string, string>();
    const interactionSummariesByContact = new Map<string, string>();

    for (const i of interactions) {
      if (!i.contact_id) continue;
      interactionCountByContact.set(i.contact_id, (interactionCountByContact.get(i.contact_id) || 0) + 1);
      const current = latestInteractionByContact.get(i.contact_id);
      if (!current || (i.created_at ?? '') > current) {
        latestInteractionByContact.set(i.contact_id, i.created_at ?? '');
        if (i.content || i.title) {
          interactionSummariesByContact.set(i.contact_id, i.content || i.title || '');
        }
      }
    }

    const companyMap = new Map(companies.map(c => [c.id, c]));

    const topContacts = [...contacts]
      .filter(c => {
        if (c.relationship_score === null) return false;
        const firstName = (c.first_name || '').trim();
        const lastName = (c.last_name || '').trim();
        if (!firstName || !lastName) return false;
        // Filter out placeholder/technical names
        const fullNameLower = `${firstName} ${lastName}`.toLowerCase();
        if (/sem\s*nome|null|undefined/i.test(fullNameLower)) return false;
        if (/^(test|whatsapp|contato|unknown|compras|posto|cliente|fornecedor)/i.test(firstName)) return false;
        if (/^(null|undefined|test|\d{10,})$/i.test(lastName)) return false;
        if (firstName.includes('@') || lastName.includes('@')) return false;
        if (/^\(\d+\)\s*\d+/.test(firstName)) return false;
        if (firstName.toLowerCase() === 'whatsapp' && /^\d+$/.test(lastName)) return false;
        // Filter company-like names (contain " - " pattern typical of branch names)
        if (/\s-\s/.test(fullNameLower) && fullNameLower.length > 30) return false;
        // Must have at least 2 vowels to be a real name
        const vowels = (fullNameLower.match(/[aeiouáéíóúâêîôûãõ]/gi) || []).length;
        if (vowels < 2) return false;
        return true;
      })
      .sort((a, b) => {
        const scoreA = a.relationship_score || 0;
        const scoreB = b.relationship_score || 0;
        // Estratégia: Priorizar Score Alto > Score Médio com Inatividade > Recência
        if (Math.abs(scoreB - scoreA) > 10) return scoreB - scoreA;
        const timeB = b.updated_at ? new Date(b.updated_at).getTime() : 0;
        const timeA = a.updated_at ? new Date(a.updated_at).getTime() : 0;
        return timeB - timeA;
      })
      .slice(0, 10) // Aumentado para 10 para alimentar melhor os widgets compactos
      .map(contact => {
        const company = contact.company_id ? companyMap.get(contact.company_id) : undefined;
        const latestDate = latestInteractionByContact.get(contact.id);
        
        return {
          id: contact.id,
          firstName: contact.first_name ?? '',
          lastName: contact.last_name ?? '',
          avatar: contact.avatar_url || '',
          companyName: company?.nome_crm || contact.role_title || '',
          role: contact.role || 'contact',
          relationshipScore: contact.relationship_score || 0,
          sentiment: contact.sentiment || 'neutral',
          interactionCount: interactionCountByContact.get(contact.id) || 0,
          lastInteraction: latestDate ? new Date(latestDate) : null,
          lastInteractionSummary: interactionSummariesByContact.get(contact.id) || contact.notes || '',
        };
      });

    const contactMap = new Map(contacts.map(c => [c.id, c]));

    // Helper: check if a name is a real human name (not technical/generic)
    const isRealName = (name: string): boolean => {
      if (!name || name.length < 3) return false;
      if (/^\(\d+\)/.test(name) || /^\d{6,}/.test(name)) return false;
      if (/^(whatsapp|mensagem|teste|contato|posto|cargo|unknown|admin|user)$/i.test(name.split(' ')[0])) return false;
      if (/[—–-]\s*editar$/i.test(name)) return false;
      if (name.includes('@')) return false;
      const vowels = (name.match(/[aeiouáéíóúâêîôûãõ]/gi) || []).length;
      return vowels >= 2;
    };

    const recentActivities = interactions
      .slice() // avoid mutating the memoized array from useInteractions
      .sort((a, b) => new Date(b.created_at ?? 0).getTime() - new Date(a.created_at ?? 0).getTime())
      .slice(0, 50) // cap before heavy per-item processing
      .map(interaction => {
        const contact = contactMap.get(interaction.contact_id ?? '');
        const rawName = contact
          ? `${contact.first_name} ${contact.last_name}`.trim()
          : null;
        const contactName = rawName && isRealName(rawName) ? rawName : null;
        // Extract name from title patterns like "Mensagem de João (WhatsApp)" or "Mensagem Enviada"
        // eslint-disable-next-line sonarjs/super-linear-regex -- regex verified non-catastrophic (no nested ambiguous quantifiers / bounded)
        const titleMatch = interaction.title?.match(/de\s+(.+?)(?:\s*\(|$)/)?.[1]?.trim();
        const cleanTitleMatch = titleMatch && isRealName(titleMatch) ? titleMatch : null;
        // For "Mensagem Enviada" type titles, try to use a cleaner description
        const isGenericTitle = /^Mensagem\s+Enviada/i.test(interaction.title || '');
        const displayName = contactName || cleanTitleMatch || (isGenericTitle ? 'Mensagem' : 'Contato');
        // Clean description: extract channel/type instead of repeating name
        const title = interaction.title || '';
        // eslint-disable-next-line sonarjs/super-linear-regex -- regex verified non-catastrophic (no nested ambiguous quantifiers / bounded)
        const channelMatch = title.match(/\(([^)]+)\)/)?.[1]; // e.g. "WhatsApp", "Email"
        let cleanDesc: string;
        if (channelMatch) {
          const typeLabel = interaction.type === 'message' ? 'Mensagem' : interaction.type === 'call' ? 'Ligação' : interaction.type === 'meeting' ? 'Reunião' : 'Interação';
          cleanDesc = `${typeLabel} via ${channelMatch}`;
        } else {
          try {
            const safeName = displayName.replace(/[.*+?^${}()|[\]\\]/g, '\\$&');
            cleanDesc = title.replace(new RegExp(`de\\s+${safeName}\\s*`, 'i'), '').trim() || title;
          } catch {
            cleanDesc = title;
          }
        }
        return {
          id: interaction.id,
          contactId: interaction.contact_id ?? '',
          entityName: displayName,
          description: cleanDesc,
          createdAt: new Date(interaction.created_at ?? 0),
          type: interaction.type ?? '',
        };
      })
      .filter(a => a.entityName !== 'Contato' && a.entityName !== 'Mensagem' && a.entityName !== 'Mensagem Enviada') // Remove unresolved generic entries
      .slice(0, 10); // Aumentado para 10 para melhor histórico no feed

    return {
      totalCompanies: totalCompanies ?? companies.length,
      totalContacts: contacts.length,
      weeklyInteractions: thisWeekInteractions,
      averageScore: avgScore,
      averageClosingScore: avgClosingScore,
      companyChange: companiesThisMonth > 0 ? `+${companiesThisMonth} este mês` : '~ Estável',
      contactChange: contactsThisMonth > 0 ? `+${contactsThisMonth} este mês` : '~ Estável',
      interactionChange: interactionDiff >= 0
        ? `+${interactionDiff} vs semana anterior`
        : `${interactionDiff} vs semana anterior`,
      scoreChange,
      topContacts,
      // CORE-052: ranking de empresas, sobre as mesmas listas ja carregadas.
      topCompanies: topCompaniesServidor && topCompaniesServidor.length > 0
        ? topCompaniesServidor
        : calcularTopCompanies(contacts, companies, interactions),
      recentActivities,
      interactionSparkline,
      loading: false,
    };

  }, [contacts, companies, interactions, loading, totalCompanies, interactionTotals, topCompaniesServidor]);

  return stats;
}
