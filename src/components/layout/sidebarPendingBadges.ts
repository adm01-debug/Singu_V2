import type { ComponentType } from 'react';
import {
  AprovacoesPendentesBadge,
  NotificacoesPendentesBadge,
  TarefasAtrasadasBadge,
} from './SidebarPendingBadge';

/**
 * Badge por rota do menu. Mapa em arquivo separado de propósito: junto dos
 * componentes, o export de objeto cai em react-refresh/only-export-components
 * (eslint.config.js:46, `--max-warnings=0` no CI).
 */
export const SIDEBAR_PENDING_BADGES: Record<string, ComponentType> = {
  '/tarefas': TarefasAtrasadasBadge,
  '/aprovacoes-follow-up': AprovacoesPendentesBadge,
  '/notificacoes': NotificacoesPendentesBadge,
};
