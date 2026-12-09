import { useState } from 'react';
import { ShieldAlert } from 'lucide-react';
import { Alert } from '@/components/ui/alert';
import { Button } from '@/components/ui/button';
import { Dialog, DialogContent, DialogDescription, DialogFooter, DialogHeader, DialogTitle } from '@/components/ui/dialog';
import { Label } from '@/components/ui/label';
import { Select, SelectContent, SelectItem, SelectTrigger, SelectValue } from '@/components/ui/select';
import { Textarea } from '@/components/ui/textarea';
import { ErroDeRegra } from '@/lib/erroDeRegra';
import type { TipoParceiro } from '@/hooks/useParceiros';
import { useHomologarParceiro, type ParceiroLinha } from '@/hooks/useAvaliacaoParceiros';
import {
  DEPARTAMENTO_DECISOR,
  STATUS_HOMOLOGACAO,
  STATUS_HOMOLOGACAO_LABEL,
  TEXTO_MAX_CARACTERES,
  avaliadorPodeDecidir,
  validarHomologacao,
  type AvaliadorUsuario,
  type HomologacaoValidada,
} from '@/hooks/avaliacaoParceirosRegras';

interface HomologarDialogProps {
  tipo: TipoParceiro;
  parceiro: ParceiroLinha;
  avaliador: AvaliadorUsuario | null | undefined;
  onClose: () => void;
}

/** Renderizar com `key={parceiro.id}`. Duas etapas: preencher e confirmar a decisão. */
export function HomologarDialog({ tipo, parceiro, avaliador, onClose }: HomologarDialogProps) {
  const homologar = useHomologarParceiro(tipo);
  const [status, setStatus] = useState('');
  const [observacoes, setObservacoes] = useState('');
  const [motivoReprovacao, setMotivoReprovacao] = useState('');
  const [decisao, setDecisao] = useState<HomologacaoValidada | null>(null);
  const [erro, setErro] = useState<string | null>(null);

  const podeDecidir = avaliadorPodeDecidir(tipo, avaliador);
  const reprovando = status === 'reprovado';
  const homologando = status === 'homologado';

  const revisar = () => {
    setErro(null);
    try {
      setDecisao(validarHomologacao({ status, observacoes, motivoReprovacao }));
    } catch (e) {
      setErro(e instanceof ErroDeRegra ? e.message : 'Revise os campos da homologação.');
    }
  };

  const confirmar = () => {
    homologar.mutate(
      { parceiroId: parceiro.id, avaliador, entrada: { status, observacoes, motivoReprovacao } },
      { onSuccess: onClose, onError: () => setDecisao(null) },
    );
  };

  return (
    <Dialog open onOpenChange={(aberto) => !aberto && !homologar.isPending && onClose()}>
      <DialogContent className="max-h-[90vh] overflow-y-auto sm:max-w-lg">
        <DialogHeader>
          <DialogTitle>Homologar {tipo === 'fornecedor' ? 'fornecedor' : 'transportadora'}</DialogTitle>
          <DialogDescription>
            {parceiro.nome}. A decisão altera se novos {tipo === 'fornecedor' ? 'pedidos' : 'envios'} podem ser feitos e fica registrada no histórico.
          </DialogDescription>
        </DialogHeader>

        {!podeDecidir && (
          <Alert variant="destructive" className="flex items-start gap-2 text-sm">
            <ShieldAlert className="mt-0.5 h-4 w-4 shrink-0" />
            <span>Só usuários ativos do departamento {DEPARTAMENTO_DECISOR[tipo]} podem homologar.</span>
          </Alert>
        )}

        {decisao ? (
          <div className="space-y-3 rounded-md border border-border bg-muted/40 p-3 text-sm">
            <p className="font-medium text-foreground">Confirme a decisão antes de registrar</p>
            <p>
              <span className="text-muted-foreground">Parceiro:</span> {parceiro.nome}
            </p>
            <p>
              <span className="text-muted-foreground">Novo status:</span>{' '}
              <span className="font-semibold">{STATUS_HOMOLOGACAO_LABEL[decisao.status]}</span>
            </p>
            {(decisao.motivoReprovacao ?? decisao.observacoes) && (
              <p className="whitespace-pre-wrap">
                <span className="text-muted-foreground">{reprovando ? 'Motivo:' : 'Justificativa:'}</span>{' '}
                {decisao.motivoReprovacao ?? decisao.observacoes}
              </p>
            )}
            {homologando && <p className="text-muted-foreground">A homologação passa a valer por prazo definido pelo sistema e depois precisa ser renovada.</p>}
          </div>
        ) : (
          <>
            <div className="space-y-1.5">
              <Label htmlFor="homologacao-status">Status</Label>
              <Select value={status} onValueChange={setStatus} disabled={!podeDecidir}>
                <SelectTrigger id="homologacao-status">
                  <SelectValue placeholder="Escolha o status" />
                </SelectTrigger>
                <SelectContent>
                  {STATUS_HOMOLOGACAO.map((valor) => (
                    <SelectItem key={valor} value={valor}>{STATUS_HOMOLOGACAO_LABEL[valor]}</SelectItem>
                  ))}
                </SelectContent>
              </Select>
            </div>
            {reprovando ? (
              <div className="space-y-1.5">
                <Label htmlFor="homologacao-motivo">Motivo da reprovação (obrigatório)</Label>
                <Textarea
                  id="homologacao-motivo"
                  rows={3}
                  value={motivoReprovacao}
                  maxLength={TEXTO_MAX_CARACTERES}
                  onChange={(e) => setMotivoReprovacao(e.target.value)}
                  disabled={!podeDecidir}
                />
              </div>
            ) : (
              <div className="space-y-1.5">
                <Label htmlFor="homologacao-obs">{homologando ? 'Justificativa da homologação (obrigatória)' : 'Observações (opcional)'}</Label>
                <Textarea
                  id="homologacao-obs"
                  rows={3}
                  value={observacoes}
                  maxLength={TEXTO_MAX_CARACTERES}
                  onChange={(e) => setObservacoes(e.target.value)}
                  disabled={!podeDecidir}
                />
              </div>
            )}
          </>
        )}

        {erro && <p role="alert" className="text-sm text-destructive">{erro}</p>}

        <DialogFooter>
          {decisao ? (
            <>
              <Button variant="outline" onClick={() => setDecisao(null)} disabled={homologar.isPending}>Voltar</Button>
              <Button variant={reprovando ? 'destructive' : 'default'} onClick={confirmar} disabled={homologar.isPending}>
                {homologar.isPending ? 'Registrando…' : 'Confirmar decisão'}
              </Button>
            </>
          ) : (
            <>
              <Button variant="outline" onClick={onClose}>Cancelar</Button>
              <Button onClick={revisar} disabled={!podeDecidir || !status}>Revisar decisão</Button>
            </>
          )}
        </DialogFooter>
      </DialogContent>
    </Dialog>
  );
}
