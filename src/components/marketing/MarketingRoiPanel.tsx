import { useMemo, useState } from 'react';
import { Plus } from 'lucide-react';
import { Button } from '@/components/ui/button';
import { Card, CardContent, CardHeader, CardTitle } from '@/components/ui/card';
import { Input } from '@/components/ui/input';
import { Label } from '@/components/ui/label';
import { Skeleton } from '@/components/ui/skeleton';
import { Select, SelectContent, SelectItem, SelectTrigger, SelectValue } from '@/components/ui/select';
import { Table, TableBody, TableCell, TableHead, TableHeader, TableRow } from '@/components/ui/table';
import {
  ROI_CHANNELS, computeRoiMetrics, useCreateMarketingRoi, useMarketingRoi, validateRoi, type RoiInput,
} from '@/hooks/useMarketingRoi';

const brl = (n: number | null) => (n == null ? '—' : n.toLocaleString('pt-BR', { style: 'currency', currency: 'BRL' }));
const pct = (n: number | null) => (n == null ? '—' : `${n.toFixed(1)}%`);

const EMPTY: RoiInput = {
  channel: '', investment: 0, period_start: '', period_end: '',
  leads_generated: 0, customers_acquired: 0, revenue_generated: 0,
};

export function MarketingRoiPanel() {
  const { data: rows = [], isLoading, isError, refetch } = useMarketingRoi();
  const create = useCreateMarketingRoi();
  const [form, setForm] = useState<RoiInput>(EMPTY);
  const [open, setOpen] = useState(false);
  const [touched, setTouched] = useState(false);
  const error = touched ? validateRoi(form) : null;

  const byChannel = useMemo(() => {
    const acc = new Map<string, { investment: number; leads_generated: number; customers_acquired: number; revenue_generated: number }>();
    for (const r of rows) {
      const cur = acc.get(r.channel) ?? { investment: 0, leads_generated: 0, customers_acquired: 0, revenue_generated: 0 };
      cur.investment += Number(r.investment ?? 0);
      cur.leads_generated += r.leads_generated ?? 0;
      cur.customers_acquired += r.customers_acquired ?? 0;
      cur.revenue_generated += Number(r.revenue_generated ?? 0);
      acc.set(r.channel, cur);
    }
    return [...acc.entries()].map(([channel, v]) => ({ channel, ...v, ...computeRoiMetrics(v) }))
      .sort((a, b) => (b.roi ?? -Infinity) - (a.roi ?? -Infinity));
  }, [rows]);

  const num = (k: keyof RoiInput) => (e: React.ChangeEvent<HTMLInputElement>) =>
    setForm((f) => ({ ...f, [k]: Number(e.target.value) }));

  const submit = () => {
    setTouched(true);
    if (validateRoi(form)) return;
    create.mutate(form, { onSuccess: () => { setForm(EMPTY); setTouched(false); setOpen(false); } });
  };

  return (
    <div className="space-y-4">
      <Card>
        <CardHeader className="flex flex-row items-center justify-between space-y-0">
          <CardTitle className="text-base">ROI por canal</CardTitle>
          {!open && <Button size="sm" onClick={() => setOpen(true)}><Plus className="mr-1 h-4 w-4" /> Registrar período</Button>}
        </CardHeader>
        <CardContent className="space-y-4">
          {open && (
            <div className="grid gap-3 rounded-md border p-3 sm:grid-cols-3">
              <div className="space-y-1">
                <Label>Canal</Label>
                <Select value={form.channel} onValueChange={(v) => setForm((f) => ({ ...f, channel: v }))}>
                  <SelectTrigger><SelectValue placeholder="Selecione" /></SelectTrigger>
                  <SelectContent>{ROI_CHANNELS.map((c) => <SelectItem key={c} value={c}>{c}</SelectItem>)}</SelectContent>
                </Select>
              </div>
              <div className="space-y-1"><Label htmlFor="roi-ini">Início</Label>
                <Input id="roi-ini" type="date" value={form.period_start} onChange={(e) => setForm((f) => ({ ...f, period_start: e.target.value }))} /></div>
              <div className="space-y-1"><Label htmlFor="roi-fim">Fim</Label>
                <Input id="roi-fim" type="date" value={form.period_end} onChange={(e) => setForm((f) => ({ ...f, period_end: e.target.value }))} /></div>
              <div className="space-y-1"><Label htmlFor="roi-inv">Investimento (R$)</Label>
                <Input id="roi-inv" type="number" min={0} step="0.01" value={form.investment} onChange={num('investment')} /></div>
              <div className="space-y-1"><Label htmlFor="roi-leads">Leads gerados</Label>
                <Input id="roi-leads" type="number" min={0} value={form.leads_generated} onChange={num('leads_generated')} /></div>
              <div className="space-y-1"><Label htmlFor="roi-cli">Clientes adquiridos</Label>
                <Input id="roi-cli" type="number" min={0} value={form.customers_acquired} onChange={num('customers_acquired')} /></div>
              <div className="space-y-1"><Label htmlFor="roi-rev">Receita gerada (R$)</Label>
                <Input id="roi-rev" type="number" min={0} step="0.01" value={form.revenue_generated} onChange={num('revenue_generated')} /></div>
              {error && <p className="text-xs text-destructive sm:col-span-3">{error}</p>}
              <div className="flex justify-end gap-2 sm:col-span-3">
                <Button variant="ghost" size="sm" onClick={() => setOpen(false)}>Cancelar</Button>
                <Button size="sm" onClick={submit} disabled={create.isPending}>Salvar</Button>
              </div>
            </div>
          )}

          {isLoading && <Skeleton className="h-24 w-full" />}
          {isError && <p className="text-sm text-destructive">Não foi possível carregar o ROI.{' '}
            <button className="underline" onClick={() => refetch()}>Tentar de novo</button></p>}
          {!isLoading && !isError && byChannel.length === 0 && (
            <p className="text-sm text-muted-foreground">Nenhum período registrado. Registre o investimento e o resultado de cada canal para ver ROI, CAC e custo por lead.</p>
          )}
          {byChannel.length > 0 && (
            <Table>
              <TableHeader>
                <TableRow>
                  <TableHead>Canal</TableHead><TableHead className="text-right">Investimento</TableHead>
                  <TableHead className="text-right">Receita</TableHead><TableHead className="text-right">ROI</TableHead>
                  <TableHead className="text-right">CAC</TableHead><TableHead className="text-right">Custo/lead</TableHead>
                  <TableHead className="text-right">Conversão</TableHead>
                </TableRow>
              </TableHeader>
              <TableBody>
                {byChannel.map((r) => (
                  <TableRow key={r.channel}>
                    <TableCell className="font-medium">{r.channel}</TableCell>
                    <TableCell className="text-right">{brl(r.investment)}</TableCell>
                    <TableCell className="text-right">{brl(r.revenue_generated)}</TableCell>
                    <TableCell className={`text-right ${r.roi != null && r.roi < 0 ? 'text-destructive' : ''}`}>{pct(r.roi)}</TableCell>
                    <TableCell className="text-right">{brl(r.cac)}</TableCell>
                    <TableCell className="text-right">{brl(r.cpl)}</TableCell>
                    <TableCell className="text-right">{pct(r.conversion)}</TableCell>
                  </TableRow>
                ))}
              </TableBody>
            </Table>
          )}
        </CardContent>
      </Card>
    </div>
  );
}
