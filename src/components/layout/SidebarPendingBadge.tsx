import { SidebarMenuBadge } from '@/components/ui/sidebar';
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
