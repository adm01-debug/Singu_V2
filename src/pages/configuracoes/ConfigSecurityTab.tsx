import { useState } from 'react';
import { Card, CardContent, CardDescription, CardHeader, CardTitle } from '@/components/ui/card';
import { Button } from '@/components/ui/button';
import { Dialog, DialogContent, DialogDescription, DialogFooter, DialogHeader, DialogTitle } from '@/components/ui/dialog';
import { Shield, KeyRound, LogOut, Trash2, AlertTriangle } from 'lucide-react';
import { MFAEnrollmentBanner } from '@/components/security/MFAEnrollmentBanner';
import { TwoFactorSetup } from '@/components/security/TwoFactorSetup';
import { supabase } from '@/integrations/supabase/client';
import { useAuth } from '@/hooks/useAuth';
import { toast } from 'sonner';
import { logger } from '@/lib/logger';

/**
 * HF-14: os tres botoes desta aba ("Alterar", "Ver Sessoes", "Excluir") nunca
 * tiveram handler. Agora cada um executa um fluxo autorizado:
 * - Alterar senha: dispara o e-mail de recuperacao (o formulario de troca e o
 *   /reset-password, que exige o link enviado ao usuario).
 * - Ver sessoes / encerrar: `signOut({ scope: 'global' })` revoga o refresh
 *   token em todos os dispositivos.
 * - Excluir conta: sem edge function de exclusao no projeto, abre o pedido por
 *   e-mail para o suporte em vez de fingir que apagou. A exclusao de usuarios
 *   do auth exige a service role, que nao pode ficar no front.
 */
export function ConfigSecurityTab() {
  const { user } = useAuth();
  const [enviando, setEnviando] = useState(false);
  const [confirmarExclusao, setConfirmarExclusao] = useState(false);

  const alterarSenha = async () => {
    if (!user?.email) { toast.error('Seu usuario nao tem e-mail cadastrado'); return; }
    setEnviando(true);
    try {
      const { error } = await supabase.auth.resetPasswordForEmail(user.email, {
        redirectTo: `${window.location.origin}/reset-password`,
      });
      if (error) throw error;
      toast.success('Enviamos um link de troca de senha para seu e-mail');
    } catch (error) {
      logger.error('resetPasswordForEmail falhou', { error: error instanceof Error ? error.message : String(error) });
      toast.error('Nao foi possivel enviar o e-mail de troca de senha');
    } finally {
      setEnviando(false);
    }
  };

  const encerrarSessoes = async () => {
    setEnviando(true);
    try {
      const { error } = await supabase.auth.signOut({ scope: 'global' });
      if (error) throw error;
      toast.success('Todas as sessoes foram encerradas');
    } catch (error) {
      logger.error('signOut global falhou', { error: error instanceof Error ? error.message : String(error) });
      toast.error('Nao foi possivel encerrar as sessoes');
    } finally {
      setEnviando(false);
    }
  };

  const pedirExclusao = () => {
    const assunto = encodeURIComponent('Exclusao de conta - SINGU');
    const corpo = encodeURIComponent(`Solicito a exclusao definitiva da minha conta e de todos os dados associados.\n\nUsuario: ${user?.id ?? ''}\nE-mail: ${user?.email ?? ''}`);
    window.location.href = `mailto:suporte@promobrindes.com.br?subject=${assunto}&body=${corpo}`;
    setConfirmarExclusao(false);
  };

  return (
    <Card className="border-border/50 shadow-sm">
      <CardHeader>
        <CardTitle className="flex items-center gap-2">
          <Shield className="w-5 h-5 text-primary" />
          Seguranca
        </CardTitle>
        <CardDescription>
          Gerencie suas configuracoes de seguranca
        </CardDescription>
      </CardHeader>
      <CardContent className="space-y-6">
        <MFAEnrollmentBanner />
        <TwoFactorSetup />
        <div className="space-y-4">
          <div className="p-4 rounded-lg border border-border/50 hover:bg-muted/50 transition-colors">
            <div className="flex items-center justify-between">
              <div className="space-y-1">
                <p className="font-medium">Alterar Senha</p>
                <p className="text-sm text-muted-foreground">Receba um link por e-mail para definir uma nova senha</p>
              </div>
              <Button variant="outline" size="sm" onClick={alterarSenha} disabled={enviando} className="gap-2">
                <KeyRound className="w-4 h-4" />Alterar
              </Button>
            </div>
          </div>

          <div className="p-4 rounded-lg border border-border/50 hover:bg-muted/50 transition-colors">
            <div className="flex items-center justify-between">
              <div className="space-y-1">
                <p className="font-medium">Sessoes</p>
                <p className="text-sm text-muted-foreground">Encerre o acesso em todos os dispositivos onde sua conta esta conectada</p>
              </div>
              <Button variant="outline" size="sm" onClick={encerrarSessoes} disabled={enviando} className="gap-2">
                <LogOut className="w-4 h-4" />Encerrar todas
              </Button>
            </div>
          </div>

          <div className="p-4 rounded-lg border border-destructive/50 bg-destructive/5">
            <div className="flex items-center justify-between">
              <div className="space-y-1">
                <p className="font-medium text-destructive">Excluir Conta</p>
                <p className="text-sm text-muted-foreground">Solicite a exclusao permanente da conta e de todos os dados</p>
              </div>
              <Button variant="destructive" size="sm" onClick={() => setConfirmarExclusao(true)} className="gap-2">
                <Trash2 className="w-4 h-4" />Excluir
              </Button>
            </div>
          </div>
        </div>
      </CardContent>

      <Dialog open={confirmarExclusao} onOpenChange={setConfirmarExclusao}>
        <DialogContent>
          <DialogHeader>
            <DialogTitle className="flex items-center gap-2"><AlertTriangle className="w-5 h-5 text-destructive" />Solicitar exclusao da conta</DialogTitle>
            <DialogDescription>
              A exclusao apaga permanentemente contatos, empresas, interacoes e negocios vinculados ao seu usuario.
              O pedido e enviado ao suporte e confirmado por e-mail antes de qualquer remocao.
            </DialogDescription>
          </DialogHeader>
          <DialogFooter>
            <Button variant="outline" onClick={() => setConfirmarExclusao(false)}>Cancelar</Button>
            <Button variant="destructive" onClick={pedirExclusao}>Solicitar exclusao</Button>
          </DialogFooter>
        </DialogContent>
      </Dialog>
    </Card>
  );
}
