import { Loader2, RefreshCw } from 'lucide-react';
import { Button } from '@/components/ui/button';
import {
  AlertDialog,
  AlertDialogAction,
  AlertDialogCancel,
  AlertDialogContent,
  AlertDialogDescription,
  AlertDialogFooter,
  AlertDialogHeader,
  AlertDialogTitle,
  AlertDialogTrigger,
} from '@/components/ui/alert-dialog';
import { useRecalcularHealthScores, useRecalcularRfmEmpresas } from '@/hooks/useRecalculoEmLote';

interface BotaoRecalculoProps {
  rotulo: string;
  titulo: string;
  descricao: string;
  pendente: boolean;
  onConfirmar: () => void;
}

/** Botao com confirmacao para rotinas de recalculo em lote (gravam no banco). */
function BotaoRecalculo({ rotulo, titulo, descricao, pendente, onConfirmar }: BotaoRecalculoProps) {
  return (
    <AlertDialog>
      <AlertDialogTrigger asChild>
        <Button variant="outline" className="gap-2" disabled={pendente}>
          {pendente ? <Loader2 className="h-4 w-4 animate-spin" /> : <RefreshCw className="h-4 w-4" />}
          {rotulo}
        </Button>
      </AlertDialogTrigger>
      <AlertDialogContent>
        <AlertDialogHeader>
          <AlertDialogTitle>{titulo}</AlertDialogTitle>
          <AlertDialogDescription>{descricao}</AlertDialogDescription>
        </AlertDialogHeader>
        <AlertDialogFooter>
          <AlertDialogCancel>Cancelar</AlertDialogCancel>
          <AlertDialogAction onClick={onConfirmar}>Recalcular</AlertDialogAction>
        </AlertDialogFooter>
      </AlertDialogContent>
    </AlertDialog>
  );
}

export function BotaoRecalcularHealthScores() {
  const recalcular = useRecalcularHealthScores();

  return (
    <BotaoRecalculo
      rotulo="Recalcular health scores"
      titulo="Recalcular o health score dos clientes ativos?"
      descricao="Reprocessa engajamento, satisfação, uso do produto, relacionamento e pagamento de até 500 clientes ativos e regrava o health score do dia. Pode levar alguns segundos."
      pendente={recalcular.isPending}
      onConfirmar={() => recalcular.mutate()}
    />
  );
}

export function BotaoRecalcularRfmEmpresas() {
  const recalcular = useRecalcularRfmEmpresas();

  return (
    <BotaoRecalculo
      rotulo="Recalcular RFM das empresas"
      titulo="Recalcular o RFM por empresa?"
      descricao="Reprocessa recência, frequência e valor das empresas cujo score tem mais de 7 dias (até 1000 por execução) e atualiza o RFM exibido na ficha da empresa."
      pendente={recalcular.isPending}
      onConfirmar={() => recalcular.mutate()}
    />
  );
}
