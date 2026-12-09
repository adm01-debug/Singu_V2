import { useState } from 'react';
import { Loader2, MessageCircle } from 'lucide-react';
import { Button } from '@/components/ui/button';
import { Card, CardContent, CardHeader, CardTitle } from '@/components/ui/card';
import { Input } from '@/components/ui/input';
import { Label } from '@/components/ui/label';
import { Select, SelectContent, SelectItem, SelectTrigger, SelectValue } from '@/components/ui/select';
import { STATUS_WHATSAPP, ehStatusWhatsapp, resumoStatusWhatsapp, validarIdWhatsapp, type StatusWhatsapp } from '@/hooks/sistemaAdmin.regras';
import { useExecutarRotina } from '@/hooks/useSistemaAdmin';

/** Corrige à mão o status de uma mensagem de WhatsApp (normalmente atualizado pelo webhook do provedor). */
export function StatusWhatsappCard() {
  const executar = useExecutarRotina();
  const [id, setId] = useState('');
  const [status, setStatus] = useState<StatusWhatsapp>('delivered');
  const [tocado, setTocado] = useState(false);
  const erro = tocado ? validarIdWhatsapp(id) : null;
  const enviar = () => {
    setTocado(true);
    if (validarIdWhatsapp(id)) return;
    executar.mutate({ acao: 'atualizar_status_whatsapp', whatsapp_id: id.trim(), status });
  };
  return (
    <Card>
      <CardHeader><CardTitle className="flex items-center gap-2 text-base"><MessageCircle className="h-4 w-4" /> Corrigir status de mensagem do WhatsApp</CardTitle></CardHeader>
      <CardContent className="space-y-3">
        <p className="text-sm text-muted-foreground">Use quando o provedor não informou a entrega ou a leitura de uma mensagem. “Entregue” e “Lida” também gravam o horário atual.</p>
        <div className="flex flex-wrap items-end gap-3">
          <div className="space-y-1">
            <Label htmlFor="wa-id">Identificador da mensagem (whatsapp_id)</Label>
            <Input id="wa-id" className="w-80" value={id} onChange={(e) => setId(e.target.value)} aria-invalid={!!erro} />
          </div>
          <div className="space-y-1">
            <Label htmlFor="wa-status">Novo status</Label>
            <Select value={status} onValueChange={(v) => { if (ehStatusWhatsapp(v)) setStatus(v); }}>
              <SelectTrigger id="wa-status" className="w-44"><SelectValue /></SelectTrigger>
              <SelectContent>{Object.entries(STATUS_WHATSAPP).map(([k, r]) => <SelectItem key={k} value={k}>{r}</SelectItem>)}</SelectContent>
            </Select>
          </div>
          <Button size="sm" disabled={executar.isPending} onClick={enviar}>
            {executar.isPending && <Loader2 className="mr-1 h-4 w-4 animate-spin" />}Atualizar
          </Button>
        </div>
        {erro && <p role="alert" className="text-xs text-destructive">{erro}</p>}
        {executar.data && <p role="status" className="text-sm">{resumoStatusWhatsapp(executar.data.resultado, status)}</p>}
      </CardContent>
    </Card>
  );
}
