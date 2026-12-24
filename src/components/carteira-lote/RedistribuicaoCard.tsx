import { useState } from 'react';
import { RefreshCw, Scale, Shuffle } from 'lucide-react';
import { Alert, AlertDescription } from '@/components/ui/alert';
import { Badge } from '@/components/ui/badge';
import { Button } from '@/components/ui/button';
import { Card, CardContent, CardDescription, CardHeader, CardTitle } from '@/components/ui/card';
import { Checkbox } from '@/components/ui/checkbox';
import { InlineEmptyState } from '@/components/ui/empty-state';
import { Skeleton } from '@/components/ui/skeleton';
import { Table, TableBody, TableCell, TableHead, TableHeader, TableRow } from '@/components/ui/table';
import { ConfirmacaoDialog } from '@/components/carteira-lote/ConfirmacaoDialog';
import { EmpresasSemDonoCard } from '@/components/carteira-lote/EmpresasSemDonoCard';
import {
  FRASE_REDISTRIBUIR,
  LIMITE_DESTINOS_REDISTRIBUICAO,
  distribuicaoPrevista,
} from '@/hooks/carteiraLoteRegras';
import {
  usePerfisDestino,
  useRebalanceamento,
  useRedistribuirCarteira,
  useTotalMinhasEmpresas,
} from '@/hooks/useCarteiraEstrutura';

function AnaliseRebalanceamento() {
  const { data = [], isLoading, isError, refetch, isFetching } = useRebalanceamento();
  return (
    <Card>
      <CardHeader className="pb-3">
        <CardTitle className="flex items-center gap-2 text-base"><Scale className="h-4 w-4" /> Equilíbrio das carteiras</CardTitle>
        <CardDescription>
          Análise apenas de leitura: compara a carteira de cada usuário ativo com a média. Positivo = abaixo da média; negativo =
          acima. Considera o que o seu acesso permite ver.
        </CardDescription>
      </CardHeader>
      <CardContent className="space-y-3">
        <Button type="button" size="sm" variant="outline" disabled={isFetching} onClick={() => void refetch()}>
          <RefreshCw className={`mr-1.5 h-4 w-4 ${isFetching ? 'animate-spin' : ''}`} /> Atualizar análise
        </Button>
        {isLoading && <Skeleton className="h-32" />}
        {isError && <p className="text-sm text-destructive">Erro ao calcular o equilíbrio das carteiras.</p>}
        {!isLoading && !isError && data.length === 0 && (
          <InlineEmptyState icon={Scale} title="Sem dados para comparar" description="Nenhum usuário ativo com carteira visível." />
        )}
        {data.length > 0 && (
          <Table>
            <TableHeader>
              <TableRow>
                <TableHead>Usuário</TableHead>
                <TableHead className="text-right">Empresas</TableHead>
                <TableHead className="text-right">Diferença para a média</TableHead>
              </TableRow>
            </TableHeader>
            <TableBody>
              {data.map((l) => (
                <TableRow key={l.user_name}>
                  <TableCell>{l.user_name}</TableCell>
                  <TableCell className="text-right">{l.before_count}</TableCell>
                  <TableCell className="text-right">
                    <Badge variant={l.change === 0 ? 'secondary' : l.change > 0 ? 'outline' : 'destructive'}>
                      {l.change > 0 ? `+${l.change}` : l.change}
                    </Badge>
                  </TableCell>
                </TableRow>
              ))}
            </TableBody>
          </Table>
        )}
      </CardContent>
    </Card>
  );
}

function RedistribuirMinhaCarteira() {
  const [destinos, setDestinos] = useState<readonly string[]>([]);
  const [confirmando, setConfirmando] = useState(false);
  const { data: total = 0, isLoading: carregandoTotal } = useTotalMinhasEmpresas();
  const { data: perfis = [], isLoading: carregandoPerfis, isError: erroPerfis } = usePerfisDestino();
  const redistribuir = useRedistribuirCarteira();

  const alternar = (id: string, marcado: boolean) =>
    setDestinos((atual) => (marcado ? [...atual.filter((d) => d !== id), id] : atual.filter((d) => d !== id)));

  const previsao = distribuicaoPrevista(total, destinos.length);
  const pronto = destinos.length > 0 && destinos.length <= LIMITE_DESTINOS_REDISTRIBUICAO && total > 0;

  const executar = () =>
    redistribuir.mutate(
      { destinos, totalEmpresas: total },
      { onSuccess: () => { setConfirmando(false); setDestinos([]); }, onError: () => setConfirmando(false) },
    );

  return (
    <Card>
      <CardHeader className="pb-3">
        <CardTitle className="flex items-center gap-2 text-base"><Shuffle className="h-4 w-4" /> Redistribuir minha carteira</CardTitle>
        <CardDescription>
          Passa TODAS as suas empresas ativas para os usuários escolhidos, em rodízio pela ordem de cadastro. Só dá para
          redistribuir a própria carteira.
        </CardDescription>
      </CardHeader>
      <CardContent className="space-y-3">
        {carregandoTotal || carregandoPerfis ? <Skeleton className="h-24" /> : (
          <>
            <p className="text-sm">Sua carteira tem <strong>{total}</strong> {total === 1 ? 'empresa' : 'empresas'}.</p>
            {erroPerfis && (
              <Alert variant="destructive"><AlertDescription>Não foi possível listar os usuários de destino.</AlertDescription></Alert>
            )}
            {!erroPerfis && perfis.length === 0 && (
              <InlineEmptyState icon={Shuffle} title="Nenhum destino disponível"
                description="A lista de usuários só é liberada a administradores. Peça a um administrador para redistribuir." />
            )}
            {perfis.length > 0 && (
              <ul className="max-h-60 divide-y overflow-y-auto rounded-md border">
                {perfis.map((p) => {
                  const posicao = destinos.indexOf(p.id);
                  return (
                    <li key={p.id}>
                      <label className="flex cursor-pointer items-center gap-3 px-3 py-2 text-sm hover:bg-muted/60">
                        <Checkbox checked={posicao >= 0} disabled={redistribuir.isPending}
                          onCheckedChange={(v) => alternar(p.id, v === true)} aria-label={`Destino ${p.nome}`} />
                        <span className="flex-1 truncate">{p.nome}</span>
                        {posicao >= 0 && <Badge variant="secondary">receberá {previsao[posicao]}</Badge>}
                      </label>
                    </li>
                  );
                })}
              </ul>
            )}
            <Button type="button" variant="destructive" disabled={!pronto || redistribuir.isPending}
              onClick={() => setConfirmando(true)}>
              Redistribuir {total} {total === 1 ? 'empresa' : 'empresas'} para {destinos.length}{' '}
              {destinos.length === 1 ? 'usuário' : 'usuários'}
            </Button>
          </>
        )}
      </CardContent>
      <ConfirmacaoDialog aberto={confirmando} onFechar={() => setConfirmando(false)} destrutivo
        pendente={redistribuir.isPending} fraseDigitada={FRASE_REDISTRIBUIR}
        titulo="Redistribuir toda a sua carteira?"
        descricao={
          <>
            <p>
              <strong>{total}</strong> {total === 1 ? 'empresa deixará' : 'empresas deixarão'} de ser suas e irá
              {total === 1 ? '' : 'ão'} para {destinos.length} {destinos.length === 1 ? 'usuário' : 'usuários'}.
            </p>
            <p>Não há desfazer automático: para recuperar, o novo responsável precisa devolver as empresas.</p>
          </>
        }
        textoConfirmar="Redistribuir" onConfirmar={executar} />
    </Card>
  );
}

/** Análise de equilíbrio (rebalance_portfolio) e redistribuição da carteira própria (redistribute_portfolio). */
export function RedistribuicaoCard() {
  return (
    <div className="space-y-4">
      <EmpresasSemDonoCard />
      <AnaliseRebalanceamento />
      <RedistribuirMinhaCarteira />
    </div>
  );
}
