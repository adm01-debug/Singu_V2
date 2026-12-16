import { ShoppingBag, FileText } from 'lucide-react';
import { format } from 'date-fns';
import { ptBR } from 'date-fns/locale';
import { Card, CardContent, CardHeader, CardTitle } from '@/components/ui/card';
import { Badge } from '@/components/ui/badge';
import { ExternalDataCard } from '@/components/ui/external-data-card';
import { situacaoDoOrcamento, useComprasOrcamentos, type SituacaoOrcamento } from '@/hooks/useComprasOrcamentos';

interface Props {
  companyId?: string;
  contactId?: string;
}

const moeda = (v?: number | null) => (v != null ? `R$ ${v.toLocaleString('pt-BR', { minimumFractionDigits: 2 })}` : '—');
// Datas sem hora (AAAA-MM-DD) são lidas como dia local, para não voltar um dia no fuso do Brasil.
const dia = (d?: string | null) => (d ? format(new Date(d.length === 10 ? `${d}T12:00:00` : d), 'dd/MM/yy', { locale: ptBR }) : '—');

const SITUACAO: Record<SituacaoOrcamento, { rotulo: string; variante: 'default' | 'secondary' | 'outline' }> = {
  convertido: { rotulo: 'Virou pedido', variante: 'default' },
  aberto: { rotulo: 'Em aberto', variante: 'secondary' },
  vencido: { rotulo: 'Vencido', variante: 'outline' },
};

/**
 * Compras e orçamentos do cliente. O pedido é do Promo Champions e o orçamento do Promo Gifts:
 * aqui aparece só o resumo que chega pelos eventos `pedido.formalizado` e `orcamento.enviado`.
 */
export function ComprasOrcamentosCard({ companyId, contactId }: Props) {
  const { data, isLoading, error, refetch } = useComprasOrcamentos({ companyId, contactId });
  const compras = data?.compras ?? [];
  const orcamentos = data?.orcamentos ?? [];
  const resumo = data?.resumo;
  const de = contactId ? 'deste contato' : 'desta empresa';

  return (
    <ExternalDataCard
      title="Compras e orçamentos"
      icon={<ShoppingBag className="h-4 w-4" />}
      isLoading={isLoading}
      error={error as Error | null}
      onRetry={() => { void refetch(); }}
      hasData={compras.length + orcamentos.length > 0}
      emptyMessage={`Nenhuma compra ou orçamento ${de} chegou ao Singu ainda`}
    >
      <Card data-testid="compras-orcamentos-card">
        <CardHeader className="pb-2">
          <CardTitle className="flex flex-wrap items-center justify-between gap-2 text-sm font-medium">
            <span className="flex items-center gap-2"><ShoppingBag className="h-4 w-4" /> Compras e orçamentos</span>
            {resumo && (
              <span className="flex flex-wrap items-center gap-2 text-[11px] font-normal text-muted-foreground">
                <span>{resumo.totalCompras} compra(s) · {moeda(resumo.valorComprado)}</span>
                <span>Última: {dia(resumo.ultimaCompra)}</span>
                {resumo.conversao != null && <span>{resumo.conversao}% dos orçamentos viraram pedido</span>}
              </span>
            )}
          </CardTitle>
        </CardHeader>
        <CardContent className="grid gap-4 md:grid-cols-2">
          <section aria-label="Compras">
            <h4 className="mb-2 flex items-center gap-2 text-xs font-medium text-muted-foreground">
              <ShoppingBag className="h-3.5 w-3.5" /> Compras <Badge variant="outline" className="text-[10px]">{compras.length}</Badge>
            </h4>
            {compras.length === 0 ? (
              <p className="text-xs text-muted-foreground">Nenhum pedido formalizado.</p>
            ) : (
              <ul className="max-h-72 space-y-2 overflow-y-auto">
                {compras.map((c) => (
                  <li key={c.id} className="flex items-center justify-between rounded-md border border-border/50 p-2 text-xs">
                    <span className="min-w-0">
                      <span className="block truncate font-medium text-foreground">Pedido {c.origem_pedido_id}</span>
                      <span className="text-muted-foreground">{dia(c.data_pedido)}</span>
                    </span>
                    <span className="font-medium text-foreground">{moeda(c.valor)}</span>
                  </li>
                ))}
              </ul>
            )}
          </section>
          <section aria-label="Orçamentos">
            <h4 className="mb-2 flex items-center gap-2 text-xs font-medium text-muted-foreground">
              <FileText className="h-3.5 w-3.5" /> Orçamentos enviados <Badge variant="outline" className="text-[10px]">{orcamentos.length}</Badge>
            </h4>
            {orcamentos.length === 0 ? (
              <p className="text-xs text-muted-foreground">Nenhum orçamento enviado.</p>
            ) : (
              <ul className="max-h-72 space-y-2 overflow-y-auto">
                {orcamentos.map((o) => {
                  const s = SITUACAO[situacaoDoOrcamento(o)];
                  return (
                    <li key={o.id} className="flex items-center justify-between gap-2 rounded-md border border-border/50 p-2 text-xs">
                      <span className="min-w-0">
                        <span className="block truncate font-medium text-foreground">{o.numero ?? o.origem_orcamento_id}</span>
                        <span className="text-muted-foreground">
                          Enviado {dia(o.enviado_em)}{o.validade ? ` · vale até ${dia(o.validade)}` : ''}
                          {o.canais.length ? ` · ${o.canais.join(', ')}` : ''}
                        </span>
                      </span>
                      <span className="flex shrink-0 flex-col items-end gap-1">
                        <span className="font-medium text-foreground">{moeda(o.valor_total)}</span>
                        <Badge variant={s.variante} className="text-[10px]">{s.rotulo}</Badge>
                      </span>
                    </li>
                  );
                })}
              </ul>
            )}
          </section>
        </CardContent>
      </Card>
    </ExternalDataCard>
  );
}
