/**
 * Conteúdo da aba "Proteções" do rodízio (antes "Bloqueios", antes "Handoff").
 *
 * Desde 06/12/2026 o bloqueio de 60 dias / 10 por mês (`rodizio_bloquear_cliente`,
 * `rodizio_aprovar_bloqueio`) foi substituído pelas 20 empresas protegidas por vendedor
 * (`carteira_proteger` / `carteira_desproteger`, PR #557). Quem protege é o próprio vendedor, na
 * tela "Minha carteira" ou na ficha da empresa; aqui o gestor vê todas as listas com a data de
 * vencimento de cada proteção e pode retirar uma. Os bloqueios antigos ficam só como histórico.
 */
import { useState } from 'react';
import { Link } from 'react-router-dom';
import { History, Shield } from 'lucide-react';
import { Badge } from '@/components/ui/badge';
import { Button } from '@/components/ui/button';
import { Card, CardContent } from '@/components/ui/card';
import { Label } from '@/components/ui/label';
import { Skeleton } from '@/components/ui/skeleton';
import { Switch } from '@/components/ui/switch';
import { InlineEmptyState } from '@/components/ui/empty-state';
import { ProtegerEmpresaButton } from '@/components/carteira/ProtegerEmpresaButton';
import { useProtecoesGestor } from '@/hooks/useMinhaCarteira';
import { useRodizioBloqueios } from '@/hooks/useRodizioBloqueios';
import { formatarDataBr } from '@/lib/carteiraTextos';
import { BLOQUEIO_STATUS_LABELS } from '@/types/rodizio';
import type { ProtecaoGestor } from '@/types/carteira';

const FIM_TEXTO: Record<NonNullable<ProtecaoGestor['motivo_fim']>, string> = {
  COMPROU: 'Comprou',
  VENCEU: 'Venceu',
  RETIRADA: 'Retirada',
};

function agruparPorVendedor(lista: ProtecaoGestor[]): [string, ProtecaoGestor[]][] {
  const grupos = new Map<string, ProtecaoGestor[]>();
  for (const p of lista) {
    const chave = p.vendedor_nome ?? `Vendedor ${p.vendedor_id ?? '—'}`;
    grupos.set(chave, [...(grupos.get(chave) ?? []), p]);
  }
  return [...grupos.entries()];
}

function HistoricoBloqueios() {
  const { data: bloqueios = [], isLoading } = useRodizioBloqueios();
  if (isLoading || bloqueios.length === 0) return null;
  return (
    <details className="rounded-lg border p-3">
      <summary className="flex cursor-pointer items-center gap-2 text-sm font-semibold">
        <History className="h-4 w-4" /> Bloqueios do modelo antigo ({bloqueios.length}) — só histórico
      </summary>
      <ul className="mt-2 space-y-1 text-xs text-muted-foreground">
        {bloqueios.slice(0, 50).map((b) => (
          <li key={b.customer_id}>
            {b.company_nome ?? 'Empresa'} · {b.vendedor_nome ?? '—'} · {BLOQUEIO_STATUS_LABELS[b.status]}
            {b.bloqueado_ate ? ` até ${formatarDataBr(b.bloqueado_ate)}` : ''}
          </li>
        ))}
      </ul>
    </details>
  );
}

export default function HandoffQueueTab() {
  const [incluirEncerradas, setIncluirEncerradas] = useState(false);
  const { data: protecoes = [], isLoading, isError, refetch } = useProtecoesGestor(incluirEncerradas);
  const ativas = protecoes.filter((p) => p.encerrada_em === null).length;

  return (
    <div className="space-y-4">
      <div className="flex flex-wrap items-center justify-between gap-2">
        <h3 className="flex items-center gap-2 text-sm font-semibold">
          <Shield className="h-4 w-4 text-success" /> Empresas protegidas ({ativas} ativas)
        </h3>
        <div className="flex items-center gap-2">
          <Switch id="protecoes-encerradas" checked={incluirEncerradas} onCheckedChange={setIncluirEncerradas} />
          <Label htmlFor="protecoes-encerradas" className="text-sm">Mostrar encerradas (90 dias)</Label>
        </div>
      </div>
      <p className="text-xs text-muted-foreground">
        Cada vendedor protege até 20 prospects ou ex-clientes por 6 meses, na tela "Minha carteira". Aqui você vê
        todas as listas e pode retirar uma proteção.
      </p>

      {isLoading && [0, 1, 2].map((i) => <Skeleton key={i} className="h-16 w-full" />)}
      {isError && (
        <div role="alert" className="flex items-center justify-between gap-2 text-sm text-destructive">
          <span>Não foi possível carregar as proteções.</span>
          <Button size="sm" variant="outline" onClick={() => void refetch()}>Tentar novamente</Button>
        </div>
      )}
      {!isLoading && !isError && protecoes.length === 0 && (
        <InlineEmptyState icon={Shield} title="Nenhuma empresa protegida" description="Os vendedores ainda não protegeram nenhuma empresa." />
      )}

      {agruparPorVendedor(protecoes).map(([vendedor, lista]) => (
        <Card key={vendedor} className="border">
          <CardContent className="p-4">
            <p className="mb-2 text-sm font-semibold">
              {vendedor} <span className="font-normal text-muted-foreground">· {lista.filter((p) => !p.encerrada_em).length}/20</span>
            </p>
            <ul className="space-y-1.5">
              {lista.map((p) => (
                <li key={p.protecao_id} className="flex flex-wrap items-center justify-between gap-2 text-sm">
                  <div className="min-w-0">
                    {p.company_id
                      ? <Link to={`/empresas/${p.company_id}`} className="font-medium hover:underline">{p.empresa ?? 'Empresa'}</Link>
                      : <span className="font-medium">{p.empresa ?? 'Empresa'}</span>}
                    <span className="ml-2 text-xs text-muted-foreground">
                      desde {formatarDataBr(p.protegida_em)} · vence {formatarDataBr(p.expira_em)}
                    </span>
                  </div>
                  {p.motivo_fim
                    ? <Badge variant="outline">{FIM_TEXTO[p.motivo_fim]}</Badge>
                    : <ProtegerEmpresaButton customerId={p.customer_id} protegida podeProteger={false} />}
                </li>
              ))}
            </ul>
          </CardContent>
        </Card>
      ))}

      <HistoricoBloqueios />
    </div>
  );
}
