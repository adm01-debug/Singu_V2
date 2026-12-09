import { useState } from 'react';
import { Loader2 } from 'lucide-react';
import { Card, CardContent, CardDescription, CardHeader, CardTitle } from '@/components/ui/card';
import { Badge } from '@/components/ui/badge';
import { Button } from '@/components/ui/button';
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
import { useResolverViolacaoSla, useViolacoesSlaAbertas } from '@/hooks/useQualidadeOperacao';

export function SlaViolacoesCard() {
  const { data, isLoading, isError, refetch } = useViolacoesSlaAbertas();
  const resolver = useResolverViolacaoSla();
  const [alvoId, setAlvoId] = useState<string | null>(null);

  const confirmar = () => {
    if (alvoId) resolver.mutate(alvoId);
    setAlvoId(null);
  };

  return (
    <Card>
      <CardHeader>
        <CardTitle>Violações de SLA em aberto</CardTitle>
        <CardDescription>Marque como resolvida só depois de tratar o atraso.</CardDescription>
      </CardHeader>
      <CardContent className="space-y-2">
        {isLoading && <Skeleton className="h-16 w-full" />}
        {isError && (
          <div className="flex items-center gap-3 text-sm text-destructive">
            Não foi possível carregar as violações.
            <Button size="sm" variant="outline" onClick={() => void refetch()}>
              Tentar de novo
            </Button>
          </div>
        )}
        {!isLoading && !isError && data?.length === 0 && (
          <p className="text-sm text-muted-foreground">Nenhuma violação de SLA em aberto.</p>
        )}
        {data?.map((v) => (
          <div key={v.id} className="flex flex-wrap items-center gap-2 text-sm">
            <Badge variant="secondary">{v.entity_type}</Badge>
            <span className="flex-1">Prazo era {new Date(v.expected_at).toLocaleString('pt-BR')}</span>
            {(v.escalation_level ?? 0) > 0 && <Badge variant="destructive">Escalonada nível {v.escalation_level}</Badge>}
            <Button size="sm" variant="outline" disabled={resolver.isPending} onClick={() => setAlvoId(v.id)}>
              {resolver.isPending && resolver.variables === v.id && <Loader2 className="mr-1 h-4 w-4 animate-spin" />}
              Resolver
            </Button>
          </div>
        ))}
      </CardContent>
      <AlertDialog open={alvoId !== null} onOpenChange={(aberto) => !aberto && setAlvoId(null)}>
        <AlertDialogContent>
          <AlertDialogHeader>
            <AlertDialogTitle>Marcar violação como resolvida?</AlertDialogTitle>
            <AlertDialogDescription>Ela sai da lista de pendências e a data de resolução fica registrada agora.</AlertDialogDescription>
          </AlertDialogHeader>
          <AlertDialogFooter>
            <AlertDialogCancel>Cancelar</AlertDialogCancel>
            <AlertDialogAction onClick={confirmar}>Resolver</AlertDialogAction>
          </AlertDialogFooter>
        </AlertDialogContent>
      </AlertDialog>
    </Card>
  );
}
