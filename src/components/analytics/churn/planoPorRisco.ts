/**
 * REV-035: plano de acao gerado ao clicar na acao recomendada do painel de
 * risco de perda. Vive fora do componente porque exportar constante de um
 * arquivo de componente quebra o Fast Refresh (react-refresh/only-export-components)
 * e, com `--max-warnings=0` no CI, derruba o build.
 *
 * `priority` e `task_type` saem das CHECK constraints reais de public.tasks,
 * lidas no banco de producao (pgxfvjmuubtbowutlide) em 01/12/2026:
 *   tasks_priority_check:  low | medium | high | urgent
 *   tasks_task_type_check: todo | call | email | meeting | follow_up | proposal | other
 *
 * O prazo acompanha a urgencia que a propria frase de
 * useChurnPrediction.ts:162-170 anuncia ao usuario.
 */
export interface PlanoDeRisco {
  priority: string;
  task_type: string;
  dias: number;
}

export const PLANO_POR_RISCO: Record<string, PlanoDeRisco> = {
  critical: { priority: 'urgent', task_type: 'meeting', dias: 0 },
  high: { priority: 'high', task_type: 'call', dias: 7 },
  medium: { priority: 'medium', task_type: 'email', dias: 14 },
  low: { priority: 'low', task_type: 'follow_up', dias: 30 },
};
