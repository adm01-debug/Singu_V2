import { useState } from 'react';
import { Loader2 } from 'lucide-react';
import { Button } from '@/components/ui/button';
import { Dialog, DialogContent, DialogDescription, DialogFooter, DialogHeader, DialogTitle } from '@/components/ui/dialog';
import { Input } from '@/components/ui/input';
import { Label } from '@/components/ui/label';
import { Select, SelectContent, SelectItem, SelectTrigger, SelectValue } from '@/components/ui/select';
import { Textarea } from '@/components/ui/textarea';
import {
  PLATAFORMAS,
  ROTULO_PLATAFORMA,
  ROTULO_TIPO,
  TIPOS_CHAVE,
  type NovaChave,
  type NovaGravacao,
  type Plataforma,
  type TipoChave,
} from '@/hooks/useChavesPix';

const agoraLocal = () => {
  const d = new Date();
  d.setMinutes(d.getMinutes() - d.getTimezoneOffset());
  return d.toISOString().slice(0, 16);
};

interface CadastroProps {
  aberto: boolean;
  aoFechar: () => void;
  cnpjFornecedor: string;
  salvando: boolean;
  aoSalvar: (nova: NovaChave) => void;
}

export function DialogCadastrarChave({ aberto, aoFechar, cnpjFornecedor, salvando, aoSalvar }: CadastroProps) {
  const [pixTipo, setPixTipo] = useState<TipoChave>('cnpj');
  const [pixChave, setPixChave] = useState('');
  const [favorecido, setFavorecido] = useState('');
  const [titular, setTitular] = useState(cnpjFornecedor);
  const valido = titular.trim() !== '' && (pixTipo === 'cnpj' || pixChave.trim() !== '');

  return (
    <Dialog open={aberto} onOpenChange={(v) => { if (!v) aoFechar(); }}>
      <DialogContent>
        <DialogHeader>
          <DialogTitle>Cadastrar chave PIX</DialogTitle>
          <DialogDescription>
            O titular tem de ser o CNPJ do fornecedor. A chave fica 24 h em espera e só vale depois da
            videochamada gravada e da validação pelo Financeiro. Para trocar a chave, cadastre a nova aqui.
          </DialogDescription>
        </DialogHeader>
        <div className="space-y-3">
          <div className="space-y-1">
            <Label htmlFor="pix-tipo">Tipo da chave</Label>
            <Select value={pixTipo} onValueChange={(v) => setPixTipo(v as TipoChave)}>
              <SelectTrigger id="pix-tipo"><SelectValue /></SelectTrigger>
              <SelectContent>
                {TIPOS_CHAVE.map((t) => <SelectItem key={t} value={t}>{ROTULO_TIPO[t]}</SelectItem>)}
              </SelectContent>
            </Select>
          </div>
          <div className="space-y-1">
            <Label htmlFor="pix-chave">Chave</Label>
            <Input
              id="pix-chave"
              value={pixTipo === 'cnpj' ? titular : pixChave}
              disabled={pixTipo === 'cnpj'}
              onChange={(e) => setPixChave(e.target.value)}
              placeholder={pixTipo === 'telefone' ? '+5511999998888' : ''}
            />
          </div>
          <div className="space-y-1">
            <Label htmlFor="pix-favorecido">Favorecido (nome que o banco mostra)</Label>
            <Input id="pix-favorecido" value={favorecido} onChange={(e) => setFavorecido(e.target.value)} />
          </div>
          <div className="space-y-1">
            <Label htmlFor="pix-titular">CNPJ do titular</Label>
            <Input id="pix-titular" value={titular} onChange={(e) => setTitular(e.target.value)} />
          </div>
        </div>
        <DialogFooter>
          <Button variant="outline" onClick={aoFechar} disabled={salvando}>Cancelar</Button>
          <Button
            disabled={!valido || salvando}
            onClick={() => aoSalvar({ pixTipo, pixChave: pixTipo === 'cnpj' ? titular : pixChave, favorecido, titularDocumento: titular })}
          >
            {salvando && <Loader2 className="mr-2 h-4 w-4 animate-spin" />}Cadastrar
          </Button>
        </DialogFooter>
      </DialogContent>
    </Dialog>
  );
}

interface GravacaoProps {
  pixId: string | null;
  aoFechar: () => void;
  salvando: boolean;
  aoSalvar: (g: NovaGravacao) => void;
}

export function DialogRegistrarGravacao({ pixId, aoFechar, salvando, aoSalvar }: GravacaoProps) {
  const [plataforma, setPlataforma] = useState<Plataforma>('google_meet');
  const [realizadaEm, setRealizadaEm] = useState(agoraLocal);
  const [url, setUrl] = useState('');
  const [arquivo, setArquivo] = useState<File | null>(null);
  const valido = realizadaEm !== '' && (url.trim().startsWith('https://') || arquivo !== null);

  return (
    <Dialog open={pixId !== null} onOpenChange={(v) => { if (!v) aoFechar(); }}>
      <DialogContent>
        <DialogHeader>
          <DialogTitle>Registrar a videochamada gravada</DialogTitle>
          <DialogDescription>
            Videochamada do Compras com o fornecedor confirmando a chave. A gravação fica guardada para sempre
            na ficha e não pode ser trocada depois de registrada.
          </DialogDescription>
        </DialogHeader>
        <div className="space-y-3">
          <div className="space-y-1">
            <Label htmlFor="grav-plataforma">Plataforma</Label>
            <Select value={plataforma} onValueChange={(v) => setPlataforma(v as Plataforma)}>
              <SelectTrigger id="grav-plataforma"><SelectValue /></SelectTrigger>
              <SelectContent>
                {PLATAFORMAS.map((p) => <SelectItem key={p} value={p}>{ROTULO_PLATAFORMA[p]}</SelectItem>)}
              </SelectContent>
            </Select>
          </div>
          <div className="space-y-1">
            <Label htmlFor="grav-quando">Quando a chamada aconteceu</Label>
            <Input id="grav-quando" type="datetime-local" value={realizadaEm} onChange={(e) => setRealizadaEm(e.target.value)} />
          </div>
          <div className="space-y-1">
            <Label htmlFor="grav-url">Link da gravação</Label>
            <Input id="grav-url" value={url} onChange={(e) => setUrl(e.target.value)} placeholder="https://" />
          </div>
          <div className="space-y-1">
            <Label htmlFor="grav-arquivo">ou o arquivo do vídeo</Label>
            <Input id="grav-arquivo" type="file" accept="video/*" onChange={(e) => setArquivo(e.target.files?.[0] ?? null)} />
          </div>
        </div>
        <DialogFooter>
          <Button variant="outline" onClick={aoFechar} disabled={salvando}>Cancelar</Button>
          <Button
            disabled={!valido || salvando || pixId === null}
            onClick={() => pixId && aoSalvar({ pixId, plataforma, realizadaEm, url, arquivo })}
          >
            {salvando && <Loader2 className="mr-2 h-4 w-4 animate-spin" />}Registrar gravação
          </Button>
        </DialogFooter>
      </DialogContent>
    </Dialog>
  );
}

interface BloqueioProps {
  pixId: string | null;
  aoFechar: () => void;
  salvando: boolean;
  aoSalvar: (pixId: string, motivo: string) => void;
}

export function DialogBloquearChave({ pixId, aoFechar, salvando, aoSalvar }: BloqueioProps) {
  const [motivo, setMotivo] = useState('');
  return (
    <Dialog open={pixId !== null} onOpenChange={(v) => { if (!v) aoFechar(); }}>
      <DialogContent>
        <DialogHeader>
          <DialogTitle>Bloquear chave PIX</DialogTitle>
          <DialogDescription>
            O bloqueio é definitivo: o Financeiro para de pagar nesta chave. Para voltar a pagar, cadastre uma
            chave nova (com nova espera de 24 h e nova videochamada).
          </DialogDescription>
        </DialogHeader>
        <div className="space-y-1">
          <Label htmlFor="bloq-motivo">Motivo</Label>
          <Textarea id="bloq-motivo" value={motivo} onChange={(e) => setMotivo(e.target.value)} />
        </div>
        <DialogFooter>
          <Button variant="outline" onClick={aoFechar} disabled={salvando}>Cancelar</Button>
          <Button
            variant="destructive"
            disabled={motivo.trim().length < 5 || salvando || pixId === null}
            onClick={() => pixId && aoSalvar(pixId, motivo.trim())}
          >
            {salvando && <Loader2 className="mr-2 h-4 w-4 animate-spin" />}Bloquear
          </Button>
        </DialogFooter>
      </DialogContent>
    </Dialog>
  );
}
