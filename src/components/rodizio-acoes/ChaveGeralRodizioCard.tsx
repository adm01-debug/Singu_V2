import { Loader2, Power } from 'lucide-react';
import { Alert, AlertDescription } from '@/components/ui/alert';
import { Badge } from '@/components/ui/badge';
import {
  AlertDialog, AlertDialogAction, AlertDialogCancel, AlertDialogContent, AlertDialogDescription,
  AlertDialogFooter, AlertDialogHeader, AlertDialogTitle, AlertDialogTrigger,
} from '@/components/ui/alert-dialog';
import { Button } from '@/components/ui/button';
import { Card, CardContent, CardHeader, CardTitle } from '@/components/ui/card';
import { Skeleton } from '@/components/ui/skeleton';
import { textoConfirmacaoLiberado } from '@/hooks/rodizioLiberado.regras';
import { useDefinirRodizioLiberado, useRodizioLiberado } from '@/hooks/useRodizioLiberado';

export function ChaveGeralRodizioCard() {
  const estado = useRodizioLiberado();
  const definir = useDefinirRodizioLiberado();
  const ligado = estado.data === true;

  return (
    <Card>
      <CardHeader><CardTitle className="flex items-center gap-2 text-base"><Power className="h-4 w-4" /> Chave geral do rodízio automático</CardTitle></CardHeader>
      <CardContent className="space-y-3">
        <p className="text-sm text-muted-foreground">
          Liga ou desliga todas as rodadas automáticas de uma vez. Com a chave desligada, as rodadas ficam travadas, mas as ações manuais desta página continuam funcionando.
        </p>
        {estado.isLoading && <Skeleton className="h-9 w-48" />}
        {estado.isError && <Alert variant="destructive"><AlertDescription>Não foi possível ler o estado atual da chave.</AlertDescription></Alert>}
        {estado.isSuccess && (
          <div className="flex flex-wrap items-center gap-3">
            <Badge variant={ligado ? 'default' : 'secondary'}>{ligado ? 'Ligado' : 'Desligado'}</Badge>
            <AlertDialog>
              <AlertDialogTrigger asChild>
                <Button size="sm" variant={ligado ? 'outline' : 'default'} disabled={definir.isPending}>
                  {definir.isPending && <Loader2 className="mr-1 h-4 w-4 animate-spin" />}{ligado ? 'Desligar' : 'Ligar'}
                </Button>
              </AlertDialogTrigger>
              <AlertDialogContent>
                <AlertDialogHeader>
                  <AlertDialogTitle>{ligado ? 'Desligar o rodízio automático?' : 'Ligar o rodízio automático?'}</AlertDialogTitle>
                  <AlertDialogDescription>{textoConfirmacaoLiberado(!ligado)}</AlertDialogDescription>
                </AlertDialogHeader>
                <AlertDialogFooter>
                  <AlertDialogCancel>Cancelar</AlertDialogCancel>
                  <AlertDialogAction onClick={() => definir.mutate(!ligado)}>Confirmar</AlertDialogAction>
                </AlertDialogFooter>
              </AlertDialogContent>
            </AlertDialog>
          </div>
        )}
      </CardContent>
    </Card>
  );
}
