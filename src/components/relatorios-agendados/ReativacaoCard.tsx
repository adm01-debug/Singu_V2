import { useState } from 'react';
import { RotateCcw } from 'lucide-react';
import { Button } from '@/components/ui/button';
import { Card, CardContent, CardDescription, CardHeader, CardTitle } from '@/components/ui/card';
import { Input } from '@/components/ui/input';
import { Label } from '@/components/ui/label';
import { useSimularReativacao } from '@/hooks/useCampanhasERelatorios';
import { LIMITES } from '@/hooks/relatoriosAgendadosRegras';

const moeda = (v: number) => v.toLocaleString('pt-BR', { style: 'currency', currency: 'BRL' });

export function ReativacaoCard() {
  const simular = useSimularReativacao();
  const [nome, setNome] = useState('');
  const [dias, setDias] = useState('90');
  const resultado = simular.data;

  return (
    <Card>
      <CardHeader>
        <CardTitle className="flex items-center gap-2 text-base">
          <RotateCcw className="h-4 w-4" aria-hidden /> Simular campanha de reativação
        </CardTitle>
        <CardDescription>
          Conta os clientes ativos sem nenhuma interação no período e soma o valor dos negócios ganhos deles.
          É uma simulação: nenhuma campanha é gravada.
        </CardDescription>
      </CardHeader>
      <CardContent className="space-y-4">
        <div className="grid gap-4 sm:grid-cols-2">
          <div className="space-y-1.5">
            <Label htmlFor="re-nome">Nome da campanha</Label>
            <Input id="re-nome" value={nome} maxLength={LIMITES.nome} onChange={(e) => setNome(e.target.value)} />
          </div>
          <div className="space-y-1.5">
            <Label htmlFor="re-dias">Dias sem contato</Label>
            <Input id="re-dias" type="number" min={1} max={LIMITES.diasReativacaoMax} value={dias} onChange={(e) => setDias(e.target.value)} />
          </div>
        </div>
        <Button onClick={() => simular.mutate({ nome, dias })} disabled={simular.isPending}>
          {simular.isPending ? 'Calculando...' : 'Simular'}
        </Button>
        {simular.isError && !simular.isPending && (
          <p className="text-sm text-destructive">A simulação falhou. Ajuste os dados e tente de novo.</p>
        )}
        {resultado && (
          <dl className="grid gap-3 rounded-md border p-4 sm:grid-cols-3">
            <div><dt className="text-xs text-muted-foreground">Campanha</dt><dd className="text-sm font-medium">{resultado.campaign}</dd></div>
            <div><dt className="text-xs text-muted-foreground">Clientes a reativar</dt><dd className="text-sm font-medium">{resultado.candidates}</dd></div>
            <div><dt className="text-xs text-muted-foreground">Valor ganho histórico</dt><dd className="text-sm font-medium">{moeda(resultado.value)}</dd></div>
          </dl>
        )}
        {resultado?.candidates === 0 && (
          <p className="text-sm text-muted-foreground">Nenhum cliente parado nesse período.</p>
        )}
      </CardContent>
    </Card>
  );
}
