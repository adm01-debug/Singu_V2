import { useState } from 'react';
import { Loader2 } from 'lucide-react';
import { toast } from 'sonner';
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
import { Select, SelectContent, SelectItem, SelectTrigger, SelectValue } from '@/components/ui/select';
import { useAtualizarStatusEvento } from '@/hooks/useEventoStatus';
import {
  ROTULO_STATUS_EVENTO,
  STATUS_EVENTO,
  ehStatusEvento,
  statusEventoExigeConfirmacao,
  validarMudancaStatusEvento,
} from '@/hooks/notificacoesEventosRegras';

interface EventoStatusSelectProps {
  eventoId: string;
  titulo: string;
  statusAtual: string | null;
  inicio: string;
}

/**
 * Troca o status de um evento da agenda (RPC update_event_status).
 * Cancelar pede confirmação. Encaixável em qualquer item de agenda.
 */
export function EventoStatusSelect({ eventoId, titulo, statusAtual, inicio }: EventoStatusSelectProps) {
  const atualizar = useAtualizarStatusEvento();
  const [pendente, setPendente] = useState<string | null>(null);
  const valor = ehStatusEvento(statusAtual) ? statusAtual : 'scheduled';

  const executar = (novoStatus: string) => {
    atualizar.mutate({ eventoId, statusAtual, novoStatus, inicio });
  };

  const aoEscolher = (novoStatus: string) => {
    try {
      validarMudancaStatusEvento({ eventoId, statusAtual, novoStatus, inicio });
    } catch (erro) {
      toast.error(erro instanceof Error ? erro.message : 'Mudança de status inválida.');
      return;
    }
    if (statusEventoExigeConfirmacao(novoStatus)) {
      setPendente(novoStatus);
      return;
    }
    executar(novoStatus);
  };

  return (
    <>
      <div className="flex items-center gap-2">
        <Select value={valor} onValueChange={aoEscolher} disabled={atualizar.isPending}>
          <SelectTrigger className="h-8 w-[140px]" aria-label={`Status de ${titulo}`}>
            <SelectValue />
          </SelectTrigger>
          <SelectContent>
            {STATUS_EVENTO.map((s) => (
              <SelectItem key={s} value={s}>{ROTULO_STATUS_EVENTO[s]}</SelectItem>
            ))}
          </SelectContent>
        </Select>
        {atualizar.isPending && <Loader2 className="h-4 w-4 animate-spin text-muted-foreground" />}
      </div>

      <AlertDialog open={pendente !== null} onOpenChange={(aberto) => { if (!aberto) setPendente(null); }}>
        <AlertDialogContent>
          <AlertDialogHeader>
            <AlertDialogTitle>Cancelar este evento?</AlertDialogTitle>
            <AlertDialogDescription>
              &quot;{titulo}&quot; será marcado como cancelado. Você pode reagendá-lo depois mudando o status.
            </AlertDialogDescription>
          </AlertDialogHeader>
          <AlertDialogFooter>
            <AlertDialogCancel>Voltar</AlertDialogCancel>
            <AlertDialogAction
              onClick={() => {
                if (pendente) executar(pendente);
                setPendente(null);
              }}
            >
              Cancelar evento
            </AlertDialogAction>
          </AlertDialogFooter>
        </AlertDialogContent>
      </AlertDialog>
    </>
  );
}
