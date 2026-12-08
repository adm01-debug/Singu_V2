import { useState } from 'react';
import { Scale, Plus, Trash2, ExternalLink } from 'lucide-react';
import { Card, CardContent, CardHeader, CardTitle } from '@/components/ui/card';
import { Badge } from '@/components/ui/badge';
import { Button } from '@/components/ui/button';
import { Input } from '@/components/ui/input';
import { Label } from '@/components/ui/label';
import { Textarea } from '@/components/ui/textarea';
import { Select, SelectContent, SelectItem, SelectTrigger, SelectValue } from '@/components/ui/select';
import { Dialog, DialogContent, DialogHeader, DialogTitle, DialogTrigger, DialogFooter } from '@/components/ui/dialog';
import {
  REGIME_FONTE_LABELS,
  REGIME_TRIBUTARIO_LABELS,
  useCompanyRegimeTributario,
  useCompanyRegimeTributarioMutations,
} from '@/hooks/useCompanyRegimeTributario';

interface RegimeDraft {
  ano_base: number;
  regime: string;
  opcao_simples: boolean | null;
  opcao_mei: boolean | null;
  fonte: string;
  fonte_url: string | null;
  observacoes: string | null;
}

function RegimeDialog({
  anoBasePadrao,
  initialData,
  onSave,
  trigger,
}: {
  anoBasePadrao: number;
  initialData?: { ano_base: number; regime: string; opcao_simples: boolean | null; opcao_mei: boolean | null; fonte: string; fonte_url: string | null; observacoes: string | null };
  onSave: (d: RegimeDraft) => void;
  trigger: React.ReactNode;
}) {
  const [open, setOpen] = useState(false);
  const [form, setForm] = useState<RegimeDraft>(() => ({
    ano_base: initialData?.ano_base ?? anoBasePadrao,
    regime: initialData?.regime ?? 'simples_nacional',
    opcao_simples: initialData?.opcao_simples ?? null,
    opcao_mei: initialData?.opcao_mei ?? null,
    fonte: initialData?.fonte ?? 'manual',
    fonte_url: initialData?.fonte_url ?? null,
    observacoes: initialData?.observacoes ?? null,
  }));

  const submit = () => {
    onSave({ ...form, opcao_simples: form.regime === 'simples_nacional' ? true : form.opcao_simples });
    setOpen(false);
  };

  return (
    <Dialog open={open} onOpenChange={setOpen}>
      <DialogTrigger asChild>{trigger}</DialogTrigger>
      <DialogContent>
        <DialogHeader>
          <DialogTitle>{initialData ? 'Editar regime do ano-base' : 'Registrar regime por ano-base'}</DialogTitle>
        </DialogHeader>
        <div className="space-y-3">
          <div className="grid grid-cols-2 gap-3">
            <div className="space-y-1">
              <Label htmlFor="regime-ano">Ano-base</Label>
              <Input
                id="regime-ano"
                type="number"
                min={2000}
                max={2100}
                value={form.ano_base}
                onChange={(e) => setForm((f) => ({ ...f, ano_base: Number(e.target.value) }))}
              />
            </div>
            <div className="space-y-1">
              <Label>Regime</Label>
              <Select value={form.regime} onValueChange={(v) => setForm((f) => ({ ...f, regime: v }))}>
                <SelectTrigger><SelectValue /></SelectTrigger>
                <SelectContent>
                  {Object.entries(REGIME_TRIBUTARIO_LABELS).map(([k, label]) => (
                    <SelectItem key={k} value={k}>{label}</SelectItem>
                  ))}
                </SelectContent>
              </Select>
            </div>
          </div>
          <div className="space-y-1">
            <Label>Fonte</Label>
            <Select value={form.fonte} onValueChange={(v) => setForm((f) => ({ ...f, fonte: v }))}>
              <SelectTrigger><SelectValue /></SelectTrigger>
              <SelectContent>
                {Object.entries(REGIME_FONTE_LABELS).map(([k, label]) => (
                  <SelectItem key={k} value={k}>{label}</SelectItem>
                ))}
              </SelectContent>
            </Select>
          </div>
          <div className="space-y-1">
            <Label htmlFor="regime-url">URL da fonte</Label>
            <Input id="regime-url" value={form.fonte_url ?? ''}
              onChange={(e) => setForm((f) => ({ ...f, fonte_url: e.target.value || null }))} />
          </div>
          <div className="space-y-1">
            <Label htmlFor="regime-obs">Observacoes</Label>
            <Textarea id="regime-obs" rows={2} value={form.observacoes ?? ''}
              onChange={(e) => setForm((f) => ({ ...f, observacoes: e.target.value || null }))} />
          </div>
          <div className="flex items-center gap-4 text-sm">
            <label className="flex items-center gap-2">
              <input
                type="checkbox"
                checked={!!form.opcao_simples}
                onChange={(e) => setForm((f) => ({ ...f, opcao_simples: e.target.checked }))}
              />
              Optante do Simples
            </label>
            <label className="flex items-center gap-2">
              <input
                type="checkbox"
                checked={!!form.opcao_mei}
                onChange={(e) => setForm((f) => ({ ...f, opcao_mei: e.target.checked }))}
              />
              Optante do MEI
            </label>
          </div>
        </div>
        <DialogFooter>
          <Button variant="outline" onClick={() => setOpen(false)}>Cancelar</Button>
          <Button onClick={submit}>Salvar</Button>
        </DialogFooter>
      </DialogContent>
    </Dialog>
  );
}

export function RegimeTributarioCard({ companyId }: { companyId: string }) {
  const { historico, atual, isLoading } = useCompanyRegimeTributario(companyId);
  const { salvarRegime, removerAno } = useCompanyRegimeTributarioMutations(companyId);

  if (isLoading) return null;

  const proximoAno = new Date().getFullYear();

  return (
    <Card>
      <CardHeader className="pb-2">
        <div className="flex items-center justify-between gap-2">
          <CardTitle className="text-sm flex items-center gap-2">
            <Scale className="w-4 h-4 text-primary" />
            Regime tributario por ano-base
            {atual && (
              <Badge variant="default" className="text-xs">
                {REGIME_TRIBUTARIO_LABELS[atual.regime] ?? atual.regime} ({atual.ano_base})
              </Badge>
            )}
          </CardTitle>
          <RegimeDialog
            anoBasePadrao={proximoAno}
            onSave={(d) => salvarRegime.mutate(d)}
            trigger={
              <Button size="sm" variant="outline" className="gap-1">
                <Plus className="w-3.5 h-3.5" /> Ano-base
              </Button>
            }
          />
        </div>
      </CardHeader>
      <CardContent>
        {historico.length === 0 ? (
          <p className="text-sm text-muted-foreground">
            Nenhum regime registrado por ano-base. O campo atual da empresa pode juntar regimes
            (&quot;Lucro Real ou Presumido&quot;); registre cada exercicio aqui para separar.
          </p>
        ) : (
          <div className="space-y-1 max-h-56 overflow-y-auto">
            {historico.map((h) => (
              <div key={h.id} className="group flex items-center gap-2 text-sm rounded px-2 py-1 hover:bg-muted/50">
                <Badge variant="secondary" className="text-xs font-mono flex-shrink-0">{h.ano_base}</Badge>
                <span className="flex-1 truncate">{REGIME_TRIBUTARIO_LABELS[h.regime] ?? h.regime}</span>
                {h.opcao_simples && <Badge variant="outline" className="text-[10px]">Simples</Badge>}
                {h.opcao_mei && <Badge variant="outline" className="text-[10px]">MEI</Badge>}
                <span className="text-xs text-muted-foreground flex-shrink-0">
                  {REGIME_FONTE_LABELS[h.fonte] ?? h.fonte}
                </span>
                {h.fonte_url && (
                  <a href={h.fonte_url} target="_blank" rel="noopener noreferrer"
                    aria-label="Abrir fonte" className="text-primary flex-shrink-0">
                    <ExternalLink className="w-3 h-3" />
                  </a>
                )}
                <div className="flex items-center gap-0.5 opacity-0 group-hover:opacity-100 transition-opacity flex-shrink-0">
                  <RegimeDialog
                    anoBasePadrao={proximoAno}
                    initialData={{
                      ano_base: h.ano_base,
                      regime: h.regime,
                      opcao_simples: h.opcao_simples,
                      opcao_mei: h.opcao_mei,
                      fonte: h.fonte,
                      fonte_url: h.fonte_url,
                      observacoes: h.observacoes,
                    }}
                    onSave={(d) => salvarRegime.mutate(d)}
                    trigger={
                      <Button size="sm" variant="ghost" className="h-6 px-1.5 text-xs">Editar</Button>
                    }
                  />
                  <Button
                    size="icon"
                    variant="ghost"
                    className="h-6 w-6 text-destructive"
                    aria-label="Remover ano-base"
                    onClick={() => removerAno.mutate(h.ano_base)}
                  >
                    <Trash2 className="w-3.5 h-3.5" />
                  </Button>
                </div>
              </div>
            ))}
          </div>
        )}
      </CardContent>
    </Card>
  );
}