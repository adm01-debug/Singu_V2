import { useState } from 'react';
import { Dialog, DialogContent, DialogDescription, DialogFooter, DialogHeader, DialogTitle, DialogTrigger } from '@/components/ui/dialog';
import { Button } from '@/components/ui/button';
import { Badge } from '@/components/ui/badge';
import { Skeleton } from '@/components/ui/skeleton';
import { Monitor, Smartphone, Tablet } from 'lucide-react';
import { useKnownDevices, type KnownDevice } from '@/hooks/useKnownDevices';

const formatador = new Intl.DateTimeFormat('pt-BR', { dateStyle: 'short', timeStyle: 'short' });

function iconeDoTipo(tipo: string | null) {
  if (tipo === 'mobile') return Smartphone;
  if (tipo === 'tablet') return Tablet;
  return Monitor;
}

function descricao(d: KnownDevice) {
  const partes = [d.browser, d.os].filter(Boolean);
  return partes.length ? partes.join(' · ') : 'Origem não identificada';
}

export function ActiveSessionsDialog() {
  const [open, setOpen] = useState(false);
  const { data: dispositivos, isLoading, isError, error, revogar, encerrarOutrasSessoes } = useKnownDevices(open);

  return (
    <Dialog open={open} onOpenChange={setOpen}>
      <DialogTrigger asChild>
        <Button variant="outline" size="sm">Ver Sessões</Button>
      </DialogTrigger>
      <DialogContent className="sm:max-w-lg">
        <DialogHeader>
          <DialogTitle>Dispositivos conectados</DialogTitle>
          <DialogDescription>
            Aparelhos que já acessaram esta conta. Revogar marca o aparelho e encerra todas as outras sessões
            (esta continua aberta). Elas caem quando o acesso atual expirar. Quem souber a senha consegue entrar
            de novo: se não reconhecer o aparelho, troque a senha.
          </DialogDescription>
        </DialogHeader>

        <div className="space-y-3 max-h-80 overflow-y-auto">
          {isLoading && (
            <>
              <Skeleton className="h-16 w-full" />
              <Skeleton className="h-16 w-full" />
            </>
          )}

          {isError && (
            <p className="text-sm text-destructive" role="alert">
              Não foi possível carregar os dispositivos: {(error as Error)?.message}
            </p>
          )}

          {!isLoading && !isError && dispositivos?.length === 0 && (
            <p className="text-sm text-muted-foreground">
              Nenhum dispositivo registrado ainda. O registro acontece no próximo acesso.
            </p>
          )}

          {dispositivos?.map((d) => {
            const Icone = iconeDoTipo(d.device_type);
            return (
              <div key={d.id} className="flex items-start justify-between gap-3 p-3 rounded-lg border border-border/50">
                <div className="flex gap-3 min-w-0">
                  <Icone className="w-5 h-5 mt-0.5 text-muted-foreground shrink-0" />
                  <div className="min-w-0 space-y-1">
                    <p className="font-medium truncate">{d.device_name || 'Dispositivo sem nome'}</p>
                    <p className="text-sm text-muted-foreground truncate">{descricao(d)}</p>
                    <p className="text-xs text-muted-foreground">
                      {d.last_seen_at ? `Último acesso: ${formatador.format(new Date(d.last_seen_at))}` : 'Sem data de acesso'}
                      {typeof d.login_count === 'number' ? ` · ${d.login_count} acesso(s)` : ''}
                    </p>
                  </div>
                </div>
                <div className="flex flex-col items-end gap-2 shrink-0">
                  {d.is_revoked ? (
                    <Badge variant="outline">Revogado</Badge>
                  ) : (
                    <>
                      {d.is_trusted && <Badge variant="secondary">Confiável</Badge>}
                      <Button
                        variant="ghost"
                        size="sm"
                        className="text-destructive hover:text-destructive"
                        onClick={() => revogar.mutate(d.id)}
                        disabled={revogar.isPending}
                      >
                        Revogar
                      </Button>
                    </>
                  )}
                </div>
              </div>
            );
          })}
        </div>

        <DialogFooter>
          <Button variant="ghost" onClick={() => setOpen(false)}>Fechar</Button>
          <Button
            variant="destructive"
            onClick={() => encerrarOutrasSessoes.mutate()}
            disabled={encerrarOutrasSessoes.isPending}
          >
            {encerrarOutrasSessoes.isPending ? 'Encerrando...' : 'Encerrar outras sessões'}
          </Button>
        </DialogFooter>
      </DialogContent>
    </Dialog>
  );
}
