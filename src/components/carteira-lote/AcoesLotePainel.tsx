import { useState } from 'react';
import { CalendarClock, ShieldAlert, UserCheck } from 'lucide-react';
import { Alert, AlertDescription } from '@/components/ui/alert';
import { Button } from '@/components/ui/button';
import { Card, CardContent, CardDescription, CardHeader, CardTitle } from '@/components/ui/card';
import { Input } from '@/components/ui/input';
import { Label } from '@/components/ui/label';
import { Select, SelectContent, SelectItem, SelectTrigger, SelectValue } from '@/components/ui/select';
import { Tabs, TabsContent, TabsList, TabsTrigger } from '@/components/ui/tabs';
import { Textarea } from '@/components/ui/textarea';
import { ConfirmacaoDialog } from '@/components/carteira-lote/ConfirmacaoDialog';
import {
  DIAS_MAX_FOLLOWUP,
  LIMITE_LOTE,
  LIMITE_OBSERVACAO,
  ROTULO_STATUS,
  STATUS_EMPRESA,
  dataLocalHoje,
  formatarDataBr,
  somarDias,
} from '@/hooks/carteiraLoteRegras';
import {
  useAgendarFollowupsLote,
  useAlterarStatusLote,
  useAtribuirVendedorLote,
  useUsuariosComercial,
} from '@/hooks/useCarteiraLote';

type Acao = 'vendedor' | 'status' | 'followup';

interface Props {
  ids: readonly string[];
  onConcluido: () => void;
}

function textoQuantidade(n: number): string {
  return `${n} ${n === 1 ? 'empresa' : 'empresas'}`;
}

/** Ações em lote sobre as empresas selecionadas; cada uma pede confirmação com a contagem. */
export function AcoesLotePainel({ ids, onConcluido }: Props) {
  const [acao, setAcao] = useState<Acao>('vendedor');
  const [vendedorId, setVendedorId] = useState('');
  const [status, setStatus] = useState('');
  const [data, setData] = useState('');
  const [observacao, setObservacao] = useState('');
  const [confirmando, setConfirmando] = useState(false);

  const { data: usuarios = [], isLoading: carregandoUsuarios } = useUsuariosComercial();
  const vendedores = usuarios.filter((u) => u.is_vendedor);
  const vendedor = vendedores.find((v) => String(v.id) === vendedorId);

  const atribuir = useAtribuirVendedorLote();
  const alterarStatus = useAlterarStatusLote();
  const agendar = useAgendarFollowupsLote();
  const pendente = atribuir.isPending || alterarStatus.isPending || agendar.isPending;

  const total = ids.length;
  const hoje = dataLocalHoje();
  const semSelecao = total === 0;
  const campoPronto = acao === 'vendedor' ? vendedorId !== '' : acao === 'status' ? status !== '' : data !== '';

  const fechar = () => setConfirmando(false);
  const concluido = () => { fechar(); onConcluido(); };

  const executar = () => {
    // Em caso de erro (regra ou banco) o toast já foi mostrado: a seleção fica para nova tentativa.
    if (acao === 'vendedor') atribuir.mutate({ companyIds: ids, vendedor }, { onSuccess: concluido, onError: fechar });
    else if (acao === 'status') alterarStatus.mutate({ companyIds: ids, status }, { onSuccess: concluido, onError: fechar });
    else agendar.mutate({ companyIds: ids, data, observacao }, { onSuccess: concluido, onError: fechar });
  };

  const descricaoAcao = (): string => {
    if (acao === 'vendedor') return `passar a carteira de ${textoQuantidade(total)} para ${vendedor?.name ?? 'o vendedor escolhido'}`;
    if (acao === 'status') return `marcar ${textoQuantidade(total)} como ${ROTULO_STATUS[status as keyof typeof ROTULO_STATUS] ?? status}`;
    return `agendar follow-up em ${data ? formatarDataBr(data) : '...'} para ${textoQuantidade(total)}`;
  };

  return (
    <Card>
      <CardHeader className="pb-3">
        <CardTitle className="text-base">Ação em lote</CardTitle>
        <CardDescription>
          {semSelecao ? 'Selecione ao menos uma empresa acima.' : `${textoQuantidade(total)} selecionada${total === 1 ? '' : 's'}.`}
        </CardDescription>
      </CardHeader>
      <CardContent className="space-y-4">
        <Tabs value={acao} onValueChange={(v) => setAcao(v as Acao)}>
          <TabsList className="grid w-full grid-cols-3">
            <TabsTrigger value="vendedor"><UserCheck className="mr-1.5 h-4 w-4" /> Vendedor</TabsTrigger>
            <TabsTrigger value="status"><ShieldAlert className="mr-1.5 h-4 w-4" /> Status</TabsTrigger>
            <TabsTrigger value="followup"><CalendarClock className="mr-1.5 h-4 w-4" /> Follow-up</TabsTrigger>
          </TabsList>

          <TabsContent value="vendedor" className="space-y-2 pt-3">
            <Label>Novo vendedor</Label>
            <Select value={vendedorId} onValueChange={setVendedorId} disabled={pendente || carregandoUsuarios}>
              <SelectTrigger><SelectValue placeholder={carregandoUsuarios ? 'Carregando...' : 'Escolha o vendedor'} /></SelectTrigger>
              <SelectContent>
                {vendedores.map((v) => (
                  <SelectItem key={v.id} value={String(v.id)}>
                    {v.name}{v.afastado_ate && v.afastado_ate >= hoje ? ` (afastado até ${formatarDataBr(v.afastado_ate)})` : ''}
                  </SelectItem>
                ))}
              </SelectContent>
            </Select>
            <p className="text-xs text-muted-foreground">
              Atualiza o vendedor do registro de cliente. Empresas ainda sem cliente cadastrado não são afetadas.
            </p>
          </TabsContent>

          <TabsContent value="status" className="space-y-2 pt-3">
            <Label>Novo status</Label>
            <Select value={status} onValueChange={setStatus} disabled={pendente}>
              <SelectTrigger><SelectValue placeholder="Escolha o status" /></SelectTrigger>
              <SelectContent>
                {STATUS_EMPRESA.map((s) => <SelectItem key={s} value={s}>{ROTULO_STATUS[s]}</SelectItem>)}
              </SelectContent>
            </Select>
          </TabsContent>

          <TabsContent value="followup" className="space-y-3 pt-3">
            <div className="space-y-1.5">
              <Label htmlFor="data-followup">Data do follow-up</Label>
              <Input id="data-followup" type="date" value={data} min={hoje} max={somarDias(hoje, DIAS_MAX_FOLLOWUP)}
                disabled={pendente} onChange={(e) => setData(e.target.value)} />
            </div>
            <div className="space-y-1.5">
              <Label htmlFor="obs-followup">Observação (opcional)</Label>
              <Textarea id="obs-followup" rows={2} maxLength={LIMITE_OBSERVACAO} value={observacao}
                disabled={pendente} onChange={(e) => setObservacao(e.target.value)} />
            </div>
            <p className="text-xs text-muted-foreground">
              Registra uma nota com a data de retorno em cada empresa. Repetir o agendamento cria notas duplicadas.
            </p>
          </TabsContent>
        </Tabs>

        {total > LIMITE_LOTE && (
          <Alert variant="destructive"><AlertDescription>Reduza a seleção para no máximo {LIMITE_LOTE} empresas.</AlertDescription></Alert>
        )}

        <Button type="button" disabled={semSelecao || total > LIMITE_LOTE || !campoPronto || pendente} onClick={() => setConfirmando(true)}>
          Aplicar em {textoQuantidade(total)}
        </Button>
      </CardContent>

      <ConfirmacaoDialog aberto={confirmando} onFechar={fechar} pendente={pendente}
        titulo="Confirmar ação em lote"
        descricao={<p>Você vai {descricaoAcao()}. Confira a contagem: serão alteradas <strong>{textoQuantidade(total)}</strong>.</p>}
        textoConfirmar={`Aplicar em ${textoQuantidade(total)}`}
        onConfirmar={executar} />
    </Card>
  );
}
