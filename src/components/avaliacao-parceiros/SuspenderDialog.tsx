import { useState } from 'react';
import { ShieldAlert } from 'lucide-react';
import { Alert } from '@/components/ui/alert';
import { Button } from '@/components/ui/button';
import { Dialog, DialogContent, DialogDescription, DialogFooter, DialogHeader, DialogTitle } from '@/components/ui/dialog';
import { Label } from '@/components/ui/label';
import { Textarea } from '@/components/ui/textarea';
import { ErroDeRegra } from '@/lib/erroDeRegra';
import type { TipoParceiro } from '@/hooks/useParceiros';
import { useSuspenderParceiro, type ParceiroLinha } from '@/hooks/useAvaliacaoParceiros';
import {
  DEPARTAMENTO_DECISOR,
  MOTIVO_MIN_CARACTERES,
  TEXTO_MAX_CARACTERES,
  avaliadorPodeDecidir,
  validarSuspensao,
  type AvaliadorUsuario,
} from '@/hooks/avaliacaoParceirosRegras';

interface SuspenderDialogProps {
  tipo: TipoParceiro;
  parceiro: ParceiroLinha;
  avaliador: AvaliadorUsuario | null | undefined;
  onClose: () => void;
}

/** Renderizar com `key={parceiro.id}`. Duas etapas: motivo e confirmação explícita. */
export function SuspenderDialog({ tipo, parceiro, avaliador, onClose }: SuspenderDialogProps) {
  const suspender = useSuspenderParceiro(tipo);
  const [motivo, setMotivo] = useState('');
  const [confirmando, setConfirmando] = useState(false);
  const [erro, setErro] = useState<string | null>(null);

  const podeDecidir = avaliadorPodeDecidir(tipo, avaliador);
  const rotulo = tipo === 'fornecedor' ? 'fornecedor' : 'transportadora';

  const revisar = () => {
    setErro(null);
    try {
      validarSuspensao(motivo);
      setConfirmando(true);
    } catch (e) {
      setErro(e instanceof ErroDeRegra ? e.message : 'Informe o motivo da suspensão.');
    }
  };

  const confirmar = () => {
    suspender.mutate(
      { parceiroId: parceiro.id, avaliador, motivo },
      { onSuccess: onClose, onError: () => setConfirmando(false) },
    );
  };

  return (
    <Dialog open onOpenChange={(aberto) => !aberto && !suspender.isPending && onClose()}>
      <DialogContent className="sm:max-w-lg">
        <DialogHeader>
          <DialogTitle>Suspender {rotulo}</DialogTitle>
          <DialogDescription>
            {parceiro.nome}. A suspensão tira a homologação, abre um alerta crítico e indica que nenhum novo {tipo === 'fornecedor' ? 'pedido' : 'envio'} deve ser feito. Para reverter é preciso homologar de novo.
          </DialogDescription>
        </DialogHeader>

        {!podeDecidir && (
          <Alert variant="destructive" className="flex items-start gap-2 text-sm">
            <ShieldAlert className="mt-0.5 h-4 w-4 shrink-0" />
            <span>Só usuários ativos do departamento {DEPARTAMENTO_DECISOR[tipo]} podem suspender.</span>
          </Alert>
        )}

        {confirmando ? (
          <div className="space-y-2 rounded-md border border-destructive/50 bg-destructive/5 p-3 text-sm">
            <p className="font-medium text-destructive">Confirma a suspensão de {parceiro.nome}?</p>
            <p className="whitespace-pre-wrap"><span className="text-muted-foreground">Motivo:</span> {motivo.trim()}</p>
          </div>
        ) : (
          <div className="space-y-1.5">
            <Label htmlFor="suspensao-motivo">Motivo da suspensão (obrigatório, mín. {MOTIVO_MIN_CARACTERES} caracteres)</Label>
            <Textarea
              id="suspensao-motivo"
              rows={4}
              value={motivo}
              maxLength={TEXTO_MAX_CARACTERES}
              onChange={(e) => setMotivo(e.target.value)}
              disabled={!podeDecidir}
            />
          </div>
        )}

        {erro && <p role="alert" className="text-sm text-destructive">{erro}</p>}

        <DialogFooter>
          {confirmando ? (
            <>
              <Button variant="outline" onClick={() => setConfirmando(false)} disabled={suspender.isPending}>Voltar</Button>
              <Button variant="destructive" onClick={confirmar} disabled={suspender.isPending}>
                {suspender.isPending ? 'Suspendendo…' : 'Confirmar suspensão'}
              </Button>
            </>
          ) : (
            <>
              <Button variant="outline" onClick={onClose}>Cancelar</Button>
              <Button variant="destructive" onClick={revisar} disabled={!podeDecidir || !motivo.trim()}>Revisar suspensão</Button>
            </>
          )}
        </DialogFooter>
      </DialogContent>
    </Dialog>
  );
}
