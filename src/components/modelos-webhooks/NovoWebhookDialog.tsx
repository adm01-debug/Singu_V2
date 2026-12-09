import { useState } from 'react';
import { Dices } from 'lucide-react';
import { Button } from '@/components/ui/button';
import { Dialog, DialogContent, DialogDescription, DialogFooter, DialogHeader, DialogTitle } from '@/components/ui/dialog';
import { Input } from '@/components/ui/input';
import { Label } from '@/components/ui/label';
import { TagInput } from '@/components/ui/tag-input';
import { Textarea } from '@/components/ui/textarea';
import { ErroDeRegra } from '@/lib/erroDeRegra';
import { LIMITES_WEBHOOK, gerarSegredo, useCriarWebhook, validarWebhook, type WebhookInput } from '@/hooks/useWebhooksSaida';

interface Props { aberto: boolean; aoFechar: () => void }

const VAZIO: WebhookInput = { nome: '', url: '', eventos: [], segredo: '', cabecalhos: '' };

function erroDe(f: WebhookInput): string | null {
  try {
    validarWebhook(f);
    return null;
  } catch (e) {
    return e instanceof ErroDeRegra ? e.message : 'Dados inválidos.';
  }
}

export function NovoWebhookDialog({ aberto, aoFechar }: Props) {
  const [f, setF] = useState<WebhookInput>(VAZIO);
  const [tocado, setTocado] = useState(false);
  const criar = useCriarWebhook(() => { setF(VAZIO); setTocado(false); aoFechar(); });
  const erro = tocado ? erroDe(f) : null;

  return (
    <Dialog open={aberto} onOpenChange={(o) => { if (!o && !criar.isPending) aoFechar(); }}>
      <DialogContent className="max-w-lg">
        <DialogHeader>
          <DialogTitle>Novo webhook</DialogTitle>
          <DialogDescription>Avisa outro sistema por HTTPS quando os eventos escolhidos acontecerem.</DialogDescription>
        </DialogHeader>
        <form className="space-y-3" onSubmit={(e) => { e.preventDefault(); setTocado(true); if (!erroDe(f)) criar.mutate(f); }}>
          <div className="space-y-1.5">
            <Label htmlFor="wh-nome">Nome</Label>
            <Input id="wh-nome" value={f.nome} maxLength={LIMITES_WEBHOOK.nome} disabled={criar.isPending} onChange={(e) => setF({ ...f, nome: e.target.value })} />
          </div>
          <div className="space-y-1.5">
            <Label htmlFor="wh-url">URL de destino</Label>
            <Input id="wh-url" type="url" inputMode="url" placeholder="https://exemplo.com.br/webhook" value={f.url} disabled={criar.isPending} onChange={(e) => setF({ ...f, url: e.target.value })} />
          </div>
          <div className="space-y-1.5">
            <Label>Eventos</Label>
            <TagInput value={f.eventos} onChange={(eventos) => setF({ ...f, eventos })} maxTags={LIMITES_WEBHOOK.eventos} disabled={criar.isPending} placeholder="Ex.: contact.created e Enter" />
            <p className="text-xs text-muted-foreground">Minúsculas, números e _ separados por ponto.</p>
          </div>
          <div className="space-y-1.5">
            <Label htmlFor="wh-segredo">Segredo de assinatura (opcional)</Label>
            <div className="flex gap-2">
              <Input id="wh-segredo" autoComplete="off" value={f.segredo} disabled={criar.isPending} onChange={(e) => setF({ ...f, segredo: e.target.value })} />
              <Button type="button" variant="outline" disabled={criar.isPending} onClick={() => setF({ ...f, segredo: gerarSegredo() })}><Dices className="mr-1 h-4 w-4" /> Gerar</Button>
            </div>
            <p className="text-xs text-muted-foreground">Copie agora: depois de salvo o segredo não aparece mais na tela.</p>
          </div>
          <div className="space-y-1.5">
            <Label htmlFor="wh-headers">Cabeçalhos extras (opcional)</Label>
            <Textarea id="wh-headers" rows={3} placeholder="Authorization: Bearer abc123" value={f.cabecalhos} disabled={criar.isPending} onChange={(e) => setF({ ...f, cabecalhos: e.target.value })} />
            <p className="text-xs text-muted-foreground">Um por linha, no formato Nome: valor.</p>
          </div>
          {erro && <p role="alert" className="text-sm text-destructive">{erro}</p>}
          <DialogFooter>
            <Button type="button" variant="outline" onClick={aoFechar} disabled={criar.isPending}>Cancelar</Button>
            <Button type="submit" disabled={criar.isPending}>{criar.isPending ? 'Salvando…' : 'Criar webhook'}</Button>
          </DialogFooter>
        </form>
      </DialogContent>
    </Dialog>
  );
}
