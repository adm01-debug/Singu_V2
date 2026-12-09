import { useMemo, useState } from 'react';
import { AlertTriangle } from 'lucide-react';
import { Alert } from '@/components/ui/alert';
import { Button } from '@/components/ui/button';
import { Dialog, DialogContent, DialogDescription, DialogFooter, DialogHeader, DialogTitle } from '@/components/ui/dialog';
import { Input } from '@/components/ui/input';
import { Label } from '@/components/ui/label';
import { Select, SelectContent, SelectItem, SelectTrigger, SelectValue } from '@/components/ui/select';
import { Textarea } from '@/components/ui/textarea';
import { ErroDeRegra } from '@/lib/erroDeRegra';
import type { TipoParceiro } from '@/hooks/useParceiros';
import type { ParceiroLinha } from '@/hooks/useAvaliacaoParceiros';
import { useAvaliarParceiro } from '@/hooks/useAvaliacaoParceiros';
import {
  CRITERIOS_AVALIACAO,
  NOTA_MAX,
  NOTA_MIN,
  REFERENCIA_MAX_CARACTERES,
  TEXTO_MAX_CARACTERES,
  avaliadorPodeAvaliar,
  calcularNotaGeral,
  validarAvaliacao,
  type AvaliadorUsuario,
} from '@/hooks/avaliacaoParceirosRegras';

interface AvaliarDialogProps {
  tipo: TipoParceiro;
  parceiro: ParceiroLinha;
  avaliador: AvaliadorUsuario | null | undefined;
  onClose: () => void;
}

const OPCOES_NOTA = Array.from({ length: NOTA_MAX - NOTA_MIN + 1 }, (_, i) => NOTA_MIN + i);

/** Renderizar com `key={parceiro.id}` para o formulário reiniciar a cada parceiro. */
export function AvaliarDialog({ tipo, parceiro, avaliador, onClose }: AvaliarDialogProps) {
  const avaliar = useAvaliarParceiro(tipo);
  const criterios = CRITERIOS_AVALIACAO[tipo];
  const [notas, setNotas] = useState<Record<string, number | null>>({});
  const [referencia, setReferencia] = useState('');
  const [comentario, setComentario] = useState('');
  const [erro, setErro] = useState<string | null>(null);

  const notaGeralPrevia = useMemo(() => {
    const preenchidas = criterios.map((c) => notas[c.campo]).filter((n): n is number => typeof n === 'number');
    return preenchidas.length === criterios.length ? calcularNotaGeral(preenchidas) : null;
  }, [criterios, notas]);

  const podeAvaliar = avaliadorPodeAvaliar(avaliador);

  const enviar = () => {
    setErro(null);
    try {
      validarAvaliacao(tipo, { notas, referencia, comentario });
    } catch (e) {
      setErro(e instanceof ErroDeRegra ? e.message : 'Revise os campos da avaliação.');
      return;
    }
    avaliar.mutate({ parceiroId: parceiro.id, avaliador, entrada: { notas, referencia, comentario } }, { onSuccess: onClose });
  };

  return (
    <Dialog open onOpenChange={(aberto) => !aberto && !avaliar.isPending && onClose()}>
      <DialogContent className="max-h-[90vh] overflow-y-auto sm:max-w-lg">
        <DialogHeader>
          <DialogTitle>Avaliar {tipo === 'fornecedor' ? 'fornecedor' : 'transportadora'}</DialogTitle>
          <DialogDescription>{parceiro.nome}. Notas de {NOTA_MIN} (ruim) a {NOTA_MAX} (excelente); o score consolidado é recalculado pelo sistema.</DialogDescription>
        </DialogHeader>

        {!parceiro.homologado && (
          <Alert className="flex items-start gap-2 border-warning/50 text-warning">
            <AlertTriangle className="mt-0.5 h-4 w-4 shrink-0" />
            <span className="text-sm">
              Este parceiro não está homologado. A avaliação é registrada, mas ele precisa ser homologado antes de novos negócios.
            </span>
          </Alert>
        )}
        {!podeAvaliar && (
          <Alert variant="destructive" className="text-sm">
            Seu usuário não foi encontrado ou está inativo na equipe; não é possível registrar avaliação.
          </Alert>
        )}

        <div className="grid gap-3 sm:grid-cols-2">
          {criterios.map((criterio) => (
            <div key={criterio.campo} className="space-y-1.5">
              <Label htmlFor={`nota-${criterio.campo}`}>{criterio.label}</Label>
              <Select
                value={notas[criterio.campo] ? String(notas[criterio.campo]) : ''}
                onValueChange={(valor) => setNotas((atual) => ({ ...atual, [criterio.campo]: Number(valor) }))}
                disabled={avaliar.isPending}
              >
                <SelectTrigger id={`nota-${criterio.campo}`}>
                  <SelectValue placeholder="Nota" />
                </SelectTrigger>
                <SelectContent>
                  {OPCOES_NOTA.map((nota) => (
                    <SelectItem key={nota} value={String(nota)}>{nota}</SelectItem>
                  ))}
                </SelectContent>
              </Select>
            </div>
          ))}
        </div>

        <p className="text-sm text-muted-foreground">
          Nota geral desta avaliação:{' '}
          <span className="font-semibold text-foreground">{notaGeralPrevia === null ? '—' : notaGeralPrevia.toFixed(2)}</span>
        </p>

        <div className="space-y-1.5">
          <Label htmlFor="avaliacao-referencia">Referência (opcional)</Label>
          <Input
            id="avaliacao-referencia"
            value={referencia}
            maxLength={REFERENCIA_MAX_CARACTERES}
            placeholder="Ex.: pedido, NF ou período avaliado"
            onChange={(e) => setReferencia(e.target.value)}
            disabled={avaliar.isPending}
          />
        </div>
        <div className="space-y-1.5">
          <Label htmlFor="avaliacao-comentario">Comentário (opcional)</Label>
          <Textarea
            id="avaliacao-comentario"
            rows={3}
            value={comentario}
            maxLength={TEXTO_MAX_CARACTERES}
            onChange={(e) => setComentario(e.target.value)}
            disabled={avaliar.isPending}
          />
        </div>

        {erro && <p role="alert" className="text-sm text-destructive">{erro}</p>}

        <DialogFooter>
          <Button variant="outline" onClick={onClose} disabled={avaliar.isPending}>Cancelar</Button>
          <Button onClick={enviar} disabled={avaliar.isPending || !podeAvaliar}>
            {avaliar.isPending ? 'Registrando…' : 'Registrar avaliação'}
          </Button>
        </DialogFooter>
      </DialogContent>
    </Dialog>
  );
}
