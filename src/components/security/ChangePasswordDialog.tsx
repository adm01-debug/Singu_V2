import { useState } from 'react';
import { Dialog, DialogContent, DialogDescription, DialogFooter, DialogHeader, DialogTitle, DialogTrigger } from '@/components/ui/dialog';
import { Button } from '@/components/ui/button';
import { Input } from '@/components/ui/input';
import { Label } from '@/components/ui/label';
import { toast } from 'sonner';
import { supabase } from '@/integrations/supabase/client';
import { passwordSchema, SENHA_MINIMO_CARACTERES } from '@/domain/validationSchemas';
import { parseApiError } from '@/lib/errorMessages';
import { logger } from '@/lib/logger';

export function ChangePasswordDialog() {
  const [open, setOpen] = useState(false);
  const [senha, setSenha] = useState('');
  const [confirmacao, setConfirmacao] = useState('');
  const [erro, setErro] = useState<string | null>(null);
  const [salvando, setSalvando] = useState(false);

  const fechar = (aberto: boolean) => {
    setOpen(aberto);
    if (!aberto) {
      setSenha('');
      setConfirmacao('');
      setErro(null);
    }
  };

  const salvar = async () => {
    const validacao = passwordSchema.safeParse(senha);
    if (!validacao.success) {
      setErro(validacao.error.issues[0]?.message ?? 'Senha inválida');
      return;
    }
    if (senha !== confirmacao) {
      setErro('As senhas não coincidem');
      return;
    }

    setErro(null);
    setSalvando(true);
    try {
      const { error } = await supabase.auth.updateUser({ password: senha });
      if (error) throw error;
      toast.success('Senha alterada. Use a nova senha no próximo acesso.');
      fechar(false);
    } catch (e) {
      logger.error('Falha ao alterar senha', e);
      setErro(parseApiError(e as Error));
    } finally {
      setSalvando(false);
    }
  };

  return (
    <Dialog open={open} onOpenChange={fechar}>
      <DialogTrigger asChild>
        <Button variant="outline" size="sm">Alterar</Button>
      </DialogTrigger>
      <DialogContent className="sm:max-w-md">
        <DialogHeader>
          <DialogTitle>Alterar senha</DialogTitle>
          <DialogDescription>
            Mínimo de {SENHA_MINIMO_CARACTERES} caracteres, com letra maiúscula, minúscula e número.
          </DialogDescription>
        </DialogHeader>
        <div className="space-y-4">
          <div className="space-y-2">
            <Label htmlFor="nova-senha">Nova senha</Label>
            <Input
              id="nova-senha"
              type="password"
              autoComplete="new-password"
              value={senha}
              onChange={(e) => setSenha(e.target.value)}
            />
          </div>
          <div className="space-y-2">
            <Label htmlFor="confirmar-senha">Confirmar nova senha</Label>
            <Input
              id="confirmar-senha"
              type="password"
              autoComplete="new-password"
              value={confirmacao}
              onChange={(e) => setConfirmacao(e.target.value)}
            />
          </div>
          {erro && <p className="text-sm text-destructive" role="alert">{erro}</p>}
        </div>
        <DialogFooter>
          <Button variant="ghost" onClick={() => fechar(false)} disabled={salvando}>Cancelar</Button>
          <Button onClick={salvar} disabled={salvando || !senha || !confirmacao}>
            {salvando ? 'Salvando...' : 'Salvar nova senha'}
          </Button>
        </DialogFooter>
      </DialogContent>
    </Dialog>
  );
}
