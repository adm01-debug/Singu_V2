import { useState } from 'react';
import { Loader2, Play } from 'lucide-react';
import { Button } from '@/components/ui/button';
import { Card, CardContent, CardHeader, CardTitle } from '@/components/ui/card';
import { Input } from '@/components/ui/input';
import { Label } from '@/components/ui/label';
import { ResultadoRotina } from '@/components/admin/ResultadoRotina';
import { MESES_PREVISAO_PADRAO, validarMesesPrevisao } from '@/hooks/recalculos.regras';
import { useAtualizarProgressoMetas, useAvaliarRegrasAlerta, useGerarPrevisaoPipeline } from '@/hooks/useRecalculos';

function CardMetas() {
  const atualizar = useAtualizarProgressoMetas();
  return (
    <Card>
      <CardHeader><CardTitle className="text-base">Progresso das minhas metas</CardTitle></CardHeader>
      <CardContent className="space-y-3">
        <p className="text-sm text-muted-foreground">
          Reapura as suas metas do período atual (negócios ganhos, valor, interações, empresas novas e propostas aceitas) e marca como batidas as que passaram do alvo.
        </p>
        <Button size="sm" disabled={atualizar.isPending} onClick={() => atualizar.mutate()}>
          {atualizar.isPending ? <Loader2 className="mr-1 h-4 w-4 animate-spin" /> : <Play className="mr-1 h-4 w-4" />}Atualizar metas
        </Button>
        {atualizar.data && <ResultadoRotina nome="metas-reapuradas" resultado={atualizar.data.resultado} ms={atualizar.data.ms} />}
      </CardContent>
    </Card>
  );
}

function CardPrevisao() {
  const gerar = useGerarPrevisaoPipeline();
  const [meses, setMeses] = useState(String(MESES_PREVISAO_PADRAO));
  const erro = validarMesesPrevisao(meses);
  return (
    <Card>
      <CardHeader><CardTitle className="text-base">Previsão do funil</CardTitle></CardHeader>
      <CardContent className="space-y-3">
        <p className="text-sm text-muted-foreground">
          Soma, mês a mês, o valor dos seus negócios em aberto multiplicado pela probabilidade, pela data prevista de fechamento. Atualiza a previsão já salva para esses meses.
        </p>
        <div className="flex flex-wrap items-end gap-3">
          <div className="space-y-1">
            <Label htmlFor="meses-previsao">Meses à frente</Label>
            <Input id="meses-previsao" className="w-32" inputMode="numeric" value={meses} onChange={(e) => setMeses(e.target.value)} aria-invalid={!!erro} />
          </div>
          <Button size="sm" disabled={!!erro || gerar.isPending} onClick={() => gerar.mutate(meses)}>
            {gerar.isPending ? <Loader2 className="mr-1 h-4 w-4 animate-spin" /> : <Play className="mr-1 h-4 w-4" />}Gerar previsão
          </Button>
        </div>
        {erro && <p className="text-xs text-destructive">{erro}</p>}
        {gerar.data && <ResultadoRotina nome="previsao-funil" resultado={gerar.data.resultado} ms={gerar.data.ms} />}
      </CardContent>
    </Card>
  );
}

function CardRegrasAlerta() {
  const avaliacao = useAvaliarRegrasAlerta();
  return (
    <Card>
      <CardHeader><CardTitle className="text-base">Avaliar minhas regras de alerta</CardTitle></CardHeader>
      <CardContent className="space-y-3">
        <p className="text-sm text-muted-foreground">
          Confere agora as regras de alerta ativas (empresas sem interação e follow-ups vencidos) e mostra o que disparou. Só leitura: não cria nem altera nada.
        </p>
        <Button size="sm" disabled={avaliacao.isFetching} onClick={() => { void avaliacao.refetch(); }}>
          {avaliacao.isFetching ? <Loader2 className="mr-1 h-4 w-4 animate-spin" /> : <Play className="mr-1 h-4 w-4" />}Avaliar agora
        </Button>
        {avaliacao.isError && <p className="text-sm text-destructive">Não foi possível avaliar as regras agora.</p>}
        {avaliacao.data && <ResultadoRotina nome="regras-alerta" resultado={avaliacao.data.resultado} ms={avaliacao.data.ms} />}
      </CardContent>
    </Card>
  );
}

export function PainelMetas() {
  return (
    <div className="space-y-4">
      <CardMetas />
      <CardPrevisao />
      <CardRegrasAlerta />
    </div>
  );
}
