import { useState } from 'react';
import { Layers, Search } from 'lucide-react';
import { Badge } from '@/components/ui/badge';
import { Button } from '@/components/ui/button';
import { Card, CardContent, CardDescription, CardHeader, CardTitle } from '@/components/ui/card';
import { Checkbox } from '@/components/ui/checkbox';
import { Input } from '@/components/ui/input';
import { Skeleton } from '@/components/ui/skeleton';
import { InlineEmptyState } from '@/components/ui/empty-state';
import { AcoesLotePainel } from '@/components/carteira-lote/AcoesLotePainel';
import { useDebounce } from '@/hooks/useDebounce';
import { LIMITE_LOTE, ROTULO_STATUS, type StatusEmpresa } from '@/hooks/carteiraLoteRegras';
import { useBuscarEmpresas } from '@/hooks/useCarteiraLote';

const LIMITE_LISTA = 100;

/** Seleção explícita das empresas da carteira (até o limite do lote) e as ações em lote sobre elas. */
export function LoteEmpresasCard() {
  const [busca, setBusca] = useState('');
  const [selecionadas, setSelecionadas] = useState<ReadonlySet<string>>(new Set());
  const buscaAtiva = useDebounce(busca, 350);
  const { data: empresas = [], isLoading, isError, refetch } = useBuscarEmpresas({ busca: buscaAtiva, limite: LIMITE_LISTA });

  const alternar = (id: string, marcada: boolean) => {
    setSelecionadas((atual) => {
      const novo = new Set(atual);
      if (marcada) novo.add(id);
      else novo.delete(id);
      return novo;
    });
  };

  const selecionarVisiveis = () => {
    setSelecionadas((atual) => {
      const novo = new Set(atual);
      for (const e of empresas) {
        if (novo.size >= LIMITE_LOTE) break;
        novo.add(e.id);
      }
      return novo;
    });
  };

  const total = selecionadas.size;
  const acimaDoLimite = total > LIMITE_LOTE;

  return (
    <div className="space-y-4">
      <Card>
        <CardHeader className="pb-3">
          <CardTitle className="flex items-center gap-2 text-base"><Layers className="h-4 w-4" /> Selecionar empresas</CardTitle>
          <CardDescription>
            Marque as empresas da sua carteira que receberão a ação. Limite de {LIMITE_LOTE} por lote; nada é
            alterado sem confirmação.
          </CardDescription>
        </CardHeader>
        <CardContent className="space-y-3">
          <div className="flex flex-wrap items-center gap-2">
            <div className="relative min-w-56 flex-1">
              <Search className="absolute left-2.5 top-2.5 h-4 w-4 text-muted-foreground" />
              <Input className="pl-8" placeholder="Buscar por nome ou CNPJ" value={busca} onChange={(e) => setBusca(e.target.value)} />
            </div>
            <Button type="button" variant="outline" size="sm" disabled={empresas.length === 0} onClick={selecionarVisiveis}>
              Selecionar visíveis
            </Button>
            <Button type="button" variant="ghost" size="sm" disabled={total === 0} onClick={() => setSelecionadas(new Set())}>
              Limpar seleção
            </Button>
            <Badge variant={acimaDoLimite ? 'destructive' : 'secondary'}>{total} de {LIMITE_LOTE} selecionadas</Badge>
          </div>

          {isLoading && <Skeleton className="h-40" />}
          {isError && (
            <div className="flex items-center gap-2 text-sm text-destructive">
              Erro ao carregar as empresas.
              <Button type="button" size="sm" variant="outline" onClick={() => void refetch()}>Tentar de novo</Button>
            </div>
          )}
          {!isLoading && !isError && empresas.length === 0 && (
            <InlineEmptyState icon={Layers} title="Nenhuma empresa encontrada"
              description="Só aparecem empresas da sua carteira. Ajuste a busca." />
          )}
          {empresas.length > 0 && (
            <ul className="max-h-80 divide-y overflow-y-auto rounded-md border">
              {empresas.map((e) => (
                <li key={e.id}>
                  <label className="flex cursor-pointer items-center gap-3 px-3 py-2 text-sm hover:bg-muted/60">
                    <Checkbox checked={selecionadas.has(e.id)} onCheckedChange={(v) => alternar(e.id, v === true)}
                      aria-label={`Selecionar ${e.nome_crm}`} />
                    <span className="min-w-0 flex-1 truncate">{e.nome_crm}</span>
                    <span className="shrink-0 text-xs text-muted-foreground">{e.cnpj ?? 'sem CNPJ'}</span>
                    {e.status && (
                      <Badge variant="outline" className="shrink-0">
                        {ROTULO_STATUS[e.status as StatusEmpresa] ?? e.status}
                      </Badge>
                    )}
                  </label>
                </li>
              ))}
            </ul>
          )}
          {empresas.length === LIMITE_LISTA && (
            <p className="text-xs text-muted-foreground">Mostrando as primeiras {LIMITE_LISTA}; refine a busca para ver outras.</p>
          )}
        </CardContent>
      </Card>

      <AcoesLotePainel ids={[...selecionadas]} onConcluido={() => setSelecionadas(new Set())} />
    </div>
  );
}
