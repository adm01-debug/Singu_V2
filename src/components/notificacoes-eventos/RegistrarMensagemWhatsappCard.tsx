import { useState } from 'react';
import { Inbox, Loader2 } from 'lucide-react';
import { Button } from '@/components/ui/button';
import { Card, CardContent, CardDescription, CardHeader, CardTitle } from '@/components/ui/card';
import { Input } from '@/components/ui/input';
import { Label } from '@/components/ui/label';
import { Select, SelectContent, SelectItem, SelectTrigger, SelectValue } from '@/components/ui/select';
import { Textarea } from '@/components/ui/textarea';
import { SeletorEmpresa } from '@/components/notificacoes-eventos/SeletorEmpresa';
import { LIMITE_MENSAGEM_WHATSAPP, mensagemDeErro } from '@/hooks/notificacoesEventosRegras';
import { useContatosDaEmpresa } from '@/hooks/useRegistrarWhatsapp';
import { useRegistrarMensagemWhatsapp } from '@/hooks/useRegistrarMensagemWhatsapp';
import {
  DIRECOES_WHATSAPP, TIPOS_MENSAGEM_WHATSAPP, ehDirecaoWhatsapp, ehTipoMensagemWhatsapp, validarMensagemWhatsapp,
} from '@/hooks/whatsappMensagem.regras';

const SEM_CONTATO = '__sem_contato__';

function erroDoFormulario(e: Parameters<typeof validarMensagemWhatsapp>[0]): string | null {
  if (!e.empresaId) return null;
  try { validarMensagemWhatsapp(e); return null; } catch (erro) { return mensagemDeErro(erro, 'Dados inválidos.'); }
}

/** Registra uma mensagem de WhatsApp (recebida ou enviada, com tipo, id e link de mídia) no histórico da empresa. */
export function RegistrarMensagemWhatsappCard() {
  const [empresaId, setEmpresaId] = useState<string | null>(null);
  const [contatoId, setContatoId] = useState<string | null>(null);
  const [direcao, setDirecao] = useState('inbound');
  const [tipo, setTipo] = useState('text');
  const [conteudo, setConteudo] = useState('');
  const [idWhatsapp, setIdWhatsapp] = useState('');
  const [urlMidia, setUrlMidia] = useState('');
  const contatos = useContatosDaEmpresa(empresaId);
  const registrar = useRegistrarMensagemWhatsapp();
  const entrada = { empresaId, contatoId, direcao, tipo, conteudo, idWhatsapp, urlMidia };
  const erro = conteudo || idWhatsapp || urlMidia ? erroDoFormulario(entrada) : null;
  const pronto = !!empresaId && !erroDoFormulario(entrada);

  const limpar = () => { setConteudo(''); setIdWhatsapp(''); setUrlMidia(''); };

  return (
    <Card>
      <CardHeader>
        <CardTitle className="flex items-center gap-2"><Inbox className="h-5 w-5 text-primary" /> Registrar mensagem recebida ou enviada</CardTitle>
        <CardDescription>
          Guarda a mensagem (texto, imagem, áudio, documento…) no histórico de WhatsApp da empresa e cria a interação na linha do tempo.
        </CardDescription>
      </CardHeader>
      <CardContent className="space-y-4">
        <SeletorEmpresa valor={empresaId} onChange={(id) => { setEmpresaId(id); setContatoId(null); }} disabled={registrar.isPending} />
        <div className="grid gap-4 sm:grid-cols-3">
          <div className="space-y-2">
            <Label htmlFor="msg-direcao">Sentido</Label>
            <Select value={direcao} onValueChange={(v) => { if (ehDirecaoWhatsapp(v)) setDirecao(v); }}>
              <SelectTrigger id="msg-direcao"><SelectValue /></SelectTrigger>
              <SelectContent>
                {Object.entries(DIRECOES_WHATSAPP).map(([k, r]) => <SelectItem key={k} value={k}>{r}</SelectItem>)}
              </SelectContent>
            </Select>
          </div>
          <div className="space-y-2">
            <Label htmlFor="msg-tipo">Tipo</Label>
            <Select value={tipo} onValueChange={(v) => { if (ehTipoMensagemWhatsapp(v)) setTipo(v); }}>
              <SelectTrigger id="msg-tipo"><SelectValue /></SelectTrigger>
              <SelectContent>
                {Object.entries(TIPOS_MENSAGEM_WHATSAPP).map(([k, r]) => <SelectItem key={k} value={k}>{r}</SelectItem>)}
              </SelectContent>
            </Select>
          </div>
          <div className="space-y-2">
            <Label htmlFor="msg-contato">Contato (opcional)</Label>
            <Select value={contatoId ?? SEM_CONTATO} onValueChange={(v) => setContatoId(v === SEM_CONTATO ? null : v)} disabled={!empresaId || registrar.isPending}>
              <SelectTrigger id="msg-contato"><SelectValue placeholder={contatos.isLoading ? 'Carregando...' : 'Sem contato'} /></SelectTrigger>
              <SelectContent>
                <SelectItem value={SEM_CONTATO}>Sem contato</SelectItem>
                {(contatos.data ?? []).map((c) => <SelectItem key={c.id} value={c.id}>{c.nome}</SelectItem>)}
              </SelectContent>
            </Select>
          </div>
        </div>
        <div className="space-y-2">
          <Label htmlFor="msg-conteudo">Mensagem ou legenda</Label>
          <Textarea id="msg-conteudo" rows={4} maxLength={LIMITE_MENSAGEM_WHATSAPP} value={conteudo} disabled={registrar.isPending} onChange={(e) => setConteudo(e.target.value)} />
        </div>
        <div className="grid gap-4 sm:grid-cols-2">
          <div className="space-y-2">
            <Label htmlFor="msg-id">Identificador no WhatsApp (opcional)</Label>
            <Input id="msg-id" value={idWhatsapp} disabled={registrar.isPending} onChange={(e) => setIdWhatsapp(e.target.value)} />
          </div>
          <div className="space-y-2">
            <Label htmlFor="msg-midia">Link da mídia (opcional)</Label>
            <Input id="msg-midia" placeholder="https://…" value={urlMidia} disabled={registrar.isPending} onChange={(e) => setUrlMidia(e.target.value)} />
          </div>
        </div>
        {erro && <p className="text-xs text-destructive">{erro}</p>}
        <Button disabled={!pronto || registrar.isPending} onClick={() => registrar.mutate(entrada, { onSuccess: limpar })}>
          {registrar.isPending && <Loader2 className="mr-2 h-4 w-4 animate-spin" />}Registrar mensagem
        </Button>
      </CardContent>
    </Card>
  );
}
