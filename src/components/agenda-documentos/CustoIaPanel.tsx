import { useState } from 'react';
import { Calculator } from 'lucide-react';
import { Button } from '@/components/ui/button';
import { Card, CardContent, CardHeader, CardTitle } from '@/components/ui/card';
import { Input } from '@/components/ui/input';
import { Label } from '@/components/ui/label';
import { Skeleton } from '@/components/ui/skeleton';
import { Select, SelectContent, SelectItem, SelectTrigger, SelectValue } from '@/components/ui/select';
import { CAMBIO_FIXO_BRL, formatarBrl, formatarUsd, validarCusto } from '@/hooks/agendaDocumentosRegras';
import { useEstimarCusto, useModelosIa } from '@/hooks/useModelosNpsCusto';

export function CustoIaPanel() {
  const { data: modelos = [], isLoading, isError, refetch } = useModelosIa();
  const estimar = useEstimarCusto();
  const [form, setForm] = useState({ modelo: '', entrada: '', saida: '' });
  const [tocado, setTocado] = useState(false);
  const erro = tocado ? validarCusto(form) : null;
  const set = (k: keyof typeof form, v: string) => setForm((f) => ({ ...f, [k]: v }));

  const calcular = () => {
    setTocado(true);
    if (validarCusto(form)) return;
    estimar.mutate(form);
  };

  return (
    <Card>
      <CardHeader><CardTitle className="flex items-center gap-2 text-base"><Calculator className="h-4 w-4" /> Estimar custo de IA</CardTitle></CardHeader>
      <CardContent className="space-y-3">
        <p className="text-xs text-muted-foreground">Calcula o custo de uma chamada pela tabela de preços por milhão de tokens. O valor em reais usa câmbio fixo de R$ {CAMBIO_FIXO_BRL.toFixed(2).replace('.', ',')} por dólar.</p>
        {isLoading && <Skeleton className="h-10 w-full" />}
        {isError && <p className="text-sm text-destructive">Não foi possível carregar os modelos. <button className="underline" onClick={() => refetch()}>Tentar de novo</button></p>}
        {!isLoading && !isError && modelos.length === 0 && <p className="text-sm text-muted-foreground">Nenhum modelo com preço cadastrado.</p>}
        {modelos.length > 0 && (
          <div className="grid gap-3 sm:grid-cols-3">
            <div className="space-y-1"><Label>Modelo</Label>
              <Select value={form.modelo} onValueChange={(v) => set('modelo', v)}>
                <SelectTrigger><SelectValue placeholder="Escolha o modelo" /></SelectTrigger>
                <SelectContent>{modelos.map((m) => <SelectItem key={m.model} value={m.model}>{m.provider} · {m.model}</SelectItem>)}</SelectContent>
              </Select></div>
            <div className="space-y-1"><Label htmlFor="ia-ent">Tokens de entrada</Label><Input id="ia-ent" inputMode="numeric" value={form.entrada} onChange={(e) => set('entrada', e.target.value)} aria-invalid={!!erro} /></div>
            <div className="space-y-1"><Label htmlFor="ia-sai">Tokens de saída</Label><Input id="ia-sai" inputMode="numeric" value={form.saida} onChange={(e) => set('saida', e.target.value)} aria-invalid={!!erro} /></div>
          </div>
        )}
        {erro && <p className="text-xs text-destructive">{erro}</p>}
        {modelos.length > 0 && <div className="flex justify-end"><Button size="sm" onClick={calcular} disabled={estimar.isPending}>Calcular custo</Button></div>}
        {estimar.data && (
          <dl className="grid gap-2 rounded-md border p-3 text-sm sm:grid-cols-4">
            <div><dt className="text-xs text-muted-foreground">Entrada</dt><dd className="font-medium">{formatarUsd(estimar.data.entradaUsd)}</dd></div>
            <div><dt className="text-xs text-muted-foreground">Saída</dt><dd className="font-medium">{formatarUsd(estimar.data.saidaUsd)}</dd></div>
            <div><dt className="text-xs text-muted-foreground">Total em dólar</dt><dd className="font-bold">{formatarUsd(estimar.data.totalUsd)}</dd></div>
            <div><dt className="text-xs text-muted-foreground">Total em reais</dt><dd className="font-bold">{formatarBrl(estimar.data.totalBrl)}</dd></div>
          </dl>
        )}
      </CardContent>
    </Card>
  );
}
