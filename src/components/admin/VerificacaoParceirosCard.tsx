import { useState } from 'react';
import { Loader2, Play } from 'lucide-react';
import { Button } from '@/components/ui/button';
import { Card, CardContent, CardHeader, CardTitle } from '@/components/ui/card';
import { Label } from '@/components/ui/label';
import { Select, SelectContent, SelectItem, SelectTrigger, SelectValue } from '@/components/ui/select';
import { ResultadoRotina } from '@/components/admin/ResultadoRotina';
import {
  ETAPAS_VERIFICACAO, PARCEIROS_VERIFICACAO, ehEtapaVerificacao, ehParceiroVerificacao, useExecutarRotina,
  type EtapaVerificacao, type ParceiroVerificacao,
} from '@/hooks/useSistemaAdmin';

/** Roda agora as verificações periódicas de homologação e score de transportadoras e fornecedores (geram alertas). */
export function VerificacaoParceirosCard() {
  const executar = useExecutarRotina();
  const [parceiro, setParceiro] = useState<ParceiroVerificacao>('transportadora');
  const [etapa, setEtapa] = useState<EtapaVerificacao>('diaria');
  return (
    <Card>
      <CardHeader><CardTitle className="text-base">Verificações de transportadoras e fornecedores</CardTitle></CardHeader>
      <CardContent className="space-y-3">
        <p className="text-sm text-muted-foreground">
          Confere homologações vencidas ou a vencer e scores fora da faixa, e cria os alertas correspondentes. Já roda sozinho todo dia; use aqui para antecipar depois de uma correção de cadastro.
        </p>
        <div className="flex flex-wrap items-end gap-3">
          <div className="space-y-1">
            <Label htmlFor="ver-parceiro">Parceiro</Label>
            <Select value={parceiro} onValueChange={(v) => { if (ehParceiroVerificacao(v)) setParceiro(v); }}>
              <SelectTrigger id="ver-parceiro" className="w-48"><SelectValue /></SelectTrigger>
              <SelectContent>{Object.entries(PARCEIROS_VERIFICACAO).map(([k, r]) => <SelectItem key={k} value={k}>{r}</SelectItem>)}</SelectContent>
            </Select>
          </div>
          <div className="space-y-1">
            <Label htmlFor="ver-etapa">Etapa</Label>
            <Select value={etapa} onValueChange={(v) => { if (ehEtapaVerificacao(v)) setEtapa(v); }}>
              <SelectTrigger id="ver-etapa" className="w-80"><SelectValue /></SelectTrigger>
              <SelectContent>{Object.entries(ETAPAS_VERIFICACAO).map(([k, r]) => <SelectItem key={k} value={k}>{r}</SelectItem>)}</SelectContent>
            </Select>
          </div>
          <Button size="sm" disabled={executar.isPending} onClick={() => executar.mutate({ acao: 'verificacao_parceiros', parceiro, etapa })}>
            {executar.isPending ? <Loader2 className="mr-1 h-4 w-4 animate-spin" /> : <Play className="mr-1 h-4 w-4" />}Executar
          </Button>
        </div>
        {executar.data && <ResultadoRotina nome={`verificacao-${parceiro}-${etapa}`} resultado={executar.data.resultado} ms={executar.data.ms} />}
      </CardContent>
    </Card>
  );
}
