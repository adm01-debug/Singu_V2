import { Send } from 'lucide-react';
import { Button } from '@/components/ui/button';
import {
  AlertDialog, AlertDialogAction, AlertDialogCancel, AlertDialogContent, AlertDialogDescription,
  AlertDialogFooter, AlertDialogHeader, AlertDialogTitle, AlertDialogTrigger,
} from '@/components/ui/alert-dialog';
import { useDispatchCampaign } from '@/hooks/useDispatchCampaign';
import type { EmailCampaign } from '@/hooks/useEmailCampaigns';

interface Props {
  campaign: Pick<EmailCampaign, 'id' | 'status' | 'total_recipients'>;
  compact?: boolean;
}

/** Envio real: aparece com destinatários preparados e, depois, enquanto houver fila. */
export function SendCampaignButton({ campaign, compact }: Props) {
  const dispatch = useDispatchCampaign();
  const rascunho = campaign.status === 'draft' && campaign.total_recipients > 0;
  if (!rascunho && campaign.status !== 'sending') return null;

  const botao = (
    <Button
      size="sm"
      className={compact ? 'h-7 text-xs' : undefined}
      disabled={dispatch.isPending}
      onClick={rascunho ? undefined : () => dispatch.mutate(campaign.id)}
    >
      <Send className="h-3 w-3 mr-1" />
      {dispatch.isPending ? 'Enviando…' : rascunho ? 'Enviar agora' : 'Continuar envio'}
    </Button>
  );
  if (!rascunho) return botao;

  return (
    <AlertDialog>
      <AlertDialogTrigger asChild>{botao}</AlertDialogTrigger>
      <AlertDialogContent>
        <AlertDialogHeader>
          <AlertDialogTitle>Enviar a campanha?</AlertDialogTitle>
          <AlertDialogDescription>
            O e-mail vai para {campaign.total_recipients} destinatário(s), em lotes. Quem se
            descadastrou fica de fora. Depois de enviado, não dá para desfazer.
          </AlertDialogDescription>
        </AlertDialogHeader>
        <AlertDialogFooter>
          <AlertDialogCancel>Cancelar</AlertDialogCancel>
          <AlertDialogAction onClick={() => dispatch.mutate(campaign.id)}>Enviar</AlertDialogAction>
        </AlertDialogFooter>
      </AlertDialogContent>
    </AlertDialog>
  );
}
