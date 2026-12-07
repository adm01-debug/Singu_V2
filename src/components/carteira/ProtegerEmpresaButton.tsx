import { Shield, ShieldOff } from 'lucide-react';
import { Button } from '@/components/ui/button';
import {
  AlertDialog, AlertDialogAction, AlertDialogCancel, AlertDialogContent, AlertDialogDescription,
  AlertDialogFooter, AlertDialogHeader, AlertDialogTitle, AlertDialogTrigger,
} from '@/components/ui/alert-dialog';
import { useMinhasVagas, useProtecaoCarteira } from '@/hooks/useMinhaCarteira';

interface Props {
  customerId: string;
  protegida: boolean;
  /** Proteger só vale para cliente da própria carteira; retirar vale também para gestor/admin. */
  podeProteger: boolean;
  size?: 'sm' | 'default';
}

/** "Proteger (x/20)" ou "Retirar proteção" — RPCs carteira_proteger / carteira_desproteger. */
export function ProtegerEmpresaButton({ customerId, protegida, podeProteger, size = 'sm' }: Props) {
  const { data: vagas } = useMinhasVagas();
  const { proteger, desproteger } = useProtecaoCarteira();

  if (protegida) {
    return (
      <AlertDialog>
        <AlertDialogTrigger asChild>
          <Button variant="outline" size={size} disabled={desproteger.isPending}>
            <ShieldOff className="mr-1.5 h-4 w-4" /> Retirar proteção
          </Button>
        </AlertDialogTrigger>
        <AlertDialogContent>
          <AlertDialogHeader>
            <AlertDialogTitle>Retirar a proteção desta empresa?</AlertDialogTitle>
            <AlertDialogDescription>
              A vaga é liberada, mas a empresa não pode ser protegida de novo neste ciclo (só depois de uma
              nova compra). Ela volta a seguir o rodízio normal.
            </AlertDialogDescription>
          </AlertDialogHeader>
          <AlertDialogFooter>
            <AlertDialogCancel>Cancelar</AlertDialogCancel>
            <AlertDialogAction onClick={() => desproteger.mutate(customerId)}>Retirar proteção</AlertDialogAction>
          </AlertDialogFooter>
        </AlertDialogContent>
      </AlertDialog>
    );
  }

  if (!podeProteger) return null;
  const contagem = vagas?.usadas !== undefined && vagas.max !== undefined ? ` (${vagas.usadas}/${vagas.max})` : '';
  const cheio = vagas?.usadas !== undefined && vagas.max !== undefined && vagas.usadas >= vagas.max;

  return (
    <Button
      variant="outline"
      size={size}
      disabled={proteger.isPending}
      title={cheio ? 'Você já usou todas as vagas: retire a proteção de outra empresa' : 'Protege do rodízio por 6 meses'}
      onClick={() => proteger.mutate(customerId)}
    >
      <Shield className="mr-1.5 h-4 w-4" /> Proteger{contagem}
    </Button>
  );
}
