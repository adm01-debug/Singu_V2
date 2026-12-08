import { useState } from 'react';
import { Landmark, Plus, History, ExternalLink } from 'lucide-react';
import { Card, CardContent, CardHeader, CardTitle } from '@/components/ui/card';
import { Badge } from '@/components/ui/badge';
import { Button } from '@/components/ui/button';
import { Input } from '@/components/ui/input';
import { Label } from '@/components/ui/label';
import { Textarea } from '@/components/ui/textarea';
import { Select, SelectContent, SelectItem, SelectTrigger, SelectValue } from '@/components/ui/select';
import { Dialog, DialogContent, DialogHeader, DialogTitle, DialogTrigger, DialogFooter } from '@/components/ui/dialog';
import { formatCapitalSocial } from '@/lib/formatters';
import {
  FONTE_BUREAU_LABELS,
  fimDoTrimestre,
  useCooperativaIndicadores,
  useCooperativaIndicadoresMutations,
} from '@/hooks/useCooperativaIndicadores';

interface TrimestreDraft {
  data_base: string;
  fonte: string;
  fonte_url: string | null;
  ranking: number | null;
  ativo_total: number | null;
  carteira_credito: number | null;
  depositos: number | null;
  captacoes: number | null;
  recursos_custodia: number | null;
  patrimonio_liquido: number | null;
  indice_basileia: number | null;
  numero_associados: number | null;
  numero_pas: number | null;
  observacoes: string | null;
}

const numero = (v: string): number | null => (v.trim() === '' ? null : Number(v));

function Indicador({ label, valor }: { label: string; valor: string | null }) {
  return (
    <div className="space-y-0.5">
      <p className="text-xs text-muted-foreground">{label}</p>
      <p className="text-sm font-medium">{valor ?? '-'}</p>
    </div>
  );
}

function TrimestreDialog({ onSave, trigger }: { onSave: (d: TrimestreDraft) => void; trigger: React.ReactNode }) {
  const [open, setOpen] = useState(false);
  const [form, setForm] = useState<TrimestreDraft>(() => ({
    data_base: fimDoTrimestre(new Date()),
    fonte: 'bcb_ifdata',
    fonte_url: null,
    ranking: null,
    ativo_total: null,
    carteira_credito: null,
    depositos: null,
    captacoes: null,
    recursos_custodia: null,
    patrimonio_liquido: null,
    indice_basileia: null,
    numero_associados: null,
    numero_pas: null,
    observacoes: null,
  }));

  const submit = () => {
    // O banco exige fechamento de trimestre: normaliza qualquer data digitada.
    onSave({ ...form, data_base: fimDoTrimestre(form.data_base) });
    setOpen(false);
  };

  return (
    <Dialog open={open} onOpenChange={setOpen}>
      <DialogTrigger asChild>{trigger}</DialogTrigger>
      <DialogContent className="max-w-2xl">
        <DialogHeader>
          <DialogTitle>Registrar trimestre do Bureau</DialogTitle>
        </DialogHeader>
        <div className="space-y-3 max-h-[60vh] overflow-y-auto pr-1">
          <div className="grid grid-cols-2 gap-3">
            <div className="space-y-1">
              <Label htmlFor="bureau-data">Data-base (fecha no trimestre)</Label>
              <Input
                id="bureau-data"
                type="date"
                value={form.data_base}
                onChange={(e) => setForm((f) => ({ ...f, data_base: e.target.value }))}
              />
            </div>
            <div className="space-y-1">
              <Label>Fonte</Label>
              <Select value={form.fonte} onValueChange={(v) => setForm((f) => ({ ...f, fonte: v }))}>
                <SelectTrigger><SelectValue /></SelectTrigger>
                <SelectContent>
                  {Object.entries(FONTE_BUREAU_LABELS).map(([k, label]) => (
                    <SelectItem key={k} value={k}>{label}</SelectItem>
                  ))}
                </SelectContent>
              </Select>
            </div>
          </div>
          <div className="grid grid-cols-3 gap-3">
            <div className="space-y-1">
              <Label htmlFor="bureau-ranking">Ranking</Label>
              <Input id="bureau-ranking" type="number" min={1}
                value={form.ranking ?? ''}
                onChange={(e) => setForm((f) => ({ ...f, ranking: numero(e.target.value) }))} />
            </div>
            <div className="space-y-1">
              <Label htmlFor="bureau-ativo">Ativo total (R$)</Label>
              <Input id="bureau-ativo" type="number"
                value={form.ativo_total ?? ''}
                onChange={(e) => setForm((f) => ({ ...f, ativo_total: numero(e.target.value) }))} />
            </div>
            <div className="space-y-1">
              <Label htmlFor="bureau-carteira">Carteira de credito (R$)</Label>
              <Input id="bureau-carteira" type="number"
                value={form.carteira_credito ?? ''}
                onChange={(e) => setForm((f) => ({ ...f, carteira_credito: numero(e.target.value) }))} />
            </div>
            <div className="space-y-1">
              <Label htmlFor="bureau-depositos">Depositos (R$)</Label>
              <Input id="bureau-depositos" type="number"
                value={form.depositos ?? ''}
                onChange={(e) => setForm((f) => ({ ...f, depositos: numero(e.target.value) }))} />
            </div>
            <div className="space-y-1">
              <Label htmlFor="bureau-captacoes">Captacoes (R$)</Label>
              <Input id="bureau-captacoes" type="number"
                value={form.captacoes ?? ''}
                onChange={(e) => setForm((f) => ({ ...f, captacoes: numero(e.target.value) }))} />
            </div>
            <div className="space-y-1">
              <Label htmlFor="bureau-custodia">Recursos sob custodia (R$)</Label>
              <Input id="bureau-custodia" type="number"
                value={form.recursos_custodia ?? ''}
                onChange={(e) => setForm((f) => ({ ...f, recursos_custodia: numero(e.target.value) }))} />
            </div>
            <div className="space-y-1">
              <Label htmlFor="bureau-pl">Patrimonio liquido (R$)</Label>
              <Input id="bureau-pl" type="number"
                value={form.patrimonio_liquido ?? ''}
                onChange={(e) => setForm((f) => ({ ...f, patrimonio_liquido: numero(e.target.value) }))} />
            </div>
            <div className="space-y-1">
              <Label htmlFor="bureau-basileia">Indice de Basileia (%)</Label>
              <Input id="bureau-basileia" type="number" step="0.01"
                value={form.indice_basileia ?? ''}
                onChange={(e) => setForm((f) => ({ ...f, indice_basileia: numero(e.target.value) }))} />
            </div>
            <div className="space-y-1">
              <Label htmlFor="bureau-associados">Associados</Label>
              <Input id="bureau-associados" type="number"
                value={form.numero_associados ?? ''}
                onChange={(e) => setForm((f) => ({ ...f, numero_associados: numero(e.target.value) }))} />
            </div>
            <div className="space-y-1">
              <Label htmlFor="bureau-pas">PAs (postos)</Label>
              <Input id="bureau-pas" type="number"
                value={form.numero_pas ?? ''}
                onChange={(e) => setForm((f) => ({ ...f, numero_pas: numero(e.target.value) }))} />
            </div>
            <div className="col-span-2 space-y-1">
              <Label htmlFor="bureau-url">URL da fonte</Label>
              <Input id="bureau-url" value={form.fonte_url ?? ''}
                placeholder="https://www.bcb.gov.br/ifdata"
                onChange={(e) => setForm((f) => ({ ...f, fonte_url: e.target.value || null }))} />
            </div>
          </div>
          <div className="space-y-1">
            <Label htmlFor="bureau-obs">Observacoes</Label>
            <Textarea id="bureau-obs" rows={2} value={form.observacoes ?? ''}
              onChange={(e) => setForm((f) => ({ ...f, observacoes: e.target.value || null }))} />
          </div>
          <p className="text-xs text-muted-foreground">
            Trimestre ja publicado nao e sobrescrito: ao salvar o mesmo trimestre, o sistema grava uma nova revisao e
            mantem o historico.
          </p>
        </div>
        <DialogFooter>
          <Button variant="outline" onClick={() => setOpen(false)}>Cancelar</Button>
          <Button onClick={submit}>Salvar</Button>
        </DialogFooter>
      </DialogContent>
    </Dialog>
  );
}

export function CooperativaIndicadoresCard({
  companyId,
  tipoCooperativa,
}: {
  companyId: string;
  tipoCooperativa?: string | null;
}) {
  const { indicadores, atual, isLoading } = useCooperativaIndicadores(companyId);
  const { registrarTrimestre } = useCooperativaIndicadoresMutations(companyId);

  const ehCooperativa =
    !!tipoCooperativa && ['CONFEDERACAO', 'CENTRAL', 'SINGULAR'].includes(tipoCooperativa);
  if (!ehCooperativa && indicadores.length === 0) return null;
  if (isLoading) return null;

  return (
    <Card>
      <CardHeader className="pb-2">
        <div className="flex items-center justify-between gap-2">
          <CardTitle className="text-sm flex items-center gap-2">
            <Landmark className="w-4 h-4 text-primary" />
            Bureau cooperativo - BCB/IF.data
            {atual && (
              <Badge variant="outline" className="text-xs">
                {new Date(atual.data_base).toLocaleDateString('pt-BR')}
              </Badge>
            )}
          </CardTitle>
          <TrimestreDialog
            onSave={(d) => registrarTrimestre.mutate(d)}
            trigger={
              <Button size="sm" variant="outline" className="gap-1">
                <Plus className="w-3.5 h-3.5" /> Trimestre
              </Button>
            }
          />
        </div>
      </CardHeader>
      <CardContent className="space-y-4">
        {!atual ? (
          <p className="text-sm text-muted-foreground">
            Nenhum trimestre registrado. Os numeros oficiais (ativo total, carteira, depositos, Basileia,
            associados e PAs) entram aqui a cada trimestre, com historico por data-base.
          </p>
        ) : (
          <>
            <div className="grid grid-cols-2 md:grid-cols-3 gap-3">
              <Indicador label="Ranking" valor={atual.ranking ? `${atual.ranking}o` : null} />
              <Indicador label="Ativo total" valor={formatCapitalSocial(atual.ativo_total)} />
              <Indicador label="Carteira de credito" valor={formatCapitalSocial(atual.carteira_credito)} />
              <Indicador label="Depositos" valor={formatCapitalSocial(atual.depositos)} />
              <Indicador label="Captacoes" valor={formatCapitalSocial(atual.captacoes)} />
              <Indicador label="Recursos sob custodia" valor={formatCapitalSocial(atual.recursos_custodia)} />
              <Indicador label="Patrimonio liquido" valor={formatCapitalSocial(atual.patrimonio_liquido)} />
              <Indicador
                label="Indice de Basileia"
                valor={atual.indice_basileia != null ? `${Number(atual.indice_basileia).toFixed(2)}%` : null}
              />
              <Indicador label="Associados" valor={atual.numero_associados?.toLocaleString('pt-BR') ?? null} />
              <Indicador label="PAs" valor={atual.numero_pas?.toLocaleString('pt-BR') ?? null} />
            </div>

            {indicadores.length > 1 && (
              <div className="space-y-1">
                <p className="text-xs text-muted-foreground flex items-center gap-1">
                  <History className="w-3 h-3" /> Historico por data-base ({indicadores.length})
                </p>
                <div className="space-y-1 max-h-40 overflow-y-auto">
                  {indicadores.map((i) => (
                    <div key={i.id} className="flex items-center gap-2 text-xs rounded px-2 py-1 hover:bg-muted/50">
                      <span className="font-mono">{new Date(i.data_base).toLocaleDateString('pt-BR')}</span>
                      <Badge variant="outline" className="text-[10px]">rev. {i.revisao}</Badge>
                      <span className="text-muted-foreground flex-1">
                        {FONTE_BUREAU_LABELS[i.fonte] ?? i.fonte}
                      </span>
                      <span>{formatCapitalSocial(i.ativo_total) ?? '-'}</span>
                      {i.fonte_url && (
                        <a
                          href={i.fonte_url}
                          target="_blank"
                          rel="noopener noreferrer"
                          aria-label="Abrir fonte"
                          className="text-primary"
                        >
                          <ExternalLink className="w-3 h-3" />
                        </a>
                      )}
                    </div>
                  ))}
                </div>
              </div>
            )}
          </>
        )}
      </CardContent>
    </Card>
  );
}