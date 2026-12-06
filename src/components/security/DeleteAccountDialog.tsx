import { useState } from 'react';
import { Dialog, DialogContent, DialogDescription, DialogFooter, DialogHeader, DialogTitle, DialogTrigger } from '@/components/ui/dialog';
import { Button } from '@/components/ui/button';
import { Input } from '@/components/ui/input';
import { Label } from '@/components/ui/label';
import { Alert, AlertDescription } from '@/components/ui/alert';
import { AlertTriangle } from 'lucide-react';
import { toast } from 'sonner';
import { supabase } from '@/integrations/supabase/client';
import { useAuth } from '@/hooks/useAuth';
import { parseApiError } from '@/lib/errorMessages';
import { logger } from '@/lib/logger';

const CONFIRMACAO = 'EXCLUIR';

/**
 * Registra o pedido de exclusão da conta no audit_log (RPC log_audit), de onde o
 * administrador o processa em Admin › Trilha de auditoria. A exclusão em si não é
 * feita pelo próprio usuário: a conta é de uso corporativo e carrega carteira,
 * negócios e histórico ligados a outros registros.
 */
export function DeleteAccountDialog() {
  const { user } = useAuth();
  const [open, setOpen] = useState(false);
  const [texto, setTexto] = useState('');
  const [motivo, setMotivo] = useState('');
  const [erro, setErro] = useState<string | null>(null);
  const [enviando, setEnviando] = useState(false);

  const fechar = (aberto: boolean) => {
    setOpen(aberto);
    if (!aberto) {
      setTexto('');
      setMotivo('');
      setErro(null);
    }
  };

  const solicitar = async () => {
    if (!user) {
      setErro('Sessão expirada. Entre novamente.');
      return;
    }
    setErro(null);
    setEnviando(true);
    try {
      const { error } = await supabase.rpc('log_audit', {
        p_action: 'account_deletion_requested',
        p_table_name: 'auth.users',
        p_record_id: user.id,
        p_new_data: {
          email: user.email ?? null,
          motivo: motivo.trim() || null,
          solicitado_em: new Date().toISOString(),
        },
        p_user_id: user.id,
      });
      if (error) throw error;
      toast.success('Pedido de exclusão registrado. O administrador vai processá-lo.');
      fechar(false);
    } catch (e) {
      logger.error('Falha ao registrar pedido de exclusão de conta', e);
      setErro(parseApiError(e as Error));
    } finally {
      setEnviando(false);
    }
  };

  return (
    <Dialog open={open} onOpenChange={fechar}>
      <DialogTrigger asChild>
        <Button variant="destructive" size="sm">Solicitar exclusão</Button>
      </DialogTrigger>
      <DialogContent className="sm:max-w-md">
        <DialogHeader>
          <DialogTitle>Solicitar exclusão da conta</DialogTitle>
          <DialogDescription>
            O pedido fica registrado na trilha de auditoria e o administrador conclui a exclusão.
          </DialogDescription>
        </DialogHeader>

        <Alert variant="destructive">
          <AlertTriangle className="w-4 h-4" />
          <AlertDescription>
            Sua carteira, negócios e histórico ficam ligados a outros registros. A exclusão é
            definitiva e feita pelo administrador, conforme a LGPD.
          </AlertDescription>
        </Alert>

        <div className="space-y-4">
          <div className="space-y-2">
            <Label htmlFor="motivo-exclusao">Motivo (opcional)</Label>
            <Input
              id="motivo-exclusao"
              value={motivo}
              onChange={(e) => setMotivo(e.target.value)}
              maxLength={300}
              placeholder="Ex.: saída da empresa"
            />
          </div>
          <div className="space-y-2">
            <Label htmlFor="confirmacao-exclusao">Digite {CONFIRMACAO} para confirmar</Label>
            <Input
              id="confirmacao-exclusao"
              value={texto}
              onChange={(e) => setTexto(e.target.value)}
              autoComplete="off"
            />
          </div>
          {erro && <p className="text-sm text-destructive" role="alert">{erro}</p>}
        </div>

        <DialogFooter>
          <Button variant="ghost" onClick={() => fechar(false)} disabled={enviando}>Cancelar</Button>
          <Button
            variant="destructive"
            onClick={solicitar}
            disabled={enviando || texto !== CONFIRMACAO}
          >
            {enviando ? 'Registrando...' : 'Registrar pedido'}
          </Button>
        </DialogFooter>
      </DialogContent>
    </Dialog>
  );
}
