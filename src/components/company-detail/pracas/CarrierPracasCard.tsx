import { useState } from 'react';
import { MapPin, Plus, Trash2, CheckCircle2, AlertTriangle, Edit2 } from 'lucide-react';
import { Card, CardContent, CardHeader, CardTitle } from '@/components/ui/card';
import { Badge } from '@/components/ui/badge';
import { Button } from '@/components/ui/button';
import { Input } from '@/components/ui/input';
import { Label } from '@/components/ui/label';
import { Textarea } from '@/components/ui/textarea';
import { Dialog, DialogContent, DialogHeader, DialogTitle, DialogTrigger, DialogFooter } from '@/components/ui/dialog';
import {
  PRACA_ORIGEM_LABELS,
  useCarrierPracas,
  useCarrierPracasMutations,
  type CarrierPraca,
} from '@/hooks/useCarrierPracas';

interface PracaDraft {
  uf: string;
  cidade: string;
  prazo_dias: number | null;
  observacoes: string | null;
}

const UFS = [
  'AC','AL','AM','AP','BA','CE','DF','ES','GO','MA','MG','MS','MT','PA','PB','PE','PI','PR','RJ','RN','RO','RR','RS','SC','SE','SP','TO',
];

function PracaDialog({
  initialData,
  onSave,
  trigger,
}: {
  initialData?: CarrierPraca;
  onSave: (data: PracaDraft) => void;
  trigger: React.ReactNode;
}) {
  const [open, setOpen] = useState(false);
  const [form, setForm] = useState<PracaDraft>(() => ({
    uf: initialData?.uf ?? 'SP',
    cidade: initialData?.cidade ?? '',
    prazo_dias: initialData?.prazo_dias ?? null,
    observacoes: initialData?.observacoes ?? null,
  }));

  const submit = () => {
    if (!form.cidade.trim()) return;
    onSave({ ...form, cidade: form.cidade.trim(), uf: form.uf.trim().toUpperCase() });
    setOpen(false);
  };

  return (
    <Dialog open={open} onOpenChange={setOpen}>
      <DialogTrigger asChild>{trigger}</DialogTrigger>
      <DialogContent>
        <DialogHeader>
          <DialogTitle>{initialData ? 'Editar praca' : 'Nova praca atendida'}</DialogTitle>
        </DialogHeader>
        <div className="space-y-3">
          <div className="grid grid-cols-3 gap-3">
            <div className="space-y-1">
              <Label htmlFor="praca-uf">UF</Label>
              <select
                id="praca-uf"
                className="flex h-10 w-full rounded-md border border-input bg-background px-3 py-2 text-sm"
                value={form.uf}
                onChange={(e) => setForm((f) => ({ ...f, uf: e.target.value }))}
              >
                {UFS.map((uf) => (
                  <option key={uf} value={uf}>{uf}</option>
                ))}
              </select>
            </div>
            <div className="col-span-2 space-y-1">
              <Label htmlFor="praca-cidade">Cidade</Label>
              <Input
                id="praca-cidade"
                value={form.cidade}
                onChange={(e) => setForm((f) => ({ ...f, cidade: e.target.value }))}
                placeholder="Campinas"
              />
            </div>
          </div>
          <div className="space-y-1">
            <Label htmlFor="praca-prazo">Prazo (dias)</Label>
            <Input
              id="praca-prazo"
              type="number"
              min={0}
              max={365}
              value={form.prazo_dias ?? ''}
              onChange={(e) =>
                setForm((f) => ({ ...f, prazo_dias: e.target.value === '' ? null : Number(e.target.value) }))
              }
            />
          </div>
          <div className="space-y-1">
            <Label htmlFor="praca-obs">Observacoes</Label>
            <Textarea
              id="praca-obs"
              rows={2}
              value={form.observacoes ?? ''}
              onChange={(e) => setForm((f) => ({ ...f, observacoes: e.target.value || null }))}
            />
          </div>
          <p className="text-xs text-muted-foreground">
            Cadastro manual vence o automatico: se a praca ja existir vinda de API ou raspagem, a manual assume.
          </p>
        </div>
        <DialogFooter>
          <Button variant="outline" onClick={() => setOpen(false)}>Cancelar</Button>
          <Button onClick={submit} disabled={!form.cidade.trim()}>Salvar</Button>
        </DialogFooter>
      </DialogContent>
    </Dialog>
  );
}

export function CarrierPracasCard({ companyId }: { companyId: string }) {
  const { carrierId, pracas, pendentesConferencia, isLoading } = useCarrierPracas(companyId);
  const { addPraca, updatePraca, removePraca, conferirPraca } = useCarrierPracasMutations(companyId, carrierId);

  if (isLoading || !carrierId) return null;

  return (
    <Card>
      <CardHeader className="pb-2">
        <div className="flex items-center justify-between gap-2">
          <CardTitle className="text-sm flex items-center gap-2">
            <MapPin className="w-4 h-4 text-primary" />
            Pracas atendidas ({pracas.length})
            {pendentesConferencia > 0 && (
              <Badge variant="outline" className="text-xs border-warning/40 text-warning gap-1">
                <AlertTriangle className="w-3 h-3" />
                {pendentesConferencia} a conferir
              </Badge>
            )}
          </CardTitle>
          <PracaDialog
            onSave={(data) => addPraca.mutate(data)}
            trigger={
              <Button size="sm" variant="outline" className="gap-1">
                <Plus className="w-3.5 h-3.5" /> Adicionar
              </Button>
            }
          />
        </div>
      </CardHeader>
      <CardContent>
        {pracas.length === 0 ? (
          <p className="text-sm text-muted-foreground">
            Nenhuma praca cadastrada. Registre as cidades atendidas para o roteamento de frete.
          </p>
        ) : (
          <div className="space-y-1.5 max-h-64 overflow-y-auto">
            {pracas.map((p) => (
              <div
                key={p.id}
                className="group flex items-center gap-2 text-sm rounded-md px-2 py-1 hover:bg-muted/50"
              >
                <Badge variant="secondary" className="text-xs font-mono flex-shrink-0">{p.uf}</Badge>
                <span className="flex-1 truncate">{p.cidade}</span>
                {p.prazo_dias != null && (
                  <span className="text-xs text-muted-foreground flex-shrink-0">{p.prazo_dias}d</span>
                )}
                <Badge variant="outline" className="text-xs flex-shrink-0">
                  {PRACA_ORIGEM_LABELS[p.origem] ?? p.origem}
                </Badge>
                {p.conferida ? (
                  <CheckCircle2 className="w-3.5 h-3.5 text-success flex-shrink-0" aria-label="Conferida" />
                ) : (
                  <Button
                    size="sm"
                    variant="ghost"
                    className="h-6 px-1.5 text-xs text-warning"
                    onClick={() => conferirPraca.mutate(p.id)}
                  >
                    Conferir
                  </Button>
                )}
                <div className="flex items-center gap-0.5 opacity-0 group-hover:opacity-100 transition-opacity flex-shrink-0">
                  <PracaDialog
                    initialData={p}
                    onSave={(data) => updatePraca.mutate({ id: p.id, updates: data })}
                    trigger={
                      <Button size="icon" variant="ghost" className="h-6 w-6" aria-label="Editar praca">
                        <Edit2 className="w-3.5 h-3.5" />
                      </Button>
                    }
                  />
                  <Button
                    size="icon"
                    variant="ghost"
                    className="h-6 w-6 text-destructive"
                    aria-label="Remover praca"
                    onClick={() => removePraca.mutate(p.id)}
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