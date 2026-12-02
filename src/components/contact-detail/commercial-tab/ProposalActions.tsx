import { useState } from 'react';
import { Button } from '@/components/ui/button';
import { Textarea } from '@/components/ui/textarea';
import { Label } from '@/components/ui/label';
import {
  AlertDialog, AlertDialogAction, AlertDialogCancel, AlertDialogContent,
  AlertDialogDescription, AlertDialogFooter, AlertDialogHeader, AlertDialogTitle,
} from '@/components/ui/alert-dialog';
import { Loader2, Send, ThumbsDown, ThumbsUp } from 'lucide-react';
import { useEnviarProposta, useResponderProposta } from '@/hooks/useProposalActions';
import type { ContactProposal } from '@/hooks/useContactProposals';

interface Props {
  proposal: Pick<ContactProposal, 'id' | 'status' | 'deal_id'>;
}

/**
 * Os botões seguem o que cada RPC aceita: `send_proposal` só age em 'rascunho' e
 * `respond_to_proposal` só em 'enviada'/'visualizada'. Oferecer um botão que a função
 * recusaria viraria erro 502 no gateway, e três deles abrem o circuit breaker da leitura
 * externa inteira.
 */
export function ProposalActions({ proposal }: Props) {
  const [recusando, setRecusando] = useState(false);
  const [aceitando, setAceitando] = useState(false);
  const [motivo, setMotivo] = useState('');
  const enviar = useEnviarProposta();
  const responder = useResponderProposta();

  if (proposal.status === 'rascunho') {
    return (
      <Button size="sm" variant="outline" className="h-7 text-[10px]"
        onClick={() => enviar.mutate(proposal.id)} disabled={enviar.isPending}>
        {enviar.isPending
          ? <><Loader2 className="h-3 w-3 mr-1 animate-spin" /> Enviando</>
          : <><Send className="h-3 w-3 mr-1" /> Enviar</>}
      </Button>
    );
  }

  if (proposal.status !== 'enviada' && proposal.status !== 'visualizada') return null;

  const temNegocio = !!proposal.deal_id;

  return (
    <div className="flex items-center gap-1">
      <Button size="sm" variant="outline" className="h-7 text-[10px]"
        onClick={() => setAceitando(true)} disabled={responder.isPending}>
        {responder.isPending
          ? <Loader2 className="h-3 w-3 animate-spin" />
          : <><ThumbsUp className="h-3 w-3 mr-1" /> Aceitar</>}
      </Button>
      <Button size="sm" variant="outline" className="h-7 text-[10px]"
        onClick={() => setRecusando(true)} disabled={responder.isPending}>
        <ThumbsDown className="h-3 w-3 mr-1" /> Recusar
      </Button>

      <AlertDialog open={aceitando} onOpenChange={setAceitando}>
        <AlertDialogContent>
          <AlertDialogHeader>
            <AlertDialogTitle>Aceitar esta proposta?</AlertDialogTitle>
            <AlertDialogDescription>
              {temNegocio
                ? 'O negócio vinculado passa a ganho, com data de fechamento de hoje e valor igual ao valor final da proposta.'
                : 'A proposta passa a aceita. Nenhum negócio está vinculado a ela.'}
            </AlertDialogDescription>
          </AlertDialogHeader>
          <AlertDialogFooter>
            <AlertDialogCancel>Cancelar</AlertDialogCancel>
            <AlertDialogAction onClick={() => responder.mutate({ proposalId: proposal.id, aceita: true })}>
              Aceitar proposta
            </AlertDialogAction>
          </AlertDialogFooter>
        </AlertDialogContent>
      </AlertDialog>

      <AlertDialog open={recusando} onOpenChange={setRecusando}>
        <AlertDialogContent>
          <AlertDialogHeader>
            <AlertDialogTitle>Recusar esta proposta?</AlertDialogTitle>
            <AlertDialogDescription>
              {temNegocio
                ? 'O negócio vinculado passa a perdido, com o motivo abaixo registrado como motivo da perda.'
                : 'A proposta passa a rejeitada. Nenhum negócio está vinculado a ela.'}
            </AlertDialogDescription>
          </AlertDialogHeader>
          <div className="space-y-1">
            <Label htmlFor={`motivo-recusa-${proposal.id}`} className="text-xs">Motivo (opcional)</Label>
            <Textarea id={`motivo-recusa-${proposal.id}`} rows={3} value={motivo}
              onChange={(e) => setMotivo(e.target.value)} placeholder="Por que a proposta foi recusada?" />
          </div>
          <AlertDialogFooter>
            <AlertDialogCancel>Cancelar</AlertDialogCancel>
            <AlertDialogAction
              onClick={() => responder.mutate({ proposalId: proposal.id, aceita: false, motivo })}>
              Recusar proposta
            </AlertDialogAction>
          </AlertDialogFooter>
        </AlertDialogContent>
      </AlertDialog>
    </div>
  );
}
