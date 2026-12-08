import { SidebarGroupLabel, SidebarMenuBadge } from '@/components/ui/sidebar';
import { cn } from '@/lib/utils';
import { useOverdueTasks } from '@/hooks/useTasks';
import { useFollowUpApprovals } from '@/hooks/useFollowUpApprovals';
import { useSmartNotifications } from '@/hooks/useSmartNotifications';

/**
 * UX-012: contador de pendência no item do menu.
 *
 * Um componente-folha por item, cada um com o hook que a tela daquele item já
 * usa — nenhuma consulta nova e nenhum dado novo. Folha de propósito: o
 * `setInterval` de 60s de useSmartNotifications re-renderiza só o badge, não a
 * árvore memoizada do AppSidebar.
 *
 * Nunca renderiza "0": sem pendência (ou com consulta falhando, que nestes
 * hooks volta como lista vazia) não aparece nada. Badge ausente não afirma
 * "está tudo em dia" — um "0" afirmaria.
 */
function PendingBadge({ count, label, tone }: { count: number; label: string; tone: 'alerta' | 'neutro' }) {
  if (count <= 0) return null;
  return (
    <SidebarMenuBadge
      aria-label={label}
      className={cn(
        'top-1/2 -translate-y-1/2',
        tone === 'alerta' ? 'bg-destructive/15 text-destructive' : 'bg-primary/15 text-primary',
      )}
    >
      {count > 9 ? '9+' : count}
    </SidebarMenuBadge>
  );
}

function SectionPendingTotal({ count, label, tone }: { count: number; label: string; tone: 'alerta' | 'neutro' }) {
  if (count <= 0) return null;
  return (
    <SidebarGroupLabel
      aria-label={label}
      className={cn(
        'ml-auto h-4 min-w-4 rounded-full px-1 text-center text-[10px] leading-4 font-medium pointer-events-none',
        tone === 'alerta' ? 'bg-destructive/15 text-destructive' : 'bg-primary/15 text-primary',
      )}
    >
      {count > 99 ? '99+' : count}
    </SidebarGroupLabel>
  );
}

/**
 * PD-12.3b: total de pendências por seção, exibido ao lado do nome do grupo
 * mesmo com a seção recolhida. Reaproveita os mesmos hooks dos badges por item
 * — um único ponto de consulta para as três rotas com pendência.
 */
export function SectionPendingTotalBadge({ urls, tone }: { urls: string[]; tone: 'alerta' | 'neutro' }) {
  const tarefas = useOverdueTasks();
  const aprovacoes = useFollowUpApprovals();
  const notificacoes = useSmartNotifications();
  const counts: Record<string, { total: number; isLoading: boolean }> = {
    '/tarefas': { total: tarefas.data?.length ?? 0, isLoading: tarefas.isLoading },
    '/aprovacoes-follow-up': { total: aprovacoes.data?.length ?? 0, isLoading: aprovacoes.isLoading },
    '/notificacoes': { total: notificacoes.unreadCount, isLoading: notificacoes.isLoading },
  };
  const total = urls.reduce((sum, url) => sum + (counts[url] && !counts[url].isLoading ? counts[url].total : 0), 0);
  return <SectionPendingTotal count={total} tone={tone} label={`${total} pendência(s) nesta seção`} />;
}

export function TarefasAtrasadasBadge() {
  const { data, isLoading } = useOverdueTasks();
  const total = isLoading ? 0 : (data?.length ?? 0);
  return <PendingBadge count={total} tone="alerta" label={`${total} tarefa(s) atrasada(s)`} />;
}

export function AprovacoesPendentesBadge() {
  const { data, isLoading } = useFollowUpApprovals();
  const total = isLoading ? 0 : (data?.length ?? 0);
  return <PendingBadge count={total} tone="neutro" label={`${total} follow-up(s) aguardando aprovação`} />;
}

export function NotificacoesPendentesBadge() {
  const { unreadCount, isLoading } = useSmartNotifications();
  const total = isLoading ? 0 : unreadCount;
  return <PendingBadge count={total} tone="neutro" label={`${total} notificação(ões) não lida(s)`} />;
}
