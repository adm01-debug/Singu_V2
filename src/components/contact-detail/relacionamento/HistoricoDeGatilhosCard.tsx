import { useMemo, useState } from 'react';
import { Zap, Check, X, Clock } from 'lucide-react';
import { Badge } from '@/components/ui/badge';
import { Button } from '@/components/ui/button';
import { Card, CardContent, CardHeader, CardTitle } from '@/components/ui/card';
import { Input } from '@/components/ui/input';
import { Label } from '@/components/ui/label';
import {
  Select, SelectContent, SelectItem, SelectTrigger, SelectValue,
} from '@/components/ui/select';
import { Textarea } from '@/components/ui/textarea';
import { useToast } from '@/hooks/use-toast';
import { mensagemDeErroRelacionamento } from '@/hooks/useInteligenciaRelacionamento';
import {
  useCatalogoDeGatilhos,
  useHistoricoDeGatilhos,
  useRegistrarResultadoDeGatilho,
  useRegistrarUsoDeGatilho,
} from '@/hooks/useGatilhosMedidos';
import {
  INTENSIDADE_MAXIMA, INTENSIDADE_MINIMA, ROTULO_INTENSIDADE, ROTULO_RESULTADO,
  efetividadeMedida, exemploDoGatilho, nomeDoGatilho,
  type ResultadoGatilho,
} from '@/types/gatilhos';

interface Props {
  contactId: string;
}

const INTENSIDADE_PADRAO = 3;

/**
 * O escritor que `trigger_usage_log` nunca teve, e o primeiro leitor do catálogo
 * `trigger_types` semeado no banco.
 *
 * Registrar o uso é o que destrava o resto do motor: sem uma linha aqui,
 * `suggest_triggers_for_contact` só sabe devolver 50 para todo gatilho, porque não tem
 * histórico para medir. O desfecho pode ser preenchido depois, no próprio item.
 */
export function HistoricoDeGatilhosCard({ contactId }: Props) {
  const { toast } = useToast();
  const catalogo = useCatalogoDeGatilhos();
  const historico = useHistoricoDeGatilhos(contactId);
  const registrar = useRegistrarUsoDeGatilho();
  const resultado = useRegistrarResultadoDeGatilho(contactId);

  const [codigo, setCodigo] = useState('');
  const [intensidade, setIntensidade] = useState(INTENSIDADE_PADRAO);
  const [contexto, setContexto] = useState('');
  const [trecho, setTrecho] = useState('');

  const gatilhoEscolhido = catalogo.data?.find((g) => g.code === codigo) ?? null;

  const porGatilho = useMemo(() => {
    const usos = historico.data ?? [];
    const mapa = new Map<string, { quantidade: number; efetividade: number | null }>();
    for (const g of catalogo.data ?? []) {
      const doGatilho = usos.filter((u) => u.trigger_code === g.code);
      if (doGatilho.length > 0) {
        mapa.set(g.code, {
          quantidade: doGatilho.length,
          efetividade: efetividadeMedida(doGatilho),
        });
      }
    }
    return mapa;
  }, [catalogo.data, historico.data]);

  async function aoRegistrar() {
    if (!codigo) return;
    try {
      await registrar.mutateAsync({
        contatoId: contactId,
        codigo,
        intensidade,
        contexto: contexto.trim() || null,
        trechoDaMensagem: trecho.trim() || null,
      });
      setCodigo('');
      setContexto('');
      setTrecho('');
      setIntensidade(INTENSIDADE_PADRAO);
      toast({ title: 'Uso registrado', description: 'O desfecho pode ser marcado abaixo quando souber.' });
    } catch (erro) {
      toast({
        title: 'Não foi possível registrar',
        description: mensagemDeErroRelacionamento(erro),
        variant: 'destructive',
      });
    }
  }

  async function aoMarcar(id: string, marcado: ResultadoGatilho) {
    try {
      await resultado.mutateAsync({
        id,
        resultado: marcado,
        respondeu: marcado !== 'no_response',
        converteu: marcado === 'positive',
      });
    } catch (erro) {
      toast({
        title: 'Não foi possível salvar o desfecho',
        description: mensagemDeErroRelacionamento(erro),
        variant: 'destructive',
      });
    }
  }

  const usos = historico.data ?? [];

  return (
    <Card>
      <CardHeader className="pb-3">
        <CardTitle className="flex items-center justify-between text-sm">
          <span className="flex items-center gap-2">
            <Zap className="h-4 w-4 text-warning" /> Gatilhos usados com este contato
          </span>
          {usos.length > 0 && (
            <Badge variant="outline" className="text-[10px]">{usos.length} registro(s)</Badge>
          )}
        </CardTitle>
      </CardHeader>
      <CardContent className="space-y-4">
        <div className="grid gap-3 sm:grid-cols-2">
          <div className="space-y-1.5">
            <Label htmlFor="gatilho-codigo" className="text-xs">Gatilho do catálogo</Label>
            <Select value={codigo} onValueChange={setCodigo}>
              <SelectTrigger id="gatilho-codigo" aria-label="Gatilho do catálogo">
                <SelectValue placeholder={catalogo.isLoading ? 'Carregando…' : 'Escolha o gatilho'} />
              </SelectTrigger>
              <SelectContent>
                {(catalogo.data ?? []).map((g) => (
                  <SelectItem key={g.code} value={g.code}>{nomeDoGatilho(g)}</SelectItem>
                ))}
              </SelectContent>
            </Select>
          </div>

          <div className="space-y-1.5">
            <Label htmlFor="gatilho-intensidade" className="text-xs">
              Intensidade: {ROTULO_INTENSIDADE[intensidade]}
            </Label>
            <Input
              id="gatilho-intensidade"
              type="range"
              min={INTENSIDADE_MINIMA}
              max={INTENSIDADE_MAXIMA}
              step={1}
              value={intensidade}
              aria-label="Intensidade usada, de 1 a 5"
              onChange={(e) => setIntensidade(Number(e.target.value))}
            />
          </div>
        </div>

        {gatilhoEscolhido && exemploDoGatilho(gatilhoEscolhido) && (
          <p className="rounded-md bg-muted/50 p-2 text-xs italic text-muted-foreground">
            Exemplo do catálogo: “{exemploDoGatilho(gatilhoEscolhido)}”
          </p>
        )}

        <div className="grid gap-3 sm:grid-cols-2">
          <div className="space-y-1.5">
            <Label htmlFor="gatilho-contexto" className="text-xs">Em que situação usou</Label>
            <Input
              id="gatilho-contexto"
              value={contexto}
              placeholder="Ex.: negociação de prazo"
              aria-label="Em que situação usou"
              onChange={(e) => setContexto(e.target.value)}
            />
          </div>
          <div className="space-y-1.5">
            <Label htmlFor="gatilho-trecho" className="text-xs">Trecho do que foi dito</Label>
            <Textarea
              id="gatilho-trecho"
              value={trecho}
              rows={2}
              placeholder="Opcional"
              aria-label="Trecho do que foi dito"
              onChange={(e) => setTrecho(e.target.value)}
            />
          </div>
        </div>

        <Button
          size="sm"
          onClick={() => void aoRegistrar()}
          disabled={!codigo || registrar.isPending}
        >
          {registrar.isPending ? 'Registrando…' : 'Registrar uso'}
        </Button>

        {porGatilho.size > 0 && (
          <div className="space-y-1.5 border-t pt-3">
            <p className="text-xs font-medium">Efetividade medida</p>
            <div className="flex flex-wrap gap-1.5">
              {[...porGatilho.entries()].map(([code, medida]) => {
                const g = catalogo.data?.find((c) => c.code === code);
                return (
                  <Badge key={code} variant="secondary" className="text-[10px]">
                    {g ? nomeDoGatilho(g) : code}: {medida.efetividade}% em {medida.quantidade}x
                  </Badge>
                );
              })}
            </div>
            <p className="text-[10px] text-muted-foreground">
              Conversão vale 100, resposta sem conversão vale 60. É a mesma conta que o banco faz
              para ordenar as sugestões.
            </p>
          </div>
        )}

        {historico.error && (
          <p className="text-xs text-destructive">{mensagemDeErroRelacionamento(historico.error)}</p>
        )}

        {usos.length === 0 && !historico.isLoading && (
          <p className="text-xs text-muted-foreground">
            Nenhum uso registrado. Enquanto não houver registro, as sugestões não têm histórico
            para medir e tratam todos os gatilhos como iguais.
          </p>
        )}

        <ul className="space-y-2">
          {usos.map((uso) => {
            const g = catalogo.data?.find((c) => c.code === uso.trigger_code);
            const pendente = uso.outcome === 'pending' || uso.outcome === null;
            return (
              <li key={uso.id} className="rounded-md border p-2 text-xs">
                <div className="flex items-start justify-between gap-2">
                  <div>
                    <p className="font-medium">{g ? nomeDoGatilho(g) : uso.trigger_code}</p>
                    {uso.context && <p className="text-muted-foreground">{uso.context}</p>}
                    {uso.created_at && (
                      <p className="text-[10px] text-muted-foreground">
                        {new Date(uso.created_at).toLocaleDateString('pt-BR')}
                        {uso.intensity_used ? ` · ${ROTULO_INTENSIDADE[uso.intensity_used]}` : ''}
                      </p>
                    )}
                  </div>
                  <Badge variant={pendente ? 'outline' : 'secondary'} className="shrink-0 text-[10px]">
                    {pendente ? 'Aguardando' : ROTULO_RESULTADO[(uso.outcome ?? 'pending') as ResultadoGatilho]}
                  </Badge>
                </div>

                {pendente && (
                  <div className="mt-2 flex flex-wrap gap-1.5">
                    <Button
                      size="sm" variant="outline" className="h-7 text-[10px]"
                      aria-label="Marcar que fechou negócio"
                      onClick={() => void aoMarcar(uso.id, 'positive')}
                    >
                      <Check className="mr-1 h-3 w-3" /> Fechou
                    </Button>
                    <Button
                      size="sm" variant="outline" className="h-7 text-[10px]"
                      aria-label="Marcar que respondeu sem fechar"
                      onClick={() => void aoMarcar(uso.id, 'neutral')}
                    >
                      <Clock className="mr-1 h-3 w-3" /> Respondeu
                    </Button>
                    <Button
                      size="sm" variant="outline" className="h-7 text-[10px]"
                      aria-label="Marcar que não respondeu"
                      onClick={() => void aoMarcar(uso.id, 'no_response')}
                    >
                      <X className="mr-1 h-3 w-3" /> Não respondeu
                    </Button>
                  </div>
                )}
              </li>
            );
          })}
        </ul>
      </CardContent>
    </Card>
  );
}
