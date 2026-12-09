import { useState } from 'react';
import { Webhook } from 'lucide-react';
import { Badge } from '@/components/ui/badge';
import { Button } from '@/components/ui/button';
import { Card, CardContent, CardHeader, CardTitle } from '@/components/ui/card';
import { Skeleton } from '@/components/ui/skeleton';
import { urlResumida, useWebhooksSaida } from '@/hooks/useWebhooksSaida';
import { NovoWebhookDialog } from './NovoWebhookDialog';

const formatarData = (iso: string | null) => (iso ? new Date(iso).toLocaleString('pt-BR') : 'nunca');

export function WebhooksPanel() {
  const webhooks = useWebhooksSaida();
  const [novo, setNovo] = useState(false);

  return (
    <div className="space-y-4">
      <div className="flex items-center justify-between gap-2">
        <p className="text-sm text-muted-foreground">Avisos automáticos enviados a outros sistemas quando algo acontece no SINGU.</p>
        <Button onClick={() => setNovo(true)}><Webhook className="mr-2 h-4 w-4" /> Novo webhook</Button>
      </div>

      {webhooks.isLoading && <div className="space-y-3">{[0, 1, 2].map((i) => <Skeleton key={i} className="h-24 w-full" />)}</div>}
      {webhooks.isError && (
        <div role="alert" className="rounded-md border border-destructive/40 p-4 text-sm text-destructive">
          Não foi possível carregar os webhooks.{' '}
          <Button variant="link" className="h-auto p-0" onClick={() => void webhooks.refetch()}>Tentar de novo</Button>
        </div>
      )}
      {webhooks.isSuccess && webhooks.data.length === 0 && (
        <p className="rounded-md border border-dashed p-8 text-center text-sm text-muted-foreground">Nenhum webhook criado. Use “Novo webhook” para começar.</p>
      )}

      <div className="space-y-3">
        {(webhooks.data ?? []).map((w) => (
          <Card key={w.id}>
            <CardHeader className="pb-2">
              <CardTitle className="flex items-center justify-between gap-2 text-base">
                <span className="break-words">{w.name}</span>
                <Badge variant={w.is_active === false ? 'outline' : 'secondary'}>{w.is_active === false ? 'Inativo' : 'Ativo'}</Badge>
              </CardTitle>
            </CardHeader>
            <CardContent className="space-y-2 text-sm">
              <p className="break-all text-muted-foreground">{urlResumida(w.url)}</p>
              <div className="flex flex-wrap gap-1">{w.events.map((e) => <Badge key={e} variant="outline">{e}</Badge>)}</div>
              <p className="text-xs text-muted-foreground">
                Último disparo: {formatarData(w.last_triggered_at)} · Falhas: {w.failure_count ?? 0}
              </p>
            </CardContent>
          </Card>
        ))}
      </div>

      <NovoWebhookDialog aberto={novo} aoFechar={() => setNovo(false)} />
    </div>
  );
}
