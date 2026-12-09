import { useState } from 'react';
import { Loader2, MessageCircle } from 'lucide-react';
import { toast } from 'sonner';
import { Button } from '@/components/ui/button';
import { Card, CardContent, CardDescription, CardHeader, CardTitle } from '@/components/ui/card';
import { Input } from '@/components/ui/input';
import { Label } from '@/components/ui/label';
import { Select, SelectContent, SelectItem, SelectTrigger, SelectValue } from '@/components/ui/select';
import { Textarea } from '@/components/ui/textarea';
import { SeletorEmpresa } from '@/components/notificacoes-eventos/SeletorEmpresa';
import { useContatosDaEmpresa, useRegistrarWhatsapp } from '@/hooks/useRegistrarWhatsapp';
import {
  LIMITE_MENSAGEM_WHATSAPP,
  mensagemDeErro,
  validarRegistroWhatsapp,
} from '@/hooks/notificacoesEventosRegras';
import { useAuth } from '@/hooks/useAuth';

const SEM_CONTATO = '__sem_contato__';

/**
 * Registra na linha do tempo um WhatsApp enviado manualmente (RPC log_whatsapp_sent).
 * Não envia a mensagem: só grava o histórico da interação.
 */
export function RegistrarWhatsappCard() {
  const { user } = useAuth();
  const [empresaId, setEmpresaId] = useState<string | null>(null);
  const [contatoId, setContatoId] = useState<string | null>(null);
  const [telefone, setTelefone] = useState('');
  const [mensagem, setMensagem] = useState('');
  const contatos = useContatosDaEmpresa(empresaId);
  const registrar = useRegistrarWhatsapp();

  const aoEscolherEmpresa = (id: string | null) => {
    setEmpresaId(id);
    setContatoId(null);
  };

  const aoEscolherContato = (valor: string) => {
    if (valor === SEM_CONTATO) {
      setContatoId(null);
      return;
    }
    setContatoId(valor);
    const contato = contatos.data?.find((c) => c.id === valor);
    if (contato?.telefone) setTelefone(contato.telefone);
  };

  const enviar = () => {
    try {
      validarRegistroWhatsapp({ empresaId, contatoId, telefone, mensagem, userId: user?.id });
    } catch (erro) {
      toast.error(mensagemDeErro(erro, 'Dados inválidos.'));
      return;
    }
    registrar.mutate(
      { empresaId, contatoId, telefone, mensagem },
      {
        onSuccess: () => {
          setMensagem('');
          setTelefone('');
          setContatoId(null);
        },
      },
    );
  };

  return (
    <Card>
      <CardHeader>
        <CardTitle className="flex items-center gap-2">
          <MessageCircle className="h-5 w-5 text-primary" />
          Registrar WhatsApp enviado
        </CardTitle>
        <CardDescription>
          Guarda na linha do tempo da empresa uma mensagem que você enviou pelo WhatsApp fora do sistema.
        </CardDescription>
      </CardHeader>
      <CardContent className="space-y-4">
        <SeletorEmpresa valor={empresaId} onChange={aoEscolherEmpresa} disabled={registrar.isPending} />
        <div className="grid gap-4 sm:grid-cols-2">
          <div className="space-y-2">
            <Label>Contato (opcional)</Label>
            <Select
              value={contatoId ?? SEM_CONTATO}
              onValueChange={aoEscolherContato}
              disabled={!empresaId || registrar.isPending}
            >
              <SelectTrigger aria-label="Contato">
                <SelectValue placeholder={contatos.isLoading ? 'Carregando...' : 'Sem contato'} />
              </SelectTrigger>
              <SelectContent>
                <SelectItem value={SEM_CONTATO}>Sem contato</SelectItem>
                {(contatos.data ?? []).map((c) => (
                  <SelectItem key={c.id} value={c.id}>{c.nome}</SelectItem>
                ))}
              </SelectContent>
            </Select>
          </div>
          <div className="space-y-2">
            <Label htmlFor="whatsapp-telefone">Telefone</Label>
            <Input
              id="whatsapp-telefone"
              inputMode="tel"
              placeholder="(11) 91234-5678"
              value={telefone}
              disabled={registrar.isPending}
              onChange={(e) => setTelefone(e.target.value)}
            />
          </div>
        </div>
        <div className="space-y-2">
          <Label htmlFor="whatsapp-mensagem">Mensagem enviada</Label>
          <Textarea
            id="whatsapp-mensagem"
            rows={4}
            maxLength={LIMITE_MENSAGEM_WHATSAPP}
            value={mensagem}
            disabled={registrar.isPending}
            onChange={(e) => setMensagem(e.target.value)}
          />
          <p className="text-right text-xs text-muted-foreground">
            {mensagem.length}/{LIMITE_MENSAGEM_WHATSAPP}
          </p>
        </div>
        <Button onClick={enviar} disabled={!empresaId || registrar.isPending}>
          {registrar.isPending && <Loader2 className="mr-2 h-4 w-4 animate-spin" />}
          Registrar na linha do tempo
        </Button>
      </CardContent>
    </Card>
  );
}
