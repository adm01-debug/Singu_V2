import { Loader2, RefreshCw } from 'lucide-react';
import { Badge } from '@/components/ui/badge';
import { Button } from '@/components/ui/button';
import { Dialog, DialogContent, DialogDescription, DialogHeader, DialogTitle } from '@/components/ui/dialog';
import { Progress } from '@/components/ui/progress';
import { Skeleton } from '@/components/ui/skeleton';
import { Table, TableBody, TableCell, TableHead, TableHeader, TableRow } from '@/components/ui/table';
import { useEstatisticasParceiro, useRecalcularScore } from '@/hooks/useParceirosRotinas';
import { ROTULOS_CRITERIO, type TipoParceiroRotina } from '@/hooks/parceirosRotinasRegras';

const dataBr = (v: string | null) => {
  if (!v) return '—';
  const d = new Date(v);
  return Number.isNaN(d.getTime()) ? '—' : d.toLocaleDateString('pt-BR');
};
const descreverDias = (dias: number) => (dias < 0 ? 'vencida há ' + Math.abs(dias) + ' dia(s)' : dias + ' dia(s)');
const nota = (v: number | null) => (v === null ? '—' : v.toLocaleString('pt-BR', { maximumFractionDigits: 1 }));

interface Props {
  tipo: TipoParceiroRotina;
  parceiroId: string | null;
  onClose: () => void;
}

export function FichaParceiroDialog({ tipo, parceiroId, onClose }: Props) {
  const stats = useEstatisticasParceiro(tipo, parceiroId);
  const recalcular = useRecalcularScore(tipo);
  const d = stats.data;

  return (
    <Dialog open={!!parceiroId} onOpenChange={(aberto) => { if (!aberto) onClose(); }}>
      <DialogContent className="max-h-[85vh] max-w-2xl overflow-y-auto">
        <DialogHeader>
          <DialogTitle>{d?.nome ?? 'Ficha do parceiro'}</DialogTitle>
          <DialogDescription>{d?.cnpj ? `CNPJ ${d.cnpj}` : 'Homologação, score por critério e histórico.'}</DialogDescription>
        </DialogHeader>

        {stats.isLoading && <div className="space-y-2"><Skeleton className="h-6 w-full" /><Skeleton className="h-24 w-full" /></div>}
        {stats.isError && <p className="text-sm text-destructive" role="alert">{stats.error instanceof Error ? stats.error.message : 'Não foi possível carregar a ficha.'}</p>}

        {d && (
          <div className="space-y-4">
            <div className="flex flex-wrap items-center gap-2">
              <Badge variant={d.homologado ? 'default' : 'outline'}>{d.homologado ? 'Homologado' : 'Não homologado'}</Badge>
              {d.homologacao?.status && <Badge variant="secondary">Última homologação: {d.homologacao.status}</Badge>}
              {d.homologacao?.validade && (
                <span className="text-xs text-muted-foreground">
                  validade {dataBr(d.homologacao.validade)}
                  {d.homologacao.diasRestantes !== null && ` (${descreverDias(d.homologacao.diasRestantes)})`}
                </span>
              )}
            </div>

            <section className="space-y-2">
              <div className="flex items-center justify-between">
                <h3 className="text-sm font-semibold">Score</h3>
                <Button size="sm" variant="outline" disabled={recalcular.isPending || !parceiroId}
                  onClick={() => { if (parceiroId) recalcular.mutate(parceiroId, { onSuccess: () => void stats.refetch() }); }}>
                  {recalcular.isPending ? <Loader2 className="mr-1 h-4 w-4 animate-spin" /> : <RefreshCw className="mr-1 h-4 w-4" />}Recalcular
                </Button>
              </div>
              {d.score ? (
                <>
                  <p className="text-sm">
                    <span className="text-2xl font-bold">{nota(d.score.geral)}</span>
                    <span className="ml-2 text-muted-foreground">{d.score.classificacao ?? 'sem classificação'}{d.score.tendencia ? ` · ${d.score.tendencia}` : ''} · {d.score.totalAvaliacoes ?? 0} avaliação(ões)</span>
                  </p>
                  <div className="space-y-2">
                    {d.score.criterios.map((c) => (
                      <div key={c.chave} className="space-y-1">
                        <div className="flex justify-between text-xs"><span>{ROTULOS_CRITERIO[c.chave] ?? c.chave}</span><span>{nota(c.valor)}</span></div>
                        <Progress value={c.valor ?? 0} />
                      </div>
                    ))}
                  </div>
                </>
              ) : <p className="text-sm text-muted-foreground">Ainda sem score: nenhuma avaliação foi registrada.</p>}
            </section>

            <section className="space-y-2">
              <h3 className="text-sm font-semibold">Últimas avaliações</h3>
              {d.avaliacoes.length === 0 ? <p className="text-sm text-muted-foreground">Nenhuma avaliação registrada.</p> : (
                <Table>
                  <TableHeader><TableRow><TableHead>Data</TableHead><TableHead>Referência</TableHead><TableHead>Nota</TableHead><TableHead>Avaliador</TableHead></TableRow></TableHeader>
                  <TableBody>
                    {d.avaliacoes.map((a, i) => (
                      <TableRow key={`${a.data}-${i}`}>
                        <TableCell>{dataBr(a.data)}</TableCell><TableCell>{a.referencia ?? '—'}</TableCell><TableCell>{nota(a.nota)}</TableCell><TableCell>{a.avaliador ?? '—'}</TableCell>
                      </TableRow>
                    ))}
                  </TableBody>
                </Table>
              )}
            </section>

            <section className="space-y-2">
              <h3 className="text-sm font-semibold">Histórico do score (10 últimos)</h3>
              {d.historico.length === 0 ? <p className="text-sm text-muted-foreground">Sem histórico.</p> : (
                <Table>
                  <TableHeader><TableRow><TableHead>Data</TableHead><TableHead>Score</TableHead><TableHead>Variação</TableHead><TableHead>Segmento</TableHead></TableRow></TableHeader>
                  <TableBody>
                    {d.historico.map((h, i) => (
                      <TableRow key={`${h.data}-${i}`}>
                        <TableCell>{dataBr(h.data)}</TableCell><TableCell>{nota(h.score)}</TableCell>
                        <TableCell>{h.mudanca === null ? '—' : `${h.mudanca > 0 ? '+' : ''}${nota(h.mudanca)}`}</TableCell><TableCell>{h.segmento ?? '—'}</TableCell>
                      </TableRow>
                    ))}
                  </TableBody>
                </Table>
              )}
            </section>
          </div>
        )}
      </DialogContent>
    </Dialog>
  );
}
