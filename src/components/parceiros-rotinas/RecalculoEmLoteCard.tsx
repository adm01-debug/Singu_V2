import { Loader2, RefreshCw } from 'lucide-react';
import {
  AlertDialog, AlertDialogAction, AlertDialogCancel, AlertDialogContent, AlertDialogDescription,
  AlertDialogFooter, AlertDialogHeader, AlertDialogTitle, AlertDialogTrigger,
} from '@/components/ui/alert-dialog';
import { Button } from '@/components/ui/button';
import { Card, CardContent, CardHeader, CardTitle } from '@/components/ui/card';
import { ResultadoRotina } from '@/components/admin/ResultadoRotina';
import { useRecalcularEmLote } from '@/hooks/useParceirosRotinas';
import type { TipoParceiroRotina } from '@/hooks/parceirosRotinasRegras';

const TEXTOS: Record<TipoParceiroRotina, { titulo: string; plural: string }> = {
  fornecedor: { titulo: 'Recalcular score de todos os fornecedores', plural: 'fornecedores' },
  transportadora: { titulo: 'Recalcular score de todas as transportadoras', plural: 'transportadoras' },
};

export function RecalculoEmLoteCard({ tipo }: { tipo: TipoParceiroRotina }) {
  const recalcular = useRecalcularEmLote(tipo);
  const { titulo, plural } = TEXTOS[tipo];

  return (
    <Card>
      <CardHeader><CardTitle className="text-base">{titulo}</CardTitle></CardHeader>
      <CardContent className="space-y-3">
        <p className="text-sm text-muted-foreground">
          Refaz o score, a classificação e a tendência de cada um dos {plural} que já tem avaliação, pelos pesos configurados.
          Cada execução grava um novo ponto no histórico de score. Quem não tem avaliação não é alterado.
        </p>
        <AlertDialog>
          <AlertDialogTrigger asChild>
            <Button size="sm" disabled={recalcular.isPending}>
              {recalcular.isPending ? <Loader2 className="mr-1 h-4 w-4 animate-spin" /> : <RefreshCw className="mr-1 h-4 w-4" />}Recalcular todos
            </Button>
          </AlertDialogTrigger>
          <AlertDialogContent>
            <AlertDialogHeader>
              <AlertDialogTitle>Recalcular o score de todos os {plural}?</AlertDialogTitle>
              <AlertDialogDescription>
                Os scores atuais serão sobrescritos e um novo registro de histórico será criado para cada parceiro avaliado. Exige administrador com MFA ativa.
              </AlertDialogDescription>
            </AlertDialogHeader>
            <AlertDialogFooter>
              <AlertDialogCancel>Cancelar</AlertDialogCancel>
              <AlertDialogAction onClick={() => recalcular.mutate()}>Recalcular</AlertDialogAction>
            </AlertDialogFooter>
          </AlertDialogContent>
        </AlertDialog>
        {recalcular.data && <ResultadoRotina nome={titulo} resultado={recalcular.data.resultado} ms={recalcular.data.ms} />}
      </CardContent>
    </Card>
  );
}
