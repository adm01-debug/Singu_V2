import { useState } from 'react';
import { Loader2, MessagesSquare } from 'lucide-react';
import { toast } from 'sonner';
import { Button } from '@/components/ui/button';
import { Card, CardContent, CardDescription, CardHeader, CardTitle } from '@/components/ui/card';
import { Label } from '@/components/ui/label';
import { Select, SelectContent, SelectItem, SelectTrigger, SelectValue } from '@/components/ui/select';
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
import { SeletorEmpresa } from '@/components/notificacoes-eventos/SeletorEmpresa';
import { useSincronizarConversa } from '@/hooks/useConversaStatus';
import {
  CANAIS_CONVERSA,
  ROTULO_CANAL_CONVERSA,
  ROTULO_STATUS_CONVERSA,
  STATUS_CONVERSA_DESTINO,
  validarSincronizacaoConversa,
  type CanalConversa,
  type StatusConversaDestino,
} from '@/hooks/notificacoesEventosRegras';

/**
 * Encerra em lote as conversas pendentes de uma empresa em um canal
 * (RPC sync_conversation_status). Ação em lote: sempre pede confirmação.
 */
export function ConversaStatusCard() {
  const [empresaId, setEmpresaId] = useState<string | null>(null);
  const [canal, setCanal] = useState<CanalConversa>('whatsapp');
  const [status, setStatus] = useState<StatusConversaDestino>('concluido');
  const [confirmar, setConfirmar] = useState(false);
  const sincronizar = useSincronizarConversa();

  const pedirConfirmacao = () => {
    try {
      validarSincronizacaoConversa({ empresaId, novoStatus: status, canal });
    } catch (erro) {
      toast.error(erro instanceof Error ? erro.message : 'Dados inválidos.');
      return;
    }
    setConfirmar(true);
  };

  return (
    <Card>
      <CardHeader>
        <CardTitle className="flex items-center gap-2">
          <MessagesSquare className="h-5 w-5 text-primary" />
          Atualizar conversas pendentes
        </CardTitle>
        <CardDescription>
          Muda de uma vez o status das interações pendentes de uma empresa em um canal. Só as pendentes são afetadas.
        </CardDescription>
      </CardHeader>
      <CardContent className="space-y-4">
        <SeletorEmpresa valor={empresaId} onChange={setEmpresaId} disabled={sincronizar.isPending} />
        <div className="grid gap-4 sm:grid-cols-2">
          <div className="space-y-2">
            <Label>Canal</Label>
            <Select value={canal} onValueChange={(v) => setCanal(v as CanalConversa)} disabled={sincronizar.isPending}>
              <SelectTrigger aria-label="Canal"><SelectValue /></SelectTrigger>
              <SelectContent>
                {CANAIS_CONVERSA.map((c) => (
                  <SelectItem key={c} value={c}>{ROTULO_CANAL_CONVERSA[c]}</SelectItem>
                ))}
              </SelectContent>
            </Select>
          </div>
          <div className="space-y-2">
            <Label>Novo status</Label>
            <Select value={status} onValueChange={(v) => setStatus(v as StatusConversaDestino)} disabled={sincronizar.isPending}>
              <SelectTrigger aria-label="Novo status"><SelectValue /></SelectTrigger>
              <SelectContent>
                {STATUS_CONVERSA_DESTINO.map((s) => (
                  <SelectItem key={s} value={s}>{ROTULO_STATUS_CONVERSA[s]}</SelectItem>
                ))}
              </SelectContent>
            </Select>
          </div>
        </div>
        <Button onClick={pedirConfirmacao} disabled={!empresaId || sincronizar.isPending}>
          {sincronizar.isPending && <Loader2 className="mr-2 h-4 w-4 animate-spin" />}
          Atualizar conversas
        </Button>
      </CardContent>

      <AlertDialog open={confirmar} onOpenChange={setConfirmar}>
        <AlertDialogContent>
          <AlertDialogHeader>
            <AlertDialogTitle>Atualizar em lote?</AlertDialogTitle>
            <AlertDialogDescription>
              Todas as interações pendentes de {ROTULO_CANAL_CONVERSA[canal]} desta empresa serão marcadas como{' '}
              {ROTULO_STATUS_CONVERSA[status].toLowerCase()}.
            </AlertDialogDescription>
          </AlertDialogHeader>
          <AlertDialogFooter>
            <AlertDialogCancel>Cancelar</AlertDialogCancel>
            <AlertDialogAction
              onClick={() => sincronizar.mutate({ empresaId, novoStatus: status, canal })}
            >
              Confirmar
            </AlertDialogAction>
          </AlertDialogFooter>
        </AlertDialogContent>
      </AlertDialog>
    </Card>
  );
}
