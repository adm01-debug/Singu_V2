import { useState } from 'react';
import { formatDistanceToNow } from 'date-fns';
import { ptBR } from 'date-fns/locale';
import { AlertTriangle, ExternalLink } from 'lucide-react';
import { Badge } from '@/components/ui/badge';
import { Button } from '@/components/ui/button';
import { Input } from '@/components/ui/input';
import { Select, SelectContent, SelectItem, SelectTrigger, SelectValue } from '@/components/ui/select';
import { CHAVE_LEADS, nomeDoLead, type LeadLinha } from '@/hooks/useLeads';
import {
  linkDoPedido, MOTIVO_FILA, nomeDoCampo, useAcaoDaFila, useContatoDoLead, useCorrecoesDoLead, useDecidirCorrecao, useDecidirNaoContatar,
  useVendedoresParaLead, type EntradaLead,
} from '@/hooks/useFilaDeLeads';

function Prazo({ entrada }: { entrada: EntradaLead }) {
  if (!entrada.prazoEm) return null;
  const prazo = new Date(entrada.prazoEm);
  const quando = formatDistanceToNow(prazo, { locale: ptBR });
  const acao = entrada.naFilaDesde ? 'Distribuir' : 'Primeiro contato';
  return prazo.getTime() < Date.now()
    ? <Badge variant="destructive">{acao}: atrasado há {quando}</Badge>
    : <Badge variant="outline">{acao} em até {quando}</Badge>;
}

/** Fila do gestor: entregar a um vendedor ou tirar do comercial. Nenhuma escolha é automática. */
function AcoesDoGestor({ lead }: { lead: LeadLinha }) {
  const vendedores = useVendedoresParaLead(true);
  const acao = useAcaoDaFila(CHAVE_LEADS);
  const [vendedor, setVendedor] = useState('');
  const [descartando, setDescartando] = useState(false);
  const [motivo, setMotivo] = useState('');
  const nome = nomeDoLead(lead);
  const escolhido = vendedores.data?.find((v) => v.id === vendedor);

  if (descartando) {
    return (
      <form
        className="flex flex-wrap items-center gap-2"
        onSubmit={(e) => {
          e.preventDefault();
          acao.mutate({ tipo: 'triar', leadId: lead.id, destino: 'sem_qualidade', motivo: motivo.trim() });
        }}
      >
        <Input
          autoFocus value={motivo} maxLength={300} onChange={(e) => setMotivo(e.target.value)}
          placeholder="Por que não é cliente?" aria-label={`Motivo para descartar ${nome}`} className="h-9 max-w-sm text-sm"
        />
        <Button type="submit" size="sm" variant="destructive" disabled={!motivo.trim() || acao.isPending}>Descartar</Button>
        <Button type="button" size="sm" variant="ghost" onClick={() => setDescartando(false)}>Voltar</Button>
      </form>
    );
  }

  return (
    <div className="flex flex-wrap items-center gap-2">
      <Select value={vendedor} onValueChange={setVendedor} disabled={vendedores.isLoading || acao.isPending}>
        <SelectTrigger className="h-9 w-56 text-sm" aria-label={`Vendedor para ${nome}`}>
          <SelectValue placeholder={vendedores.isLoading ? 'Carregando vendedores...' : 'Escolha o vendedor'} />
        </SelectTrigger>
        <SelectContent>
          {(vendedores.data ?? []).map((v) => <SelectItem key={v.id} value={v.id}>{v.nome}</SelectItem>)}
        </SelectContent>
      </Select>
      <Button
        size="sm" disabled={!escolhido || acao.isPending}
        onClick={() => escolhido && acao.mutate({ tipo: 'distribuir', leadId: lead.id, vendedor: escolhido })}
      >
        Entregar
      </Button>
      <Button
        size="sm" variant="outline" disabled={acao.isPending}
        onClick={() => acao.mutate({ tipo: 'triar', leadId: lead.id, destino: 'fornecedor' })}
      >
        É fornecedor
      </Button>
      <Button size="sm" variant="ghost" disabled={acao.isPending} onClick={() => setDescartando(true)}>Descartar</Button>
      {vendedores.isError && (
        <p role="alert" className="text-sm text-destructive">
          Não foi possível carregar os vendedores.{' '}
          <Button size="sm" variant="link" onClick={() => void vendedores.refetch()}>Tentar de novo</Button>
        </p>
      )}
      {vendedores.data?.length === 0 && <p className="text-sm text-muted-foreground">Nenhum vendedor com acesso ativo.</p>}
    </div>
  );
}

/** Descartou ou marcou fornecedor por engano: o lead volta à fila. */
function VoltarParaFila({ leadId }: { leadId: string }) {
  const acao = useAcaoDaFila(CHAVE_LEADS);
  return (
    <Button
      size="sm" variant="outline" disabled={acao.isPending}
      onClick={() => acao.mutate({ tipo: 'triar', leadId, destino: 'cliente' })}
    >
      É cliente: voltar para a fila
    </Button>
  );
}

/** O pedido veio do formulário, que é público: em contato que já existia, vale depois que alguém confirma. */
function NaoQuerMensagem({ entrada }: { entrada: EntradaLead }) {
  const decidir = useDecidirNaoContatar(CHAVE_LEADS);
  const pedido = entrada.naoContatar;
  if (pedido?.situacao === 'nao_procede') return null;
  return (
    <div className="flex flex-wrap items-center gap-2 text-warning">
      <span>Pediu para não receber mensagens.</span>
      {pedido?.situacao === 'a_confirmar' && (
        <>
          <Button size="sm" variant="outline" disabled={decidir.isPending} onClick={() => decidir.mutate({ id: pedido.id, situacao: 'valendo' })}>
            Confirmado: não contatar
          </Button>
          <Button size="sm" variant="ghost" disabled={decidir.isPending} onClick={() => decidir.mutate({ id: pedido.id, situacao: 'nao_procede' })}>
            Não foi ele
          </Button>
        </>
      )}
    </div>
  );
}

/** A pessoa corrigiu um dado do pedido: nada muda no cadastro até alguém confirmar com ela. */
function Correcoes({ leadId, decide }: { leadId: string; decide: boolean }) {
  const correcoes = useCorrecoesDoLead(leadId);
  const decidir = useDecidirCorrecao(CHAVE_LEADS);
  if (correcoes.isError) return <p className="text-muted-foreground">Não foi possível carregar as correções deste pedido.</p>;
  return (correcoes.data ?? []).map((c) => (
    <div key={c.id} className="flex flex-wrap items-center gap-2 text-warning">
      <span>Corrigiu {nomeDoCampo(c.campo)}: <strong>{c.valor_novo}</strong>.</span>
      {decide ? (
        <>
          <Button size="sm" variant="outline" disabled={decidir.isPending} onClick={() => decidir.mutate({ id: c.id, situacao: 'confirmada' })}>
            {c.campo === 'empresa' || c.campo === 'cnpj' ? 'Ciente' : 'Confirmado: atualizar o cadastro'}
          </Button>
          <Button size="sm" variant="ghost" disabled={decidir.isPending} onClick={() => decidir.mutate({ id: c.id, situacao: 'recusada' })}>Não confere</Button>
        </>
      ) : <span className="text-muted-foreground">Quem cuida do contato confirma.</span>}
    </div>
  ));
}

/** O que o cadastro mostra a quem recebeu o lead sem ser dono do contato. */
function ContatoNoCadastro({ leadId }: { leadId: string }) {
  const contato = useContatoDoLead(leadId, true);
  if (contato.isError) return <p className="text-muted-foreground">Não foi possível carregar o contato do cadastro.</p>;
  if (!contato.data) return null;
  const { nome, cargo, empresa, telefone, email } = contato.data;
  return <p className="text-muted-foreground">No cadastro: {[nome, cargo, empresa, telefone, email].filter(Boolean).join(' · ')}</p>;
}

/** O que só existe em lead que entrou pelo site, WhatsApp ou telefone: fila, prazo, o que falta e o que não bate. */
export function LeadEntrada({ lead, entrada, gestor }: { lead: LeadLinha; entrada: EntradaLead; gestor: boolean }) {
  const pedido = linkDoPedido(entrada);
  const encerrado = lead.status === 'desqualificado' || lead.status === 'convertido';
  return (
    <div className="space-y-2 border-t pt-3 text-sm">
      {!encerrado && (
        <div className="flex flex-wrap items-center gap-2">
          {entrada.naFilaDesde
            ? <Badge variant="secondary">{MOTIVO_FILA[entrada.motivoFila ?? ''] ?? 'Na fila do gestor'}{entrada.motivoFila === 'vendedor_sem_acesso' && entrada.vendedorNome ? `: ${entrada.vendedorNome}` : ''}</Badge>
            : entrada.vendedorNome && <Badge variant="secondary">Com {entrada.vendedorNome}</Badge>}
          <Prazo entrada={entrada} />
        </div>
      )}
      {entrada.divergencias.length > 0 && (
        <p className="flex items-start gap-1.5 text-warning">
          <AlertTriangle className="mt-0.5 h-4 w-4 shrink-0" aria-hidden="true" />
          <span>
            Não bate com o cadastro: {entrada.divergencias.join(', ')}
            {lead.nomeInformado ? ` (quem escreveu se identificou como ${lead.nomeInformado})` : ''}.
            Confirme com quem está falando antes de tratar como o cliente.
          </span>
        </p>
      )}
      {lead.meu && lead.contactId && !lead.abreContato && <ContatoNoCadastro leadId={lead.id} />}
      {entrada.naoQuerMensagem && <NaoQuerMensagem entrada={entrada} />}
      <Correcoes leadId={lead.id} decide={lead.abreContato} />
      {entrada.pendencias.length > 0 && <p className="text-muted-foreground">Falta: {entrada.pendencias.join(', ')}.</p>}
      {pedido && (
        <a href={pedido} target="_blank" rel="noopener noreferrer" className="inline-flex items-center gap-1 text-primary hover:underline">
          Ver o pedido no site
          <ExternalLink className="h-3.5 w-3.5" aria-hidden="true" />
        </a>
      )}
      {gestor && entrada.naFilaDesde && <AcoesDoGestor lead={lead} />}
      {gestor && entrada.semVendedor && lead.status === 'desqualificado' && <VoltarParaFila leadId={lead.id} />}
    </div>
  );
}
