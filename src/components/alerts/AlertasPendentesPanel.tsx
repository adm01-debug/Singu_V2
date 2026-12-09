import { useState } from 'react';
import { format } from 'date-fns';
import { ptBR } from 'date-fns/locale';
import { BellRing, CheckCheck } from 'lucide-react';
import { Button } from '@/components/ui/button';
import { Badge } from '@/components/ui/badge';
import { Checkbox } from '@/components/ui/checkbox';
import { Card, CardContent, CardHeader, CardTitle } from '@/components/ui/card';
import { Skeleton } from '@/components/ui/skeleton';
import { alternarSelecao, useAlertasPendentes, useResolverAlertasEmLote, validarLote } from '@/hooks/useAlertasPendentes';

export function AlertasPendentesPanel() {
  const { data: alertas = [], isLoading, isError, refetch } = useAlertasPendentes();
  const resolver = useResolverAlertasEmLote();
  const [sel, setSel] = useState<string[]>([]);

  const ids = alertas.map((a) => a.id);
  const todos = ids.length > 0 && sel.length === ids.length;
  const resolverSelecionados = () => {
    if (validarLote(sel)) return;
    resolver.mutate(sel, { onSuccess: () => setSel([]) });
  };

  return (
    <Card>
      <CardHeader className="flex flex-row items-center justify-between space-y-0">
        <CardTitle className="flex items-center gap-2 text-base"><BellRing className="h-4 w-4" /> Alertas pendentes ({alertas.length})</CardTitle>
        <Button size="sm" onClick={resolverSelecionados} disabled={sel.length === 0 || resolver.isPending}>
          <CheckCheck className="mr-1 h-4 w-4" /> Resolver {sel.length > 0 ? `(${sel.length})` : 'selecionados'}
        </Button>
      </CardHeader>
      <CardContent className="space-y-2">
        {isLoading && <Skeleton className="h-20 w-full" />}
        {isError && (
          <p className="text-sm text-destructive">
            Não foi possível carregar os alertas.{' '}
            <button className="underline" onClick={() => refetch()}>Tentar de novo</button>
          </p>
        )}
        {!isLoading && !isError && alertas.length === 0 && <p className="text-sm text-muted-foreground">Nenhum alerta pendente. Tudo em dia.</p>}
        {alertas.length > 0 && (
          <label className="flex items-center gap-2 text-xs text-muted-foreground">
            <Checkbox checked={todos} onCheckedChange={(c) => setSel(c ? ids : [])} aria-label="Selecionar todos" /> Selecionar todos
          </label>
        )}
        <ul className="space-y-2">
          {alertas.map((a) => (
            <li key={a.id} className="flex items-start gap-3 rounded-md border p-3">
              <Checkbox checked={sel.includes(a.id)} onCheckedChange={() => setSel((s) => alternarSelecao(s, a.id))} aria-label={`Selecionar ${a.title}`} />
              <div className="min-w-0 flex-1">
                <div className="flex flex-wrap items-center gap-2">
                  <span className="text-sm font-medium">{a.title}</span>
                  {a.priority && <Badge variant="outline">{a.priority}</Badge>}
                  <span className="text-xs text-muted-foreground">{a.created_at ? format(new Date(a.created_at), "dd 'de' MMM, HH:mm", { locale: ptBR }) : ''}</span>
                </div>
                <p className="text-sm text-muted-foreground">{a.message}</p>
              </div>
            </li>
          ))}
        </ul>
      </CardContent>
    </Card>
  );
}
