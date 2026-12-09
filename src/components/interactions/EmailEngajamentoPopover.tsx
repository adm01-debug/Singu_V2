import { useState } from 'react';
import { MailOpen } from 'lucide-react';
import { Button } from '@/components/ui/button';
import { Input } from '@/components/ui/input';
import { Label } from '@/components/ui/label';
import { Popover, PopoverContent, PopoverTrigger } from '@/components/ui/popover';
import { resumoEngajamento, validarLinkClique } from '@/hooks/emailEngajamento.regras';
import { useEmailEngajamento, useRegistrarAberturaEmail, useRegistrarCliqueEmail } from '@/hooks/useEmailEngajamento';

const fmt = (iso: string) => new Date(iso).toLocaleString('pt-BR');

/** Mostra e registra se o cliente abriu ou clicou no e-mail desta interação. */
export function EmailEngajamentoPopover({ interacaoId }: { interacaoId: string }) {
  const [aberto, setAberto] = useState(false);
  const [link, setLink] = useState('');
  const q = useEmailEngajamento(interacaoId, aberto);
  const abrir = useRegistrarAberturaEmail(interacaoId);
  const clicar = useRegistrarCliqueEmail(interacaoId);
  const e = q.data;
  const erroLink = link ? validarLinkClique(link) : null;

  return (
    <Popover open={aberto} onOpenChange={setAberto}>
      <PopoverTrigger asChild>
        <Button size="sm" variant="ghost" className="h-6 gap-1 px-2 text-xs"><MailOpen className="h-3 w-3" />Engajamento</Button>
      </PopoverTrigger>
      <PopoverContent className="w-80 space-y-3 text-sm">
        {q.isLoading && <p className="text-muted-foreground">Carregando…</p>}
        {q.isError && <p className="text-destructive">Não foi possível ler o engajamento deste e-mail.</p>}
        {e && (
          <div className="space-y-1">
            <p className="font-medium">{resumoEngajamento(e)}</p>
            {e.abertoEm && <p className="text-xs text-muted-foreground">Aberto em {fmt(e.abertoEm)}</p>}
            {e.clicadoEm && <p className="break-all text-xs text-muted-foreground">Clique em {fmt(e.clicadoEm)}{e.link ? ` — ${e.link}` : ''}</p>}
          </div>
        )}
        <Button size="sm" variant="outline" disabled={abrir.isPending} onClick={() => abrir.mutate()}>Registrar que abriu</Button>
        <div className="space-y-1">
          <Label htmlFor={`clique-${interacaoId}`}>Link clicado</Label>
          <Input id={`clique-${interacaoId}`} placeholder="https://…" value={link} onChange={(ev) => setLink(ev.target.value)} />
          {erroLink && <p className="text-xs text-destructive">{erroLink}</p>}
          <Button size="sm" variant="outline" disabled={!link || !!erroLink || clicar.isPending} onClick={() => clicar.mutate(link, { onSuccess: () => setLink('') })}>
            Registrar clique
          </Button>
        </div>
      </PopoverContent>
    </Popover>
  );
}
