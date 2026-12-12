import { useEffect, useState } from 'react';
import { SlidersHorizontal, ThumbsUp, ThumbsDown } from 'lucide-react';
import { Badge } from '@/components/ui/badge';
import { Button } from '@/components/ui/button';
import { Card, CardContent, CardHeader, CardTitle } from '@/components/ui/card';
import { Input } from '@/components/ui/input';
import { Label } from '@/components/ui/label';
import { Textarea } from '@/components/ui/textarea';
import { useToast } from '@/hooks/use-toast';
import { mensagemDeErroRelacionamento } from '@/hooks/useInteligenciaRelacionamento';
import {
  useCatalogoDeGatilhos,
  usePreferenciaDeGatilho,
  useSalvarPreferenciaDeGatilho,
} from '@/hooks/useGatilhosMedidos';
import {
  INTENSIDADE_MAXIMA, INTENSIDADE_MINIMA, ROTULO_INTENSIDADE, nomeDoGatilho,
} from '@/types/gatilhos';

interface Props {
  contactId: string;
}

const INTENSIDADE_PADRAO = 3;

/**
 * Preferência de gatilho por contato: a tabela `contact_trigger_preferences` existia com RLS,
 * CHECK de intensidade e duas colunas de array, e nenhuma linha do código escrevia nela.
 *
 * Vale 75 pontos (funciona) ou 10 (evitar) na ordenação de `suggest_triggers_for_contact`,
 * acima do neutro 50 — ou seja, o que for marcado aqui muda a ordem das sugestões.
 * Um gatilho só pode estar numa das listas; marcar numa tira da outra.
 */
export function PreferenciasDeGatilhoCard({ contactId }: Props) {
  const { toast } = useToast();
  const catalogo = useCatalogoDeGatilhos();
  const { data: preferencia, isLoading, error } = usePreferenciaDeGatilho(contactId);
  const salvar = useSalvarPreferenciaDeGatilho();

  const [funcionam, setFuncionam] = useState<string[]>([]);
  const [evitar, setEvitar] = useState<string[]>([]);
  const [intensidade, setIntensidade] = useState(INTENSIDADE_PADRAO);
  const [observacao, setObservacao] = useState('');

  useEffect(() => {
    if (!preferencia) return;
    setFuncionam(preferencia.effective_triggers ?? []);
    setEvitar(preferencia.avoid_triggers ?? []);
    setIntensidade(preferencia.preferred_intensity ?? INTENSIDADE_PADRAO);
    setObservacao(preferencia.notes ?? '');
  }, [preferencia]);

  function alternar(codigo: string, lista: 'funcionam' | 'evitar') {
    if (lista === 'funcionam') {
      setFuncionam((atual) =>
        atual.includes(codigo) ? atual.filter((c) => c !== codigo) : [...atual, codigo],
      );
      setEvitar((atual) => atual.filter((c) => c !== codigo));
      return;
    }
    setEvitar((atual) =>
      atual.includes(codigo) ? atual.filter((c) => c !== codigo) : [...atual, codigo],
    );
    setFuncionam((atual) => atual.filter((c) => c !== codigo));
  }

  async function aoSalvar() {
    try {
      await salvar.mutateAsync({
        contatoId: contactId,
        funcionam,
        evitar,
        intensidade,
        observacao: observacao.trim() || null,
      });
      toast({ title: 'Preferências salvas', description: 'As sugestões já saem reordenadas.' });
    } catch (erro) {
      toast({
        title: 'Não foi possível salvar',
        description: mensagemDeErroRelacionamento(erro),
        variant: 'destructive',
      });
    }
  }

  return (
    <Card>
      <CardHeader className="pb-3">
        <CardTitle className="flex items-center justify-between text-sm">
          <span className="flex items-center gap-2">
            <SlidersHorizontal className="h-4 w-4 text-info" /> Como este contato reage
          </span>
          {preferencia?.updated_at && (
            <Badge variant="outline" className="text-[10px]">
              {new Date(preferencia.updated_at).toLocaleDateString('pt-BR')}
            </Badge>
          )}
        </CardTitle>
      </CardHeader>
      <CardContent className="space-y-4">
        {isLoading && <p className="text-xs text-muted-foreground">Carregando…</p>}
        {error && <p className="text-xs text-destructive">{mensagemDeErroRelacionamento(error)}</p>}

        <div className="space-y-1.5">
          <Label htmlFor="pref-intensidade" className="text-xs">
            Intensidade que ele aceita: {ROTULO_INTENSIDADE[intensidade]}
          </Label>
          <Input
            id="pref-intensidade"
            type="range"
            min={INTENSIDADE_MINIMA}
            max={INTENSIDADE_MAXIMA}
            step={1}
            value={intensidade}
            aria-label="Intensidade preferida, de 1 a 5"
            onChange={(e) => setIntensidade(Number(e.target.value))}
          />
        </div>

        <div className="space-y-2">
          <p className="flex items-center gap-1.5 text-xs font-medium">
            <ThumbsUp className="h-3.5 w-3.5 text-success" /> Funciona com ele
          </p>
          <div className="flex flex-wrap gap-1.5">
            {(catalogo.data ?? []).map((g) => (
              <Button
                key={`ok-${g.code}`}
                type="button"
                size="sm"
                variant={funcionam.includes(g.code) ? 'default' : 'outline'}
                className="h-7 text-[10px]"
                aria-pressed={funcionam.includes(g.code)}
                aria-label={`Marcar ${nomeDoGatilho(g)} como efetivo com este contato`}
                onClick={() => alternar(g.code, 'funcionam')}
              >
                {nomeDoGatilho(g)}
              </Button>
            ))}
          </div>
        </div>

        <div className="space-y-2">
          <p className="flex items-center gap-1.5 text-xs font-medium">
            <ThumbsDown className="h-3.5 w-3.5 text-destructive" /> Evitar com ele
          </p>
          <div className="flex flex-wrap gap-1.5">
            {(catalogo.data ?? []).map((g) => (
              <Button
                key={`no-${g.code}`}
                type="button"
                size="sm"
                variant={evitar.includes(g.code) ? 'destructive' : 'outline'}
                className="h-7 text-[10px]"
                aria-pressed={evitar.includes(g.code)}
                aria-label={`Marcar ${nomeDoGatilho(g)} para evitar com este contato`}
                onClick={() => alternar(g.code, 'evitar')}
              >
                {nomeDoGatilho(g)}
              </Button>
            ))}
          </div>
        </div>

        <div className="space-y-1.5">
          <Label htmlFor="pref-observacao" className="text-xs">Observação</Label>
          <Textarea
            id="pref-observacao"
            rows={2}
            value={observacao}
            placeholder="O que você percebeu sobre o que funciona com ele"
            aria-label="Observação sobre as preferências"
            onChange={(e) => setObservacao(e.target.value)}
          />
        </div>

        <Button size="sm" onClick={() => void aoSalvar()} disabled={salvar.isPending}>
          {salvar.isPending ? 'Salvando…' : 'Salvar preferências'}
        </Button>
      </CardContent>
    </Card>
  );
}
