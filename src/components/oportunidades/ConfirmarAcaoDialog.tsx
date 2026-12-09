import {
  AlertDialog,
  AlertDialogCancel,
  AlertDialogContent,
  AlertDialogDescription,
  AlertDialogFooter,
  AlertDialogHeader,
  AlertDialogTitle,
} from '@/components/ui/alert-dialog';
import { Button } from '@/components/ui/button';

interface Props {
  aberto: boolean;
  titulo: string;
  descricao: string;
  rotuloConfirmar?: string;
  processando?: boolean;
  onConfirmar: () => void;
  onCancelar: () => void;
}

/** Confirmação para ações que alteram a carteira e não são desfeitas pela interface. */
export function ConfirmarAcaoDialog({
  aberto,
  titulo,
  descricao,
  rotuloConfirmar = 'Confirmar',
  processando,
  onConfirmar,
  onCancelar,
}: Props) {
  return (
    <AlertDialog open={aberto} onOpenChange={(v) => !v && !processando && onCancelar()}>
      <AlertDialogContent>
        <AlertDialogHeader>
          <AlertDialogTitle>{titulo}</AlertDialogTitle>
          <AlertDialogDescription>{descricao}</AlertDialogDescription>
        </AlertDialogHeader>
        <AlertDialogFooter>
          <AlertDialogCancel disabled={processando}>Cancelar</AlertDialogCancel>
          <Button onClick={onConfirmar} disabled={processando}>
            {processando ? 'Salvando...' : rotuloConfirmar}
          </Button>
        </AlertDialogFooter>
      </AlertDialogContent>
    </AlertDialog>
  );
}
