import { useState } from 'react';
import { format } from 'date-fns';
import { Target } from 'lucide-react';
import { Button } from '@/components/ui/button';
import { Card, CardContent, CardHeader, CardTitle } from '@/components/ui/card';
import { Input } from '@/components/ui/input';
import { Label } from '@/components/ui/label';
import { Progress } from '@/components/ui/progress';
import { Skeleton } from '@/components/ui/skeleton';
import { Select, SelectContent, SelectItem, SelectTrigger, SelectValue } from '@/components/ui/select';
import {
  PERIODOS_META, TIPOS_META, percentual, useMetasAcoes, useMetasPessoais, validarMeta, validarMetaVendas, validarValorMeta,
} from '@/hooks/useMetasPessoais';

const rotuloTipo = (v: string) => TIPOS_META.find((t) => t.value === v)?.label ?? v;
const dataBr = (iso: string) => format(new Date(`${iso}T12:00:00`), 'dd/MM/yyyy');

function SeletorTipo({ valor, onChange }: { valor: string; onChange: (v: string) => void }) {
  return (
    <Select value={valor} onValueChange={onChange}>
      <SelectTrigger><SelectValue placeholder="Selecione" /></SelectTrigger>
      <SelectContent>{TIPOS_META.map((t) => <SelectItem key={t.value} value={t.value}>{t.label}</SelectItem>)}</SelectContent>
    </Select>
  );
}

function AtualizarValor({ metaId, atual }: { metaId: string; atual: number | null }) {
  const { atualizarValor } = useMetasAcoes();
  const [valor, setValor] = useState(String(atual ?? 0));
  const erro = validarValorMeta(valor);
  return (
    <div className="flex items-center gap-2 pt-1">
      <Label htmlFor={`val-${metaId}`} className="text-xs">Valor atual</Label>
      <Input id={`val-${metaId}`} className="h-7 w-28" inputMode="decimal" value={valor} onChange={(e) => setValor(e.target.value)} aria-invalid={!!erro} />
      <Button size="sm" variant="outline" className="h-7" disabled={!!erro || atualizarValor.isPending} onClick={() => atualizarValor.mutate({ metaId, valor })}>Atualizar</Button>
    </div>
  );
}

function Barra({ rotulo, atual, alvo, periodo, acao }: { rotulo: string; atual: number | null; alvo: number; periodo: string; acao?: React.ReactNode }) {
  const pct = percentual(atual, alvo);
  return (
    <li className="space-y-1 rounded-md border px-3 py-2 text-sm">
      <div className="flex justify-between"><span className="font-medium">{rotulo}</span><span className="text-xs text-muted-foreground">{periodo}</span></div>
      <Progress value={pct} aria-label={`${rotulo}: ${pct}%`} />
      <p className="text-xs text-muted-foreground">{atual ?? 0} de {alvo} ({pct}%)</p>
      {acao}
    </li>
  );
}

export function MetasPanel() {
  const { data, isLoading, isError, refetch } = useMetasPessoais();
  const { criarMeta, definirMetaVendas } = useMetasAcoes();
  const [meta, setMeta] = useState({ tipo: '', periodo: 'monthly', alvo: '' });
  const [vendas, setVendas] = useState({ tipo: '', alvo: '', inicio: '', fim: '' });
  const [t1, setT1] = useState(false);
  const [t2, setT2] = useState(false);
  const e1 = t1 ? validarMeta(meta) : null;
  const e2 = t2 ? validarMetaVendas(vendas) : null;

  const enviarMeta = () => {
    setT1(true);
    if (validarMeta(meta)) return;
    criarMeta.mutate(meta, { onSuccess: () => { setMeta({ ...meta, alvo: '' }); setT1(false); } });
  };
  const enviarVendas = () => {
    setT2(true);
    if (validarMetaVendas(vendas)) return;
    const existe = (data?.vendas ?? []).some((g) => g.goal_type === vendas.tipo && g.period_start === vendas.inicio);
    if (existe && !window.confirm('Já existe uma meta deste tipo para este início de período. Ela será substituída. Continuar?')) return;
    definirMetaVendas.mutate(vendas, { onSuccess: () => { setVendas({ tipo: '', alvo: '', inicio: '', fim: '' }); setT2(false); } });
  };

  return (
    <div className="space-y-4">
      <Card>
        <CardHeader><CardTitle className="flex items-center gap-2 text-base"><Target className="h-4 w-4" /> Nova meta pessoal</CardTitle></CardHeader>
        <CardContent className="space-y-3">
          <div className="grid gap-3 sm:grid-cols-3">
            <div className="space-y-1"><Label>Tipo</Label><SeletorTipo valor={meta.tipo} onChange={(v) => setMeta({ ...meta, tipo: v })} /></div>
            <div className="space-y-1"><Label>Período</Label>
              <Select value={meta.periodo} onValueChange={(v) => setMeta({ ...meta, periodo: v })}>
                <SelectTrigger><SelectValue /></SelectTrigger>
                <SelectContent>{PERIODOS_META.map((p) => <SelectItem key={p.value} value={p.value}>{p.label}</SelectItem>)}</SelectContent>
              </Select></div>
            <div className="space-y-1"><Label htmlFor="mt-alvo">Alvo</Label><Input id="mt-alvo" inputMode="decimal" value={meta.alvo} onChange={(e) => setMeta({ ...meta, alvo: e.target.value })} /></div>
          </div>
          {e1 && <p className="text-xs text-destructive">{e1}</p>}
          <div className="flex justify-end"><Button size="sm" onClick={enviarMeta} disabled={criarMeta.isPending}>Criar meta</Button></div>
        </CardContent>
      </Card>

      <Card>
        <CardHeader><CardTitle className="text-base">Metas de vendas por período</CardTitle></CardHeader>
        <CardContent className="space-y-3">
          <div className="grid gap-3 sm:grid-cols-4">
            <div className="space-y-1"><Label>Tipo</Label><SeletorTipo valor={vendas.tipo} onChange={(v) => setVendas({ ...vendas, tipo: v })} /></div>
            <div className="space-y-1"><Label htmlFor="mv-alvo">Alvo (inteiro)</Label><Input id="mv-alvo" inputMode="numeric" value={vendas.alvo} onChange={(e) => setVendas({ ...vendas, alvo: e.target.value })} /></div>
            <div className="space-y-1"><Label htmlFor="mv-ini">Início</Label><Input id="mv-ini" type="date" value={vendas.inicio} onChange={(e) => setVendas({ ...vendas, inicio: e.target.value })} /></div>
            <div className="space-y-1"><Label htmlFor="mv-fim">Fim</Label><Input id="mv-fim" type="date" value={vendas.fim} onChange={(e) => setVendas({ ...vendas, fim: e.target.value })} /></div>
          </div>
          {e2 && <p className="text-xs text-destructive">{e2}</p>}
          <div className="flex justify-end"><Button size="sm" variant="outline" onClick={enviarVendas} disabled={definirMetaVendas.isPending}>Definir meta</Button></div>
        </CardContent>
      </Card>

      {isLoading && <Skeleton className="h-24 w-full" />}
      {isError && <p className="text-sm text-destructive">Não foi possível carregar as metas. <button className="underline" onClick={() => refetch()}>Tentar de novo</button></p>}
      {!isLoading && !isError && (data?.pessoais.length ?? 0) + (data?.vendas.length ?? 0) === 0 && <p className="text-sm text-muted-foreground">Nenhuma meta cadastrada ainda.</p>}
      <ul className="space-y-2">
        {(data?.pessoais ?? []).map((g) => (
          <Barra key={g.id} rotulo={rotuloTipo(g.goal_type)} atual={g.current_value} alvo={g.target_value} acao={<AtualizarValor metaId={g.id} atual={g.current_value} />}
            periodo={`${PERIODOS_META.find((p) => p.value === g.period_type)?.label ?? g.period_type} · ${dataBr(g.period_start)} a ${dataBr(g.period_end)}`} />
        ))}
        {(data?.vendas ?? []).map((g) => (
          <Barra key={g.id} rotulo={`Vendas: ${rotuloTipo(g.goal_type)}`} atual={g.current_value} alvo={g.target_value} periodo={`${dataBr(g.period_start)} a ${dataBr(g.period_end)}`} />
        ))}
      </ul>
    </div>
  );
}
