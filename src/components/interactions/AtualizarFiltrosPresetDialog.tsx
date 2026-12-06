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
import { PresetFiltersDiff } from '@/components/search/PresetFiltersDiff';

/** Preset cuja atualização está aguardando confirmação. */
export interface PresetPendente {
  id: string;
  name: string;
  filters: Record<string, string[]>;
}

interface Props {
  pending: PresetPendente | null;
  onClose: () => void;
  onConfirm: () => void;
  /** Filtros ativos agora, para o diff "antes ? depois". */
  currentPayload: {
    q?: string;
    contact?: string;
    company?: string;
    canais: string[];
    de?: string;
    ate?: string;
    sort?: string;
  };
}

/** Confirmação exibida quando aplicar os filtros atuais sobrescreveria um preset salvo. */
export function AtualizarFiltrosPresetDialog({ pending, onClose, onConfirm, currentPayload }: Props) {
  return (
  <AlertDialog open={!!pending} onOpenChange={(o) => !o && onClose()}>
    <AlertDialogContent className="max-w-lg">
      <AlertDialogHeader>
        <AlertDialogTitle>Atualizar filtros deste preset?</AlertDialogTitle>
        <AlertDialogDescription asChild>
          <div className="space-y-3">
            <p>
              Os filtros salvos serão substituídos pelos filtros ativos agora.
              As estatísticas de uso e o favorito serão preservados.
            </p>
            {pending && (
              <p className="text-foreground">
                Mudanças em <strong>"{pending.name}"</strong>:
              </p>
            )}
            {pending && (
              <PresetFiltersDiff
                before={pending.filters}
                after={{
                  q: currentPayload.q ? [currentPayload.q] : [],
                  contact: currentPayload.contact ? [currentPayload.contact] : [],
                  company: currentPayload.company ? [currentPayload.company] : [],
                  canais: currentPayload.canais,
                  de: currentPayload.de ? [currentPayload.de] : [],
                  ate: currentPayload.ate ? [currentPayload.ate] : [],
                  sort: currentPayload.sort ? [currentPayload.sort] : [],
                }}
                labelFor={{
                  q: 'Busca livre',
                  contact: 'Contato',
                  company: 'Empresa',
                  canais: 'Canais',
                  de: 'De',
                  ate: 'Até',
                  sort: 'Ordenação',
                }}
              />
            )}
          </div>
        </AlertDialogDescription>
      </AlertDialogHeader>
      <AlertDialogFooter>
        <AlertDialogCancel>Cancelar</AlertDialogCancel>
        <AlertDialogAction onClick={() => { onConfirm(); onClose(); }}>Atualizar</AlertDialogAction>
      </AlertDialogFooter>
    </AlertDialogContent>
  </AlertDialog>
  );
}
