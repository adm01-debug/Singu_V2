import { useState } from 'react';
import { Brain, History } from 'lucide-react';
import { Badge } from '@/components/ui/badge';
import { Button } from '@/components/ui/button';
import {
  Card, CardContent, CardDescription, CardHeader, CardTitle,
} from '@/components/ui/card';
import { Input } from '@/components/ui/input';
import { Label } from '@/components/ui/label';
import {
  Select, SelectContent, SelectItem, SelectTrigger, SelectValue,
} from '@/components/ui/select';
import { useToast } from '@/hooks/use-toast';
import { mensagemDeErroRelacionamento } from '@/hooks/useInteligenciaRelacionamento';
import {
  useHistoricoMeuPerfilDisc,
  useMeuPerfilDisc,
  useSalvarMeuPerfilDisc,
} from '@/hooks/useMeuPerfilDisc';
import {
  METODOS_DISC_VENDEDOR, ROTULO_METODO_VENDEDOR,
  SCORE_MAXIMO, SCORE_MINIMO, scoresEstaoPreenchidos, scoresParaRegistro,
  type MetodoDiscVendedor, type ScoresDisc,
} from '@/types/discVendedor';
import { perfisDosScores } from '@/types/relacionamento';

const ROTULO_EIXO: Record<'d' | 'i' | 's' | 'c', string> = {
  d: 'D — Dominância',
  i: 'I — Influência',
  s: 'S — Estabilidade',
  c: 'C — Conformidade',
};

const ZERADO: ScoresDisc = { d: 0, i: 0, s: 0, c: 0 };

/**
 * O DISC do próprio vendedor com os quatro scores, gravado em `user_disc_profile`.
 *
 * A aba "Meu PNL" já deixa escolher uma letra, e é dela que a compatibilidade do contato lê.
 * Este cartão não a substitui: mede o quanto de cada eixo, deriva a letra dos scores e espelha
 * a letra de volta no mesmo lugar, para as duas telas nunca discordarem.
 */
export function MeuPerfilDiscCard() {
  const { toast } = useToast();
  const { data: vigente, isLoading, error } = useMeuPerfilDisc();
  const { data: historico = [] } = useHistoricoMeuPerfilDisc(5);
  const salvar = useSalvarMeuPerfilDisc();

  const [scores, setScores] = useState<ScoresDisc>(ZERADO);
  const [metodo, setMetodo] = useState<MetodoDiscVendedor>('self_reported');

  const preenchido = scoresEstaoPreenchidos(scores);
  const derivado = preenchido ? perfisDosScores(scoresParaRegistro(scores)) : null;

  async function aoSalvar() {
    if (!preenchido) return;
    try {
      await salvar.mutateAsync({ scores, metodo });
      setScores(ZERADO);
      toast({
        title: 'Perfil medido salvo',
        description: 'A letra foi espelhada no seu perfil de PNL, usada na compatibilidade.',
      });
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
        <CardTitle className="flex items-center justify-between text-base">
          <span className="flex items-center gap-2">
            <Brain className="h-4 w-4 text-primary" /> Meu DISC medido
          </span>
          {vigente && (
            <Badge variant="secondary" className="text-[10px]">
              {vigente.primary_profile}
              {vigente.secondary_profile}
              {vigente.assessed_at
                ? ` · ${new Date(vigente.assessed_at).toLocaleDateString('pt-BR')}`
                : ''}
            </Badge>
          )}
        </CardTitle>
        <CardDescription className="text-xs">
          A letra sozinha não diz o quanto: 80/20/10/10 e 35/34/33/30 são os dois “D”, e a
          distância até o contato não é a mesma. Aqui entram os quatro eixos.
        </CardDescription>
      </CardHeader>
      <CardContent className="space-y-4">
        {isLoading && <p className="text-xs text-muted-foreground">Carregando…</p>}
        {error && <p className="text-xs text-destructive">{mensagemDeErroRelacionamento(error)}</p>}

        {vigente && (
          <div className="grid grid-cols-4 gap-2">
            {(['d', 'i', 's', 'c'] as const).map((eixo) => (
              <div key={`atual-${eixo}`} className="rounded-md border p-2 text-center">
                <p className="text-lg font-semibold tabular-nums">
                  {vigente[`${eixo}_score`]}
                </p>
                <p className="text-[10px] uppercase text-muted-foreground">{eixo}</p>
              </div>
            ))}
          </div>
        )}

        <div className="space-y-3 border-t pt-3">
          <p className="text-xs font-medium">
            {vigente ? 'Nova medição' : 'Primeira medição'}
          </p>

          {(['d', 'i', 's', 'c'] as const).map((eixo) => (
            <div key={eixo} className="space-y-1">
              <Label htmlFor={`disc-${eixo}`} className="text-xs">
                {ROTULO_EIXO[eixo]}: {scores[eixo]}
              </Label>
              <Input
                id={`disc-${eixo}`}
                type="range"
                min={SCORE_MINIMO}
                max={SCORE_MAXIMO}
                step={1}
                value={scores[eixo]}
                aria-label={`${ROTULO_EIXO[eixo]}, de 0 a 100`}
                onChange={(e) => setScores({ ...scores, [eixo]: Number(e.target.value) })}
              />
            </div>
          ))}

          <div className="space-y-1.5">
            <Label htmlFor="disc-metodo" className="text-xs">Como foi medido</Label>
            <Select value={metodo} onValueChange={(v) => setMetodo(v as MetodoDiscVendedor)}>
              <SelectTrigger id="disc-metodo" aria-label="Como foi medido">
                <SelectValue />
              </SelectTrigger>
              <SelectContent>
                {METODOS_DISC_VENDEDOR.map((m) => (
                  <SelectItem key={m} value={m}>{ROTULO_METODO_VENDEDOR[m]}</SelectItem>
                ))}
              </SelectContent>
            </Select>
          </div>

          {derivado && (
            <p className="rounded-md bg-muted/50 p-2 text-xs">
              Perfil derivado dos scores: <strong>{derivado.combinado}</strong> (primário{' '}
              {derivado.primario}, secundário {derivado.secundario}). É esta letra que vai para o
              seu perfil de PNL.
            </p>
          )}

          {!preenchido && (
            <p className="text-xs text-muted-foreground">
              Com os quatro eixos em zero não há medição para salvar.
            </p>
          )}

          <Button size="sm" disabled={!preenchido || salvar.isPending} onClick={() => void aoSalvar()}>
            {salvar.isPending ? 'Salvando…' : 'Salvar medição'}
          </Button>
        </div>

        {historico.length > 1 && (
          <div className="space-y-1.5 border-t pt-3">
            <p className="flex items-center gap-1.5 text-xs font-medium">
              <History className="h-3.5 w-3.5" /> Medições anteriores
            </p>
            <ul className="space-y-1">
              {historico.filter((h) => !h.is_current).map((h) => (
                <li key={h.id} className="flex items-center justify-between text-xs">
                  <span>
                    {h.primary_profile}{h.secondary_profile} ·{' '}
                    {[h.d_score, h.i_score, h.s_score, h.c_score].join('/')}
                  </span>
                  <span className="text-muted-foreground">
                    {h.assessed_at ? new Date(h.assessed_at).toLocaleDateString('pt-BR') : '—'}
                  </span>
                </li>
              ))}
            </ul>
          </div>
        )}
      </CardContent>
    </Card>
  );
}
