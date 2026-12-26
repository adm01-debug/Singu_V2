/**
 * Conversão por perfil DISC, calculada dos contatos com perfil e dos negócios.
 * Convertido: tem negócio ganho ou está em estágio de cliente.
 * Perdido: não converteu e tem negócio perdido.
 */
import { isConvertedStage } from '@/domain/relationshipStages';

export interface ContatoComPerfil {
  id: string;
  behavior: unknown;
  relationship_stage: string | null;
}

export interface NegocioDoContato {
  contact_id: string | null;
  status: string | null;
  created_at: string | null;
  closed_at: string | null;
}

export interface ConversaoDoPerfil {
  disc_profile: 'D' | 'I' | 'S' | 'C';
  total_contacts: number;
  converted_count: number;
  lost_count: number;
  conversion_rate: number;
  average_sales_cycle_days: number | null;
}

const PERFIS = ['D', 'I', 'S', 'C'] as const;
const DIA_MS = 24 * 60 * 60 * 1000;

/** Perfil principal do contato; blend ("DI") conta no primeiro. */
function perfilPrincipal(behavior: unknown) {
  const dados = behavior as { discProfile?: unknown; disc?: unknown } | null;
  const valor = dados?.discProfile || dados?.disc;
  return typeof valor === 'string' ? PERFIS.find(p => p === valor.charAt(0).toUpperCase()) : undefined;
}

export function calcularConversaoPorDISC(
  contatos: ContatoComPerfil[],
  negocios: NegocioDoContato[],
): ConversaoDoPerfil[] {
  const ganhos = new Map<string, NegocioDoContato[]>();
  const comPerda = new Set<string>();
  for (const negocio of negocios) {
    if (!negocio.contact_id) continue;
    if (negocio.status === 'ganho' || negocio.status === 'won') {
      ganhos.set(negocio.contact_id, [...(ganhos.get(negocio.contact_id) ?? []), negocio]);
    } else if (negocio.status === 'perdido' || negocio.status === 'lost') {
      comPerda.add(negocio.contact_id);
    }
  }

  return PERFIS.map(perfil => {
    const doPerfil = contatos.filter(c => perfilPrincipal(c.behavior) === perfil);
    let convertidos = 0;
    let perdidos = 0;
    const ciclos: number[] = [];
    for (const contato of doPerfil) {
      const ganhosDoContato = ganhos.get(contato.id) ?? [];
      if (ganhosDoContato.length > 0 || isConvertedStage(contato.relationship_stage)) convertidos += 1;
      else if (comPerda.has(contato.id)) perdidos += 1;
      for (const { created_at, closed_at } of ganhosDoContato) {
        if (created_at && closed_at) {
          ciclos.push(Math.max(0, (new Date(closed_at).getTime() - new Date(created_at).getTime()) / DIA_MS));
        }
      }
    }
    return {
      disc_profile: perfil,
      total_contacts: doPerfil.length,
      converted_count: convertidos,
      lost_count: perdidos,
      conversion_rate: doPerfil.length > 0 ? (convertidos / doPerfil.length) * 100 : 0,
      average_sales_cycle_days: ciclos.length > 0
        ? Math.round(ciclos.reduce((soma, dias) => soma + dias, 0) / ciclos.length)
        : null,
    };
  })
    .filter(m => m.total_contacts > 0)
    .sort((a, b) => b.conversion_rate - a.conversion_rate || b.total_contacts - a.total_contacts);
}
