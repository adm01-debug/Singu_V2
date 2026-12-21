import { AlertTriangle, Truck } from 'lucide-react';
import { format } from 'date-fns';
import { ptBR } from 'date-fns/locale';
import { Card, CardContent, CardHeader, CardTitle } from '@/components/ui/card';
import { Badge } from '@/components/ui/badge';
import { ExternalDataCard } from '@/components/ui/external-data-card';
import { situacaoDoPagamento, useComprasFornecedor, type SituacaoPagamento } from '@/hooks/useComprasFornecedor';

const moeda = (v?: number | null) => (v != null ? `R$ ${v.toLocaleString('pt-BR', { minimumFractionDigits: 2 })}` : '—');
const dia = (d?: string | null) => (d ? format(new Date(d), 'dd/MM/yy', { locale: ptBR }) : '—');

const PAGAMENTO: Record<SituacaoPagamento, { rotulo: string; variante: 'default' | 'secondary' | 'outline' } | null> = {
  pago: { rotulo: 'Pago', variante: 'default' },
  parcial: { rotulo: 'Pago em parte', variante: 'secondary' },
  a_pagar: { rotulo: 'A pagar', variante: 'outline' },
  sem_valor: null,
};

/**
 * Compras que fizemos com este fornecedor. A ordem de compra é do Promo Supply, o pagamento do
 * Promo Finance e a divergência de recebimento do Estoki: aqui aparece o resumo que chega pelos
 * eventos `compra.emitida`, `pagamento.efetuado` e `ocorrencia.aberta`.
 */
export function ComprasFornecedorCard({ companyId }: { companyId: string }) {
  const { data, isLoading, error, refetch } = useComprasFornecedor(companyId);
  const compras = data?.compras ?? [];
  const resumo = data?.resumo;

  return (
    <ExternalDataCard
      title="Compras com este fornecedor"
      icon={<Truck className="h-4 w-4" />}
      isLoading={isLoading}
      error={error as Error | null}
      onRetry={() => { void refetch(); }}
      hasData={compras.length > 0}
      emptyMessage="Nenhuma compra com este fornecedor chegou ao Singu ainda"
    >
      <Card data-testid="compras-fornecedor-card">
        <CardHeader className="pb-2">
          <CardTitle className="flex flex-wrap items-center justify-between gap-2 text-sm font-medium">
            <span className="flex items-center gap-2"><Truck className="h-4 w-4" /> Compras com este fornecedor</span>
            {resumo && (
              <span className="flex flex-wrap items-center gap-2 text-[11px] font-normal text-muted-foreground">
                <span>{resumo.totalCompras} compra(s) · {moeda(resumo.valorComprado)}</span>
                <span>Pago: {moeda(resumo.valorPago)}</span>
                <span>Última: {dia(resumo.ultimaCompra)}</span>
                {resumo.comprasComOcorrencia != null && (
                  <span>{resumo.comprasComOcorrencia}% das compras com divergência no recebimento</span>
                )}
              </span>
            )}
          </CardTitle>
        </CardHeader>
        <CardContent>
          <ul className="max-h-96 space-y-2 overflow-y-auto">
            {compras.map((c) => {
              const pagamento = PAGAMENTO[situacaoDoPagamento(c)];
              const ocorrencias = c.supplier_purchase_events.filter((e) => e.tipo === 'OCORRENCIA');
              return (
                <li key={c.id} className="rounded-md border border-border/50 p-2 text-xs">
                  <div className="flex items-center justify-between gap-2">
                    <span className="min-w-0">
                      <span className="block truncate font-medium text-foreground">Ordem {c.numero ?? c.origem_compra_id}</span>
                      <span className="text-muted-foreground">
                        Emitida {dia(c.emitida_em)}
                        {c.previsao_chegada ? ` · chegada prevista ${dia(c.previsao_chegada)}` : ''}
                        {` · ${c.qtd_itens} item(ns)`}
                        {c.pedidos_champions.length ? ` · pedido(s) ${c.pedidos_champions.join(', ')}` : ''}
                      </span>
                    </span>
                    <span className="flex shrink-0 flex-col items-end gap-1">
                      <span className="font-medium text-foreground">{moeda(c.valor_total)}</span>
                      {pagamento && <Badge variant={pagamento.variante} className="text-[10px]">{pagamento.rotulo}</Badge>}
                    </span>
                  </div>
                  {ocorrencias.length > 0 && (
                    <ul className="mt-2 space-y-1 border-t border-border/50 pt-2" aria-label="Divergências no recebimento">
                      {ocorrencias.map((o) => (
                        <li key={o.id} className="flex items-start gap-1.5 text-muted-foreground">
                          <AlertTriangle className="mt-0.5 h-3 w-3 shrink-0 text-destructive" aria-hidden="true" />
                          <span>
                            {dia(o.ocorrido_em)} · {o.motivo ?? 'Divergência no recebimento'}
                            {o.quantidade != null ? ` (${o.quantidade} un.)` : ''}
                          </span>
                        </li>
                      ))}
                    </ul>
                  )}
                </li>
              );
            })}
          </ul>
        </CardContent>
      </Card>
    </ExternalDataCard>
  );
}
