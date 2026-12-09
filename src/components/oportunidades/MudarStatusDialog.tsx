import { useState } from 'react';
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
import { Label } from '@/components/ui/label';
import { Textarea } from '@/components/ui/textarea';
import { useAtualizarStatusOportunidade, type OportunidadeLinha } from '@/hooks/useOportunidades';
import {
  ROTULO_STATUS_OPORTUNIDADE,
  ehStatusOportunidade,
  statusExigeConfirmacao,
  validarMudancaStatus,
  type StatusOportunidade,
} from '@/hooks/oportunidadesRegras';

interface Props {
  oportunidade: OportunidadeLinha | null;
  novoStatus: StatusOportunidade | null;
  onFechar: () => void;
}

export function MudarStatusDialog({ oportunidade, novoStatus, onFechar }: Props) {
  const [notas, setNotas] = useState('');
  const [erros, setErros] = useState<string[]>([]);
  const atualizar = useAtualizarStatusOportunidade();

  const aberto = !!oportunidade && !!novoStatus;
  const fechar = () => {
    if (atualizar.isPending) return;
    setNotas('');
    setErros([]);
    onFechar();
  };

  const confirmar = () => {
    if (!oportunidade || !novoStatus) return;
    const problemas = validarMudancaStatus(oportunidade.status, novoStatus, notas);
    setErros(problemas);
    if (problemas.length > 0) return;
    atualizar.mutate(
      { oportunidadeId: oportunidade.id, statusAtual: oportunidade.status, novoStatus, notas },
      {
        onSuccess: () => {
          setNotas('');
          onFechar();
        },
      },
    );
  };

  const final = !!novoStatus && statusExigeConfirmacao(novoStatus);
  const rotuloAtual = ehStatusOportunidade(oportunidade?.status)
    ? ROTULO_STATUS_OPORTUNIDADE[oportunidade.status]
    : 'sem status';

  return (
    <AlertDialog open={aberto} onOpenChange={(v) => !v && fechar()}>
      <AlertDialogContent>
        <AlertDialogHeader>
          <AlertDialogTitle>
            Mover para {novoStatus ? ROTULO_STATUS_OPORTUNIDADE[novoStatus] : ''}?
          </AlertDialogTitle>
          <AlertDialogDescription>
            {oportunidade?.title} — hoje em {rotuloAtual}.
            {final && ' Oportunidade ganha ou perdida não pode ser reaberta por aqui.'}
          </AlertDialogDescription>
        </AlertDialogHeader>
        <div className="space-y-1.5">
          <Label htmlFor="status-notas">
            {novoStatus === 'lost' ? 'Motivo da perda' : 'Observação (opcional)'}
          </Label>
          <Textarea
            id="status-notas"
            rows={3}
            value={notas}
            disabled={atualizar.isPending}
            onChange={(e) => setNotas(e.target.value)}
          />
          {erros.length > 0 && (
            <ul role="alert" className="list-disc pl-5 text-sm text-destructive">
              {erros.map((e) => (
                <li key={e}>{e}</li>
              ))}
            </ul>
          )}
        </div>
        <AlertDialogFooter>
          <AlertDialogCancel disabled={atualizar.isPending}>Cancelar</AlertDialogCancel>
          <Button onClick={confirmar} disabled={atualizar.isPending}>
            {atualizar.isPending ? 'Salvando...' : 'Confirmar'}
          </Button>
        </AlertDialogFooter>
      </AlertDialogContent>
    </AlertDialog>
  );
}
