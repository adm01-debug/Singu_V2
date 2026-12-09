import { useState } from 'react';
import { useNavigate } from 'react-router-dom';
import { AlertCircle, Bell, BellOff, Check, CheckCheck, Loader2 } from 'lucide-react';
import { Badge } from '@/components/ui/badge';
import { Button } from '@/components/ui/button';
import { Card, CardContent, CardDescription, CardHeader, CardTitle } from '@/components/ui/card';
import { Skeleton } from '@/components/ui/skeleton';
import {
  AlertDialog,
  AlertDialogAction,
  AlertDialogCancel,
  AlertDialogContent,
  AlertDialogDescription,
  AlertDialogFooter,
  AlertDialogHeader,
  AlertDialogTitle,
} from '@/components/ui/alert-dialog';
import { useNotificacoesLista } from '@/hooks/useNotificacoesLista';
import {
  filtrarNotificacoes,
  linkInternoSeguro,
  rotuloTipoNotificacao,
  type FiltroNotificacao,
} from '@/hooks/notificacoesEventosRegras';
import { cn } from '@/lib/utils';

function formatarData(iso: string | null): string {
  if (!iso) return '';
  return new Date(iso).toLocaleString('pt-BR', { dateStyle: 'short', timeStyle: 'short' });
}

/**
 * Lista de notificações do usuário (tabela notifications) com "marcar como lida"
 * individual (RPC mark_notification_read) e em lote (RPC mark_all_notifications_read).
 *
 * Ponto de encaixe: em src/pages/Notificacoes.tsx, logo antes de <SmartRemindersPanel />.
 */
export function NotificacoesListaCard() {
  const navigate = useNavigate();
  const [filtro, setFiltro] = useState<FiltroNotificacao>('todas');
  const [confirmarTodas, setConfirmarTodas] = useState(false);
  const n = useNotificacoesLista();
  const visiveis = filtrarNotificacoes(n.lista, filtro);

  return (
    <Card>
      <CardHeader className="flex flex-col gap-3 sm:flex-row sm:items-start sm:justify-between">
        <div>
          <CardTitle className="flex items-center gap-2">
            <Bell className="h-5 w-5 text-primary" />
            Suas notificações
            {n.naoLidas > 0 && <Badge variant="destructive">{n.naoLidas}</Badge>}
          </CardTitle>
          <CardDescription>As 100 mais recentes. Marque como lida para tirar do contador.</CardDescription>
        </div>
        <div className="flex flex-wrap gap-2">
          <Button
            size="sm"
            variant={filtro === 'todas' ? 'default' : 'outline'}
            onClick={() => setFiltro('todas')}
          >
            Todas
          </Button>
          <Button
            size="sm"
            variant={filtro === 'nao_lidas' ? 'default' : 'outline'}
            onClick={() => setFiltro('nao_lidas')}
          >
            Não lidas
          </Button>
          <Button
            size="sm"
            variant="secondary"
            disabled={n.naoLidas === 0 || n.marcandoTodas}
            onClick={() => setConfirmarTodas(true)}
          >
            {n.marcandoTodas ? <Loader2 className="mr-2 h-4 w-4 animate-spin" /> : <CheckCheck className="mr-2 h-4 w-4" />}
            Marcar todas como lidas
          </Button>
        </div>
      </CardHeader>
      <CardContent className="space-y-2">
        {n.carregando && (
          <div className="space-y-2">
            <Skeleton className="h-16 w-full" />
            <Skeleton className="h-16 w-full" />
            <Skeleton className="h-16 w-full" />
          </div>
        )}
        {!n.carregando && n.erro && (
          <div className="flex items-center justify-between gap-3 rounded-md border border-destructive/40 bg-destructive/10 p-3 text-sm text-destructive">
            <span className="flex items-center gap-2">
              <AlertCircle className="h-4 w-4" />
              Não foi possível carregar as notificações.
            </span>
            <Button size="sm" variant="outline" onClick={n.recarregar}>Tentar de novo</Button>
          </div>
        )}
        {!n.carregando && !n.erro && visiveis.length === 0 && (
          <div className="flex flex-col items-center gap-2 py-8 text-center text-muted-foreground">
            <BellOff className="h-8 w-8" />
            <p className="text-sm">
              {filtro === 'nao_lidas' ? 'Nenhuma notificação não lida.' : 'Você ainda não recebeu notificações.'}
            </p>
          </div>
        )}
        {visiveis.map((item) => {
          const link = linkInternoSeguro(item.action_url);
          const marcando = n.marcandoUma === item.id;
          return (
            <div
              key={item.id}
              className={cn(
                'flex items-start justify-between gap-3 rounded-md border p-3',
                item.is_read ? 'bg-background' : 'border-primary/30 bg-primary/5',
              )}
            >
              <div className="min-w-0 space-y-1">
                <div className="flex flex-wrap items-center gap-2">
                  <span className={cn('text-sm', item.is_read ? 'text-foreground' : 'font-semibold text-foreground')}>
                    {item.title}
                  </span>
                  <Badge variant="outline">{rotuloTipoNotificacao(item.type)}</Badge>
                </div>
                {item.message && <p className="text-sm text-muted-foreground">{item.message}</p>}
                <p className="text-xs text-muted-foreground">{formatarData(item.created_at)}</p>
              </div>
              <div className="flex shrink-0 gap-2">
                {link && (
                  <Button size="sm" variant="outline" onClick={() => navigate(link)}>
                    Abrir
                  </Button>
                )}
                {!item.is_read && (
                  <Button
                    size="sm"
                    variant="ghost"
                    disabled={marcando}
                    onClick={() => n.marcarUma(item.id)}
                    aria-label="Marcar como lida"
                  >
                    {marcando ? <Loader2 className="h-4 w-4 animate-spin" /> : <Check className="h-4 w-4" />}
                  </Button>
                )}
              </div>
            </div>
          );
        })}
      </CardContent>

      <AlertDialog open={confirmarTodas} onOpenChange={setConfirmarTodas}>
        <AlertDialogContent>
          <AlertDialogHeader>
            <AlertDialogTitle>Marcar todas como lidas?</AlertDialogTitle>
            <AlertDialogDescription>
              {n.naoLidas === 1
                ? '1 notificação não lida será marcada como lida.'
                : `${n.naoLidas} notificações não lidas serão marcadas como lidas.`}
            </AlertDialogDescription>
          </AlertDialogHeader>
          <AlertDialogFooter>
            <AlertDialogCancel>Cancelar</AlertDialogCancel>
            <AlertDialogAction onClick={() => n.marcarTodas()}>Confirmar</AlertDialogAction>
          </AlertDialogFooter>
        </AlertDialogContent>
      </AlertDialog>
    </Card>
  );
}
