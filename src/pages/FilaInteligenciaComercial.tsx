import { useState } from 'react';
import { Helmet } from 'react-helmet-async';
import { ClipboardCheck } from 'lucide-react';
import { Card, CardContent, CardDescription, CardHeader, CardTitle } from '@/components/ui/card';
import { Skeleton } from '@/components/ui/skeleton';
import { Switch } from '@/components/ui/switch';
import { Label } from '@/components/ui/label';
import { Button } from '@/components/ui/button';
import { InlineEmptyState } from '@/components/ui/empty-state';
import { ValidacaoIcLinha } from '@/components/carteira/ValidacaoIcLinha';
import { useFilaIc } from '@/hooks/useFilaIc';
import { useRBAC } from '@/hooks/useRBAC';

/**
 * Fila da Inteligência Comercial: empresas novas cadastradas por vendedor que não compraram em 6 meses.
 * A IC tem 7 dias para dizer se a empresa é IPC (aprovar → rodízio) ou não (reprovar → fora da carteira
 * e do rodízio, com motivo). Gestor e admin acompanham; decidir é da IC (ou admin).
 */
export default function FilaInteligenciaComercial() {
  const [incluirDecididas, setIncluirDecididas] = useState(false);
  const { hasRole } = useRBAC();
  const podeDecidir = hasRole('inteligencia_comercial') || hasRole('admin');
  const { data = [], isLoading, isError, refetch } = useFilaIc(incluirDecididas);
  const pendentes = data.filter((v) => v.status === 'PENDENTE');
  const atrasadas = pendentes.filter((v) => v.atrasada).length;

  return (
    <>
      <Helmet>
        <title>Fila da Inteligência Comercial | SINGU</title>
        <meta name="description" content="Validação das empresas novas dos vendedores antes do rodízio." />
      </Helmet>
      <div className="container mx-auto max-w-6xl space-y-6 px-4 py-6">
        <div>
          <h1 className="text-2xl font-bold text-foreground">Fila da Inteligência Comercial</h1>
          <p className="text-sm text-muted-foreground">
            Empresas cadastradas por vendedor que não compraram em 6 meses. Prazo de 7 dias; enquanto isso elas
            continuam com o vendedor.
          </p>
        </div>
        <Card>
          <CardHeader className="flex flex-row flex-wrap items-start justify-between gap-3 pb-3">
            <div>
              <CardTitle className="flex items-center gap-2 text-base">
                <ClipboardCheck className="h-4 w-4" /> Pendentes ({pendentes.length})
                {atrasadas > 0 && <span className="text-sm font-normal text-destructive">· {atrasadas} atrasada(s)</span>}
              </CardTitle>
              <CardDescription>
                {podeDecidir ? 'Aprove se a empresa é IPC; reprove com o motivo se não for.' : 'Só a Inteligência Comercial (ou admin) decide. Você acompanha.'}
              </CardDescription>
            </div>
            <div className="flex items-center gap-2">
              <Switch id="ic-decididas" checked={incluirDecididas} onCheckedChange={setIncluirDecididas} />
              <Label htmlFor="ic-decididas" className="text-sm">Mostrar decididas (90 dias)</Label>
            </div>
          </CardHeader>
          <CardContent className="space-y-2">
            {isLoading && [0, 1, 2].map((i) => <Skeleton key={i} className="h-16 w-full" />)}
            {isError && (
              <div role="alert" className="flex items-center justify-between gap-2 text-sm text-destructive">
                <span>Não foi possível carregar a fila.</span>
                <Button size="sm" variant="outline" onClick={() => void refetch()}>Tentar novamente</Button>
              </div>
            )}
            {!isLoading && !isError && data.length === 0 && (
              <InlineEmptyState icon={ClipboardCheck} title="Fila vazia" description="Nenhuma empresa esperando validação." />
            )}
            {data.map((v) => <ValidacaoIcLinha key={v.validacao_id} v={v} podeDecidir={podeDecidir} />)}
          </CardContent>
        </Card>
      </div>
    </>
  );
}
