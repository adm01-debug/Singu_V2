import { describe, expect, it } from 'vitest';
import {
  ALLOWED_TABLES,
  GLOBAL_READ_ONLY_TABLES,
  USER_RLS_READ_ONLY_TABLES,
} from '../../supabase/functions/external-data/tables.ts';
import { getRelationScope } from '../../supabase/functions/_shared/tenant-guard.ts';

/**
 * O proxy `external-data` injeta `.eq('user_id', userId)` em toda relacao que nao esteja
 * em GLOBAL_READ_ONLY_TABLES / USER_RLS_READ_ONLY_TABLES e nao tenha escopo de relacao
 * (`supabase/functions/external-data/index.ts:324`). Se a relacao nao tem a coluna
 * `user_id`, o filtro derruba a consulta e a tela fica sem dado (CORE-001/003/010/011).
 *
 * Esta lista foi conferida no banco de producao `pgxfvjmuubtbowutlide` em 01/12/2026:
 * nenhuma delas tem coluna `user_id`. As `vw_*`/`v_*` sao `security_invoker=true` e as
 * tabelas tem RLS ligada com policy propria, entao a RLS continua sendo o controle.
 */
const RELACOES_SEM_USER_ID = [
  'disc_profile_config',
  'email_logs',
  'inactivity_alerts',
  'nps_surveys',
  'v_daily_kpis',
  'vw_best_closing_moments',
  'vw_churn_risk_ranking',
  'vw_closing_score_alerts',
  'vw_closing_score_ranking',
  'vw_communication_dashboard',
  'vw_contact_social_media',
  'vw_contacts_completo',
  'vw_contacts_contato',
  'vw_contacts_full',
  'vw_deal_velocity_benchmark',
  'vw_deals_full',
  'vw_emotional_trend_by_contact',
  'vw_eq_dashboard',
  'vw_eq_evolution',
  'vw_interaction_timeline',
  'vw_leads_full',
  'vw_rapport_points',
  'vw_satisfaction_trend',
  'vw_search_contacts',
] as const;

describe('external-data: escopo de relacoes sem coluna user_id', () => {
  it.each(RELACOES_SEM_USER_ID)('%s nao recebe o filtro user_id do proxy', (relacao) => {
    const temEscopoDeRelacao = getRelationScope(relacao) !== null;
    const isentaDoFiltro =
      USER_RLS_READ_ONLY_TABLES.has(relacao) ||
      GLOBAL_READ_ONLY_TABLES.has(relacao) ||
      temEscopoDeRelacao;
    expect(isentaDoFiltro).toBe(true);
  });

  it('toda relacao da lista continua na allowlist do proxy', () => {
    const faltando = RELACOES_SEM_USER_ID.filter((r) => !ALLOWED_TABLES.includes(r));
    expect(faltando).toEqual([]);
  });

  it('as 9 relacoes filhas de contato/empresa seguem com escopo por FK, nao por user_id', () => {
    const filhas = [
      'contact_phones', 'contact_emails', 'contact_addresses', 'contact_social_media',
      'company_phones', 'company_emails', 'company_addresses', 'company_social_media',
      'company_cnaes',
    ];
    for (const t of filhas) {
      expect(getRelationScope(t), t).not.toBeNull();
      expect(USER_RLS_READ_ONLY_TABLES.has(t as never), t).toBe(false);
    }
  });
});
