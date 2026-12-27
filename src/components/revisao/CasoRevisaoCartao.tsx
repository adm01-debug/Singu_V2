import { useState } from 'react';
import { Link } from 'react-router-dom';
import { Check, X } from 'lucide-react';
import { Badge } from '@/components/ui/badge';
import { Button } from '@/components/ui/button';
import { Dialog, DialogContent, DialogDescription, DialogFooter, DialogHeader, DialogTitle } from '@/components/ui/dialog';
import { Label } from '@/components/ui/label';
import { Textarea } from '@/components/ui/textarea';
import { formatarDataBr } from '@/lib/carteiraTextos';
import { useDecisaoRevisao, type CasoRevisao, type StatusRevisao } from '@/hooks/useFilaRevisao';
import { TIPO_LEAD, useDesfazerCaso, useHistoricoDoCaso } from '@/hooks/useRevisaoLead';
import { EscolherCadastro } from './EscolherCadastro';
import { avisoAoAprovar, nomeDoTipo, pareceDivulgacao, textoDoValor } from './revisaoTextos';

const STATUS_TEXTO: Record<StatusRevisao, string> = { pendente: 'Pendente', aprovada: 'Aprovada', recusada: 'Recusada' };
const ROTA_REFERENCIA: Record<string, string> = { company_id: '/empresas/', arquiva_id: '/empresas/', contact_id: '/contatos/' };
const ROTULO_REFERENCIA: Record<string, string> = { company_id: 'Abrir empresa', arquiva_id: 'Abrir a que seria arquivada', contact_id: 'Abrir contato' };

function Campos({ titulo, campos }: { titulo: string; campos?: Record<string, unknown> }) {
  const linhas = Object.entries(campos ?? {}).filter(([, v]) => textoDoValor(v) !== '');
  return (
    <div className="min-w-0 rounded-md border border-border bg-muted/30 p-2">
      <p className="mb-1 text-xs font-semibold uppercase tracking-wide text-muted-foreground">{titulo}</p>
      {linhas.length === 0 ? (
        <p className="text-xs text-muted-foreground">Nada informado.</p>
      ) : (
        <dl className="space-y-0.5 text-sm">
          {linhas.map(([rotulo, valor]) => (
            <div key={rotulo} className="flex flex-wrap gap-x-1">
              <dt className="text-muted-foreground">{rotulo}:</dt>
              <dd className="break-words font-medium text-foreground">{textoDoValor(valor)}</dd>
            </div>
          ))}
        </dl>
      )}
    </div>
  );
}

/** Um caso da fila: proposta × prova lado a lado; Aprovar e Recusar (motivo obrigatório). */
export function CasoRevisaoCartao({ caso, podeDecidir }: { caso: CasoRevisao; podeDecidir: boolean }) {
  const decidir = useDecisaoRevisao();
  const [recusando, setRecusando] = useState(false);
  const [motivo, setMotivo] = useState('');
  const p = caso.payload;
  const deLead = caso.tipo === TIPO_LEAD;
  const temProposta = !deLead || Object.keys(p.proposta ?? {}).length > 0;
  const criaContato = deLead && textoDoValor(p.proposta?.Acao) === 'criar contato';
  const [escolhendo, setEscolhendo] = useState(false);
  const historico = useHistoricoDoCaso(caso.id, deLead);
  const desfazer = useDesfazerCaso();
  const referencias = Object.entries(p.referencias ?? {}).filter(
    ([k, v]) => ROTA_REFERENCIA[k] && typeof v === 'string' && v.length > 0,
  ) as [string, string][];

  return (
    <article className="space-y-2 rounded-lg border border-border px-3 py-3" aria-label={p.titulo ?? caso.chave_origem}>
      <div className="flex flex-wrap items-start justify-between gap-2">
        <div className="min-w-0">
          <div className="flex flex-wrap items-center gap-2">
            <h3 className="font-medium text-foreground">{p.titulo ?? caso.chave_origem}</h3>
            <Badge variant="secondary">{nomeDoTipo(caso.tipo)}</Badge>
            <Badge variant="outline">{STATUS_TEXTO[caso.status]}</Badge>
          </div>
          <p className="text-xs text-muted-foreground">
            {p.motivo_texto ?? p.motivo_revisao ?? 'Caso duvidoso'} · origem {caso.origem} · entrou em {formatarDataBr(caso.created_at)}
          </p>
        </div>
        {caso.status === 'pendente' && podeDecidir && (
          <div className="flex items-center gap-2">
            {temProposta && (
              <Button size="sm" disabled={decidir.isPending} onClick={() => decidir.mutate({ id: caso.id, decisao: 'aprovada' })}>
                <Check className="mr-1 h-4 w-4" /> Aprovar
              </Button>
            )}
            {deLead && (
              <Button size="sm" variant={temProposta ? 'outline' : 'default'} aria-expanded={escolhendo} onClick={() => setEscolhendo(!escolhendo)}>
                {temProposta ? 'Escolher outro' : 'Escolher qual é'}
              </Button>
            )}
            <Button size="sm" variant="outline" disabled={decidir.isPending} onClick={() => setRecusando(true)}>
              <X className="mr-1 h-4 w-4" /> Recusar
            </Button>
          </div>
        )}
      </div>

      <div className="grid gap-2 md:grid-cols-2">
        <Campos titulo="Proposta" campos={p.proposta} />
        <Campos titulo="Prova" campos={p.prova} />
      </div>

      {deLead && caso.status === 'pendente' && (
        <p className="text-xs font-medium text-foreground">
          {!temProposta ? 'Mais de um cadastro combina com este lead. Escolha o certo; dá para desfazer.'
            : criaContato ? 'Aprovar cria o contato e liga o lead a ele. Dá para desfazer.' : 'Aprovar liga o lead a este contato. Dá para desfazer.'}
        </p>
      )}
      {criaContato && caso.status === 'pendente' && pareceDivulgacao(p.prova?.Lead, p.prova?.Emails) && (
        <p role="note" className="text-xs font-medium text-warning">O nome é igual ao do site do remetente. Pode ser divulgação, e não uma pessoa: confira antes de aprovar.</p>
      )}
      {historico.data?.nenhum && caso.status === 'pendente' && (
        <p className="text-xs text-muted-foreground">Em {formatarDataBr(historico.data.nenhum.feito_em)}, nenhum servia: <span className="italic">{historico.data.nenhum.motivo}</span></p>
      )}
      {escolhendo && caso.status === 'pendente' && podeDecidir && (
        <EscolherCadastro casoId={caso.id} lado={caso.chave_origem.split(':')[2] === 'contato' || p.motivo_revisao?.startsWith('contato') ? 'contact' : 'company'} />
      )}
      {historico.data?.ligado && caso.status === 'aprovada' && podeDecidir && (
        <Button size="sm" variant="outline" disabled={desfazer.isPending} onClick={() => desfazer.mutate(caso.id)}>Desfazer a ligação</Button>
      )}

      {caso.status === 'pendente' && avisoAoAprovar(caso.tipo) && (
        <p className="text-xs font-medium text-foreground">{avisoAoAprovar(caso.tipo)}</p>
      )}

      {referencias.length > 0 && (
        <div className="flex flex-wrap gap-3 text-xs">
          {referencias.map(([k, id]) => (
            <Link key={k} to={`${ROTA_REFERENCIA[k]}${id}`} className="text-primary hover:underline">{ROTULO_REFERENCIA[k]}</Link>
          ))}
        </div>
      )}

      {caso.status !== 'pendente' && (
        <p className="text-xs text-muted-foreground">
          {STATUS_TEXTO[caso.status]} em {formatarDataBr(caso.decidido_em)}
          {caso.motivo && <span className="italic"> · Motivo: {caso.motivo}</span>}
        </p>
      )}

      <Dialog open={recusando} onOpenChange={setRecusando}>
        <DialogContent>
          <DialogHeader>
            <DialogTitle>Recusar caso</DialogTitle>
            <DialogDescription>
              A proposta não será aplicada. O caso continua registrado com o seu nome, a data e o motivo.
            </DialogDescription>
          </DialogHeader>
          <div className="space-y-1.5">
            <Label htmlFor={`motivo-${caso.id}`}>Motivo (obrigatório)</Label>
            <Textarea id={`motivo-${caso.id}`} rows={3} value={motivo} maxLength={1000}
              onChange={(e) => setMotivo(e.target.value)} placeholder="Por que a proposta está errada?" />
          </div>
          <DialogFooter>
            <Button variant="outline" onClick={() => setRecusando(false)}>Cancelar</Button>
            <Button
              variant="destructive"
              disabled={motivo.trim().length < 3 || decidir.isPending}
              onClick={() => decidir.mutate({ id: caso.id, decisao: 'recusada', motivo: motivo.trim() },
                { onSuccess: (r) => { if (r.status === 'success') { setRecusando(false); setMotivo(''); } } })}
            >
              Recusar
            </Button>
          </DialogFooter>
        </DialogContent>
      </Dialog>
    </article>
  );
}
