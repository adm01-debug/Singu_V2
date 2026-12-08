import { useState } from 'react';
import { Link } from 'react-router-dom';
import { Check, X } from 'lucide-react';
import { Badge } from '@/components/ui/badge';
import { Button } from '@/components/ui/button';
import { Dialog, DialogContent, DialogDescription, DialogFooter, DialogHeader, DialogTitle } from '@/components/ui/dialog';
import { Label } from '@/components/ui/label';
import { Textarea } from '@/components/ui/textarea';
import { cn } from '@/lib/utils';
import { dias, formatarDataBr } from '@/lib/carteiraTextos';
import { useDecisaoIc } from '@/hooks/useFilaIc';
import type { ValidacaoIc } from '@/types/carteira';

const STATUS_TEXTO: Record<ValidacaoIc['status'], string> = {
  PENDENTE: 'Pendente',
  APROVADA: 'Aprovada',
  REPROVADA: 'Reprovada',
  CANCELADA: 'Cancelada (comprou)',
};

/** Uma empresa na fila da IC, com Aprovar e Reprovar (motivo obrigatório). */
export function ValidacaoIcLinha({ v, podeDecidir }: { v: ValidacaoIc; podeDecidir: boolean }) {
  const { aprovar, reprovar } = useDecisaoIc();
  const [reprovando, setReprovando] = useState(false);
  const [motivo, setMotivo] = useState('');
  const ocupado = aprovar.isPending || reprovar.isPending;
  const prazoTexto = v.dias_para_prazo < 0
    ? `Atrasada há ${dias(-v.dias_para_prazo)}`
    : v.dias_para_prazo === 0 ? 'Prazo vence hoje' : `Faltam ${dias(v.dias_para_prazo)}`;

  return (
    <div className={cn('flex flex-wrap items-center justify-between gap-3 rounded-lg border px-3 py-2',
      v.atrasada ? 'border-destructive/40 bg-destructive/5' : 'border-border')}>
      <div className="min-w-0">
        <div className="flex flex-wrap items-center gap-2">
          <Link to={`/empresas/${v.company_id}`} className="font-medium hover:underline">{v.empresa ?? 'Empresa sem nome'}</Link>
          {v.cnpj && <span className="text-xs text-muted-foreground">{v.cnpj}</span>}
          <Badge variant="outline">{STATUS_TEXTO[v.status]}</Badge>
        </div>
        <p className="text-xs text-muted-foreground">
          Vendedor: {v.vendedor_nome ?? '—'} · entrou em {formatarDataBr(v.entrou_em)} · prazo {formatarDataBr(v.prazo)}
          {v.status === 'PENDENTE' && <span className={cn('ml-1 font-medium', v.atrasada && 'text-destructive')}>· {prazoTexto}</span>}
        </p>
        {v.motivo && <p className="mt-0.5 text-xs italic text-muted-foreground">Motivo: {v.motivo}</p>}
      </div>

      {v.status === 'PENDENTE' && podeDecidir && (
        <div className="flex items-center gap-2">
          <Button size="sm" disabled={ocupado} onClick={() => aprovar.mutate(v.validacao_id)}>
            <Check className="mr-1 h-4 w-4" /> Aprovar
          </Button>
          <Button size="sm" variant="outline" disabled={ocupado} onClick={() => setReprovando(true)}>
            <X className="mr-1 h-4 w-4" /> Reprovar
          </Button>
        </div>
      )}

      <Dialog open={reprovando} onOpenChange={setReprovando}>
        <DialogContent>
          <DialogHeader>
            <DialogTitle>Reprovar {v.empresa ?? 'empresa'}</DialogTitle>
            <DialogDescription>
              A empresa continua no banco, mas sai da carteira do vendedor e do rodízio. Quem pesquisar verá
              "já cadastrada, fora do perfil, fale com o gestor".
            </DialogDescription>
          </DialogHeader>
          <div className="space-y-1.5">
            <Label htmlFor={`motivo-${v.validacao_id}`}>Motivo (obrigatório)</Label>
            <Textarea id={`motivo-${v.validacao_id}`} rows={3} value={motivo} maxLength={500}
              onChange={(e) => setMotivo(e.target.value)} placeholder="Por que a empresa não é IPC?" />
          </div>
          <DialogFooter>
            <Button variant="outline" onClick={() => setReprovando(false)}>Cancelar</Button>
            <Button
              variant="destructive"
              disabled={!motivo.trim() || reprovar.isPending}
              onClick={() => reprovar.mutate({ validacaoId: v.validacao_id, motivo: motivo.trim() },
                { onSuccess: (r) => { if (r.status === 'success') { setReprovando(false); setMotivo(''); } } })}
            >
              Reprovar
            </Button>
          </DialogFooter>
        </DialogContent>
      </Dialog>
    </div>
  );
}
