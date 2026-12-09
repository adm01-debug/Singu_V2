import { useState } from 'react';
import { Bot, Loader2 } from 'lucide-react';
import { Button } from '@/components/ui/button';
import { Card, CardContent, CardHeader, CardTitle } from '@/components/ui/card';
import { Input } from '@/components/ui/input';
import { Label } from '@/components/ui/label';
import { Select, SelectContent, SelectItem, SelectTrigger, SelectValue } from '@/components/ui/select';
import {
  ENTIDADES_AUTOMACAO, ehEntidadeAutomacao, resumoExecucaoAutomacao, validarExecucaoAutomacao, type EntidadeAutomacao,
} from '@/hooks/sistemaAdmin.regras';
import { useExecutarRotina, useRegrasAtivas } from '@/hooks/useSistemaAdmin';

/** Registra a execução de uma regra de automação para um registro (histórico e contador; não dispara as ações). */
export function ExecutarAutomacaoCard() {
  const executar = useExecutarRotina();
  const regras = useRegrasAtivas();
  const [regra, setRegra] = useState('');
  const [entidade, setEntidade] = useState<EntidadeAutomacao>('company');
  const [entidadeId, setEntidadeId] = useState('');
  const [tocado, setTocado] = useState(false);
  const erro = tocado ? validarExecucaoAutomacao(regra, entidadeId) : null;
  const resumo = executar.data ? resumoExecucaoAutomacao(executar.data.resultado) : null;
  const enviar = () => {
    setTocado(true);
    if (validarExecucaoAutomacao(regra, entidadeId)) return;
    executar.mutate({ acao: 'executar_automacao', regra_id: regra, entidade_tipo: entidade, entidade_id: entidadeId.trim() });
  };
  return (
    <Card>
      <CardHeader><CardTitle className="flex items-center gap-2 text-base"><Bot className="h-4 w-4" /> Registrar execução de automação</CardTitle></CardHeader>
      <CardContent className="space-y-3">
        <p className="text-sm text-muted-foreground">Grava no histórico que a regra rodou para o registro escolhido e soma 1 ao contador da regra. Não envia mensagem nem executa as ações da regra.</p>
        <div className="grid gap-3 sm:grid-cols-3">
          <div className="space-y-1">
            <Label htmlFor="au-regra">Regra ativa</Label>
            <Select value={regra} onValueChange={setRegra} disabled={regras.isLoading}>
              <SelectTrigger id="au-regra"><SelectValue placeholder={regras.isLoading ? 'Carregando…' : 'Escolha a regra'} /></SelectTrigger>
              <SelectContent>{(regras.data ?? []).map((r) => <SelectItem key={r.id} value={r.id}>{r.name}</SelectItem>)}</SelectContent>
            </Select>
            {regras.isError && <p role="alert" className="text-xs text-destructive">Não foi possível carregar as regras.</p>}
            {regras.isSuccess && regras.data.length === 0 && <p className="text-xs text-muted-foreground">Nenhuma regra ativa.</p>}
          </div>
          <div className="space-y-1">
            <Label htmlFor="au-tipo">Tipo do registro</Label>
            <Select value={entidade} onValueChange={(v) => { if (ehEntidadeAutomacao(v)) setEntidade(v); }}>
              <SelectTrigger id="au-tipo"><SelectValue /></SelectTrigger>
              <SelectContent>{Object.entries(ENTIDADES_AUTOMACAO).map(([k, r]) => <SelectItem key={k} value={k}>{r}</SelectItem>)}</SelectContent>
            </Select>
          </div>
          <div className="space-y-1">
            <Label htmlFor="au-id">Identificador (UUID)</Label>
            <Input id="au-id" value={entidadeId} onChange={(e) => setEntidadeId(e.target.value)} aria-invalid={!!erro} />
          </div>
        </div>
        {erro && <p role="alert" className="text-xs text-destructive">{erro}</p>}
        <div className="flex justify-end">
          <Button size="sm" disabled={executar.isPending} onClick={enviar}>
            {executar.isPending && <Loader2 className="mr-1 h-4 w-4 animate-spin" />}Registrar execução
          </Button>
        </div>
        {resumo && <p role="status" className={resumo.ok ? 'text-sm' : 'text-sm text-destructive'}>{resumo.texto}</p>}
      </CardContent>
    </Card>
  );
}
