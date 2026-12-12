import { useState } from 'react';
import { useMutation, useQueryClient } from '@tanstack/react-query';
import { toast } from 'sonner';
import { Button } from '@/components/ui/button';
import { Label } from '@/components/ui/label';
import {
  Dialog, DialogContent, DialogDescription, DialogFooter, DialogHeader, DialogTitle, DialogTrigger,
} from '@/components/ui/dialog';
import { Select, SelectContent, SelectItem, SelectTrigger, SelectValue } from '@/components/ui/select';
import { supabase } from '@/integrations/supabase/client';
import { useAuth } from '@/hooks/useAuth';
import { parseApiError } from '@/lib/errorMessages';
import { logger } from '@/lib/logger';

// Tipos de consentimento com produtor no CRM. O valor vai cru para consent_type.
const TIPOS_CONSENTIMENTO = [
  { valor: 'marketing_email', rotulo: 'E-mail de marketing' },
  { valor: 'marketing_whatsapp', rotulo: 'WhatsApp de marketing' },
  { valor: 'dados_pessoais', rotulo: 'Tratamento de dados pessoais' },
  { valor: 'gravacao_ligacao', rotulo: 'Gravação de ligação' },
] as const;

const STATUS_CONSENTIMENTO = [
  { valor: 'granted', rotulo: 'Autorizado' },
  { valor: 'revoked', rotulo: 'Revogado' },
] as const;

interface Props {
  contactId: string;
}

/**
 * Produtor do log de consentimento (LGPD). Até aqui `crm_consent_audit_logs` só tinha
 * leitor (`ConsentAuditLog`), então a ficha mostrava o histórico vazio para sempre.
 * Cada registro é um fato imutável: revogar não apaga o autorizado anterior, apenas
 * acrescenta a linha nova, e o estado atual do contato é a última linha por tipo.
 */
export function ConsentRegisterDialog({ contactId }: Props) {
  const { user } = useAuth();
  const queryClient = useQueryClient();
  const [open, setOpen] = useState(false);
  const [tipo, setTipo] = useState<string>(TIPOS_CONSENTIMENTO[0].valor);
  const [status, setStatus] = useState<string>(STATUS_CONSENTIMENTO[0].valor);
  const [erro, setErro] = useState<string | null>(null);

  const registrar = useMutation({
    mutationFn: async () => {
      if (!user) throw new Error('Sessão expirada — entre novamente.');
      const { error } = await supabase.from('crm_consent_audit_logs').insert({
        user_id: user.id,
        contact_id: contactId,
        consent_type: tipo,
        status,
        source: 'ficha_contato',
        platform: 'singu',
        metadata: { registrado_por: user.id, canal: 'manual' },
      });
      if (error) throw error;
    },
    onSuccess: () => {
      toast.success('Consentimento registrado no histórico.');
      queryClient.invalidateQueries({ queryKey: ['consent-audit-logs', contactId, user?.id] });
      setErro(null);
      setOpen(false);
    },
    onError: (e) => {
      logger.error('Falha ao registrar consentimento', e);
      setErro(parseApiError(e as Error));
    },
  });

  const fechar = (aberto: boolean) => {
    if (registrar.isPending) return;
    if (!aberto) setErro(null);
    setOpen(aberto);
  };

  return (
    <Dialog open={open} onOpenChange={fechar}>
      <DialogTrigger asChild>
        <Button variant="outline" size="sm" disabled={!user}>
          Registrar
        </Button>
      </DialogTrigger>
      <DialogContent className="sm:max-w-md">
        <DialogHeader>
          <DialogTitle>Registrar consentimento</DialogTitle>
          <DialogDescription>
            O registro entra no histórico como fato datado. Revogar não apaga o que foi autorizado antes.
          </DialogDescription>
        </DialogHeader>
        <div className="space-y-4">
          <div className="space-y-2">
            <Label htmlFor="consent-tipo">Tipo</Label>
            <Select value={tipo} onValueChange={setTipo}>
              <SelectTrigger id="consent-tipo">
                <SelectValue />
              </SelectTrigger>
              <SelectContent>
                {TIPOS_CONSENTIMENTO.map((t) => (
                  <SelectItem key={t.valor} value={t.valor}>{t.rotulo}</SelectItem>
                ))}
              </SelectContent>
            </Select>
          </div>
          <div className="space-y-2">
            <Label htmlFor="consent-status">Decisão do titular</Label>
            <Select value={status} onValueChange={setStatus}>
              <SelectTrigger id="consent-status">
                <SelectValue />
              </SelectTrigger>
              <SelectContent>
                {STATUS_CONSENTIMENTO.map((s) => (
                  <SelectItem key={s.valor} value={s.valor}>{s.rotulo}</SelectItem>
                ))}
              </SelectContent>
            </Select>
          </div>
          {erro && <p role="alert" className="text-sm text-destructive">{erro}</p>}
        </div>
        <DialogFooter>
          <Button variant="ghost" onClick={() => fechar(false)} disabled={registrar.isPending}>
            Cancelar
          </Button>
          <Button onClick={() => registrar.mutate()} disabled={registrar.isPending || !user}>
            {registrar.isPending ? 'Registrando...' : 'Registrar consentimento'}
          </Button>
        </DialogFooter>
      </DialogContent>
    </Dialog>
  );
}
