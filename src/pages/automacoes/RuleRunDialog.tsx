import { useEffect, useState } from 'react';
import { Play } from 'lucide-react';
import { supabase } from '@/integrations/supabase/client';
import { Button } from '@/components/ui/button';
import { Input } from '@/components/ui/input';
import { Label } from '@/components/ui/label';
import {
  Dialog, DialogContent, DialogDescription, DialogFooter, DialogHeader, DialogTitle,
} from '@/components/ui/dialog';
import type { AutomationRule } from '@/hooks/useAutomationRules';

interface RuleRunDialogProps {
  rule: AutomationRule | null;
  onOpenChange: (open: boolean) => void;
  onRun: (contactId: string) => Promise<{ evaluated?: number; failed?: number } | null>;
}

interface ContactOption {
  id: string;
  full_name: string | null;
  first_name: string | null;
  last_name: string | null;
  email: string | null;
}

/**
 * FLX-07: executa as automações do usuário para um contato AGORA.
 *
 * Serve de teste/backfill das regras: as ações rodam no backend
 * (`automation-runner`), gravam histórico e atualizam o contador. Também é o
 * caminho para "rodar a regra neste contato" depois de um ajuste manual.
 */
export function RuleRunDialog({ rule, onOpenChange, onRun }: RuleRunDialogProps) {
  const [contatos, setContatos] = useState<ContactOption[]>([]);
  const [busca, setBusca] = useState('');
  const [contactId, setContactId] = useState('');
  const [loading, setLoading] = useState(false);
  const [executando, setExecutando] = useState(false);

  useEffect(() => {
    if (!rule) return;
    let cancelled = false;
    setLoading(true);
    setBusca('');
    setContactId('');
    supabase
      .from('contacts')
      .select('id, full_name, first_name, last_name, email')
      .is('deleted_at', null)
      .order('full_name', { ascending: true, nullsFirst: false })
      .limit(50)
      .then(({ data, error }) => {
        if (cancelled) return;
        if (error) { setContatos([]); } else { setContatos((data ?? []) as ContactOption[]); }
        setLoading(false);
      });
    return () => { cancelled = true; };
  }, [rule]);

  const filtrados = busca.trim()
    ? contatos.filter((c) => {
        const alvo = `${c.full_name ?? ''} ${c.first_name ?? ''} ${c.last_name ?? ''} ${c.email ?? ''}`.toLowerCase();
        return alvo.includes(busca.trim().toLowerCase());
      })
    : contatos;

  const executar = async () => {
    if (!contactId) return;
    setExecutando(true);
    try {
      const res = await onRun(contactId);
      if (res) onOpenChange(false);
    } finally {
      setExecutando(false);
    }
  };

  return (
    <Dialog open={!!rule} onOpenChange={onOpenChange}>
      <DialogContent className="max-w-md">
        <DialogHeader>
          <DialogTitle className="flex items-center gap-2"><Play className="w-5 h-5 text-primary" />Executar automação</DialogTitle>
          <DialogDescription>
            {rule ? `As automações ativas de "${rule.name}" serão avaliadas agora para o contato escolhido.` : ''}
          </DialogDescription>
        </DialogHeader>

        <div className="space-y-3">
          <div>
            <Label htmlFor="automation-run-busca" className="text-xs">Buscar contato</Label>
            <Input
              id="automation-run-busca"
              className="h-9 mt-1"
              placeholder="Nome ou e-mail"
              value={busca}
              onChange={(e) => setBusca(e.target.value)}
            />
          </div>

          <div className="max-h-64 overflow-y-auto rounded-md border border-border divide-y divide-border">
            {loading && <p className="p-4 text-sm text-muted-foreground">Carregando contatos…</p>}
            {!loading && filtrados.length === 0 && (
              <p className="p-4 text-sm text-muted-foreground">Nenhum contato encontrado.</p>
            )}
            {filtrados.map((c) => {
              const nome = c.full_name || [c.first_name, c.last_name].filter(Boolean).join(' ') || 'Sem nome';
              return (
                <button
                  key={c.id}
                  type="button"
                  onClick={() => setContactId(c.id)}
                  className={`w-full text-left px-3 py-2 text-sm transition-colors hover:bg-muted/60 ${contactId === c.id ? 'bg-primary/10 font-medium' : ''}`}
                >
                  <span className="block truncate">{nome}</span>
                  {c.email && <span className="block text-xs text-muted-foreground truncate">{c.email}</span>}
                </button>
              );
            })}
          </div>
        </div>

        <DialogFooter>
          <Button variant="outline" onClick={() => onOpenChange(false)} disabled={executando}>Cancelar</Button>
          <Button onClick={executar} disabled={!contactId || executando} className="gap-2">
            <Play className="w-4 h-4" />{executando ? 'Executando…' : 'Executar agora'}
          </Button>
        </DialogFooter>
      </DialogContent>
    </Dialog>
  );
}