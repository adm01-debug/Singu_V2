import { useState } from 'react';
import { Loader2, Play } from 'lucide-react';
import { Alert, AlertDescription } from '@/components/ui/alert';
import { Button } from '@/components/ui/button';
import { Card, CardContent, CardHeader, CardTitle } from '@/components/ui/card';
import { Input } from '@/components/ui/input';
import { Label } from '@/components/ui/label';
import { Select, SelectContent, SelectItem, SelectTrigger, SelectValue } from '@/components/ui/select';
import { RadioGroup, RadioGroupItem } from '@/components/ui/radio-group';
import { ResultadoRotina } from '@/components/admin/ResultadoRotina';
import { ConfirmarRotina } from '@/components/recalculos/ConfirmarRotina';
import { SeletorBusca } from '@/components/recalculos/SeletorBusca';
import {
  LIMITE_LOTE_PADRAO, MODOS_SCORE, PERIODOS_RFM, ehModoScore, ehPeriodoRfm, validarLimiteLote, type ModoScore, type PeriodoRfm,
} from '@/hooks/recalculos.regras';
import {
  useBuscaEmpresas, useConsolidarMetricasRfm, useRecalcularRfmEmpresa, useRecalcularScoreLeads, type OpcaoBusca,
} from '@/hooks/useRecalculos';

function CardScoreLeads() {
  const recalcular = useRecalcularScoreLeads();
  const [modo, setModo] = useState<ModoScore>('desatualizados');
  const [limite, setLimite] = useState(String(LIMITE_LOTE_PADRAO));
  const erroLimite = validarLimiteLote(limite);
  const executar = () => recalcular.mutate({ modo, limite });

  return (
    <Card>
      <CardHeader><CardTitle className="text-base">Score dos leads (empresas)</CardTitle></CardHeader>
      <CardContent className="space-y-4">
        <p className="text-sm text-muted-foreground">
          O banco tem três rotinas de score que fazem coisas diferentes. Escolha uma: elas gravam o score direto nas empresas da sua carteira.
        </p>
        <RadioGroup value={modo} onValueChange={(v) => { if (ehModoScore(v)) setModo(v); }} className="space-y-2">
          {(Object.keys(MODOS_SCORE) as ModoScore[]).map((m) => (
            <div key={m} className="flex items-start gap-2 rounded-md border p-3">
              <RadioGroupItem value={m} id={`modo-${m}`} className="mt-1" />
              <Label htmlFor={`modo-${m}`} className="space-y-1 font-normal">
                <span className="block font-medium">{MODOS_SCORE[m].rotulo}</span>
                <span className="block text-sm text-muted-foreground">{MODOS_SCORE[m].descricao}</span>
              </Label>
            </div>
          ))}
        </RadioGroup>
        <div className="flex flex-wrap items-end gap-3">
          <div className="space-y-1">
            <Label htmlFor="limite-score">Limite de empresas</Label>
            <Input id="limite-score" className="w-32" inputMode="numeric" value={limite} onChange={(e) => setLimite(e.target.value)} aria-invalid={!!erroLimite} />
          </div>
          <ConfirmarRotina
            rotulo="Recalcular scores" titulo="Recalcular o score dos leads?" pendente={recalcular.isPending} desabilitado={!!erroLimite}
            descricao={`${MODOS_SCORE[modo].rotulo}: até ${Number(limite).toLocaleString('pt-BR')} empresas serão recalculadas e o score antigo será substituído. Não dá para desfazer.`}
            onConfirmar={executar}
          />
        </div>
        {erroLimite && <p className="text-xs text-destructive">{erroLimite}</p>}
        <Alert>
          <AlertDescription className="text-xs">
            O sistema já recalcula os scores sozinho toda madrugada. Esta tela serve para atualizar na hora, depois de uma importação ou correção em massa.
            Perfis de gestor e administrador enxergam empresas de outros vendedores e podem receber erro de permissão: a rotina só grava na própria carteira.
          </AlertDescription>
        </Alert>
        {recalcular.data && <ResultadoRotina nome={`score-leads-${recalcular.data.modo}`} resultado={recalcular.data.resultado} ms={recalcular.data.ms} />}
      </CardContent>
    </Card>
  );
}

function CardRfmEmpresa() {
  const rfm = useRecalcularRfmEmpresa();
  const [termo, setTermo] = useState('');
  const [empresa, setEmpresa] = useState<OpcaoBusca | null>(null);
  const busca = useBuscaEmpresas(termo);

  return (
    <Card>
      <CardHeader><CardTitle className="text-base">RFM de uma empresa</CardTitle></CardHeader>
      <CardContent className="space-y-3">
        <p className="text-sm text-muted-foreground">
          Recalcula recência (última interação), frequência (interações no último ano) e valor (negócios ganhos) da empresa, com notas de 1 a 5.
        </p>
        <SeletorBusca
          id="busca-empresa-rfm" rotulo="Empresa da sua carteira" placeholder="Digite ao menos 2 letras do nome"
          termo={termo} onTermo={setTermo} opcoes={busca.data ?? []} carregando={busca.isFetching} erro={busca.isError}
          selecionado={empresa} onEscolher={setEmpresa}
        />
        <Button size="sm" disabled={!empresa || rfm.isPending} onClick={() => { if (empresa) rfm.mutate(empresa.id); }}>
          {rfm.isPending ? <Loader2 className="mr-1 h-4 w-4 animate-spin" /> : <Play className="mr-1 h-4 w-4" />}Recalcular RFM
        </Button>
        {rfm.data && <ResultadoRotina nome="rfm-empresa" resultado={rfm.data.resultado} ms={rfm.data.ms} />}
      </CardContent>
    </Card>
  );
}

function CardMetricasRfm() {
  const consolidar = useConsolidarMetricasRfm();
  const [periodo, setPeriodo] = useState<PeriodoRfm>('monthly');
  return (
    <Card>
      <CardHeader><CardTitle className="text-base">Métricas RFM do período</CardTitle></CardHeader>
      <CardContent className="space-y-3">
        <p className="text-sm text-muted-foreground">
          Consolida as análises RFM da sua carteira no período: quantas empresas em cada segmento (campeões, em risco, perdidas…), nota média e receita. Substitui o consolidado já gravado para o mesmo período.
        </p>
        <div className="flex flex-wrap items-end gap-3">
          <div className="space-y-1">
            <Label htmlFor="periodo-rfm">Período</Label>
            <Select value={periodo} onValueChange={(v) => { if (ehPeriodoRfm(v)) setPeriodo(v); }}>
              <SelectTrigger id="periodo-rfm" className="w-48"><SelectValue /></SelectTrigger>
              <SelectContent>
                {(Object.keys(PERIODOS_RFM) as PeriodoRfm[]).map((p) => <SelectItem key={p} value={p}>{PERIODOS_RFM[p]}</SelectItem>)}
              </SelectContent>
            </Select>
          </div>
          <Button size="sm" disabled={consolidar.isPending} onClick={() => consolidar.mutate(periodo)}>
            {consolidar.isPending ? <Loader2 className="mr-1 h-4 w-4 animate-spin" /> : <Play className="mr-1 h-4 w-4" />}Consolidar
          </Button>
        </div>
        {consolidar.data && <ResultadoRotina nome="rfm-metricas" resultado={consolidar.data.resultado} ms={consolidar.data.ms} />}
      </CardContent>
    </Card>
  );
}

export function PainelScores() {
  return (
    <div className="space-y-4">
      <CardScoreLeads />
      <CardRfmEmpresa />
      <CardMetricasRfm />
    </div>
  );
}
