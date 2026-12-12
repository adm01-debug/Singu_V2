import { useMemo, useState } from 'react';
import { Activity, Save } from 'lucide-react';
import { toast } from 'sonner';
import { Badge } from '@/components/ui/badge';
import { Button } from '@/components/ui/button';
import { Card, CardContent, CardHeader, CardTitle } from '@/components/ui/card';
import { Label } from '@/components/ui/label';
import { Select, SelectContent, SelectItem, SelectTrigger, SelectValue } from '@/components/ui/select';
import { Slider } from '@/components/ui/slider';
import { Textarea } from '@/components/ui/textarea';
import { useAvaliacoesDisc, useSalvarAvaliacaoDisc } from '@/hooks/usePerfilRelacionamento';
import { mensagemDeErroRelacionamento } from '@/hooks/useInteligenciaRelacionamento';
import {
  METODOS_DISC,
  PERFIS_DISC,
  ROTULO_METODO_DISC,
  ROTULO_PERFIL_DISC,
  perfisDosScores,
  type MetodoDisc,
  type PerfilDisc,
} from '@/types/relacionamento';

interface Props {
  contactId: string;
  /** Letra que o vendedor já registrou em `contact_behavior`, para não começar do zero. */
  discDoComportamento?: string | null;
  /** Mantém `contact_behavior` coerente com a avaliação gravada. */
  onSincronizarComportamento?: (dados: { disc_primary: PerfilDisc; disc_confidence: number; disc_notes?: string }) => void;
}

const PLACAR_INICIAL: Record<PerfilDisc, number> = { D: 25, I: 25, S: 25, C: 25 };

/**
 * Avaliação DISC com placar, gravada em `disc_assessments`.
 *
 * É esta tabela que `generate_pre_contact_briefing`, `get_adapted_script`,
 * `suggest_triggers_for_contact` e `vw_disc_compatibility` leem — e nada no sistema a
 * escrevia: o perfil que o vendedor digitava ia para `contact_behavior.disc_primary`, que o
 * motor não consulta. Resultado: briefing genérico, script sem adaptação e nenhuma
 * compatibilidade calculada. Este cartão fecha essa ligação e continua atualizando
 * `contact_behavior`, para os cartões que já leem de lá não regredirem.
 *
 * O perfil primário e o secundário saem da ordem do placar (ninguém digita a letra):
 * é a regra que as quatro funções consomem.
 */
export function AvaliacaoDiscCard({ contactId, discDoComportamento, onSincronizarComportamento }: Props) {
  const { data: avaliacoes = [], isLoading } = useAvaliacoesDisc(contactId);
  const salvar = useSalvarAvaliacaoDisc(contactId);
  const vigente = avaliacoes.find((a) => a.is_current) ?? null;

  const [placar, setPlacar] = useState<Record<PerfilDisc, number>>(() => {
    const letra = (vigente?.primary_profile ?? discDoComportamento) as PerfilDisc | undefined;
    if (!letra || !PERFIS_DISC.includes(letra)) return PLACAR_INICIAL;
    return { ...PLACAR_INICIAL, [letra]: 70 };
  });
  const [metodo, setMetodo] = useState<MetodoDisc>('manual');
  const [confianca, setConfianca] = useState(70);
  const [observacoes, setObservacoes] = useState('');

  const derivado = useMemo(() => perfisDosScores(placar), [placar]);

  const gravar = () => {
    salvar.mutate(
      {
        d: placar.D,
        i: placar.I,
        s: placar.S,
        c: placar.C,
        metodo,
        confianca: confianca / 100,
        interacoesAnalisadas: null,
        observacoes,
      },
      {
        onSuccess: () => {
          toast.success(`Avaliação DISC gravada: perfil ${derivado.combinado}`);
          onSincronizarComportamento?.({
            disc_primary: derivado.primario,
            disc_confidence: confianca,
            disc_notes: observacoes.trim() || undefined,
          });
        },
        onError: (erro) => toast.error(mensagemDeErroRelacionamento(erro)),
      },
    );
  };

  return (
    <Card>
      <CardHeader className="pb-3">
        <CardTitle className="flex items-center justify-between text-sm">
          <span className="flex items-center gap-2">
            <Activity className="h-4 w-4 text-primary" /> Avaliação DISC com placar
          </span>
          {vigente && (
            <Badge variant="outline" className="text-[10px]">
              Vigente: {vigente.combined_profile ?? vigente.primary_profile}
            </Badge>
          )}
        </CardTitle>
      </CardHeader>
      <CardContent className="space-y-4">
        <p className="text-[11px] text-muted-foreground">
          O placar alimenta o briefing pré-contato, o script adaptado e a sugestão de gatilhos.
          Sem avaliação gravada, os três saem genéricos.
        </p>

        <div className="space-y-3">
          {PERFIS_DISC.map((letra) => (
            <div key={letra} className="space-y-1">
              <div className="flex items-center justify-between">
                <Label className="text-xs">{ROTULO_PERFIL_DISC[letra]}</Label>
                <span className="text-xs font-semibold text-foreground">{placar[letra]}</span>
              </div>
              <Slider
                value={[placar[letra]]}
                min={0}
                max={100}
                step={1}
                aria-label={ROTULO_PERFIL_DISC[letra]}
                onValueChange={([valor]) => setPlacar((p) => ({ ...p, [letra]: valor }))}
              />
            </div>
          ))}
        </div>

        <div className="rounded border bg-muted/40 p-2 text-xs">
          Perfil calculado: <strong>{derivado.primario}</strong> com apoio de{' '}
          <strong>{derivado.secundario}</strong> — gravado como <strong>{derivado.combinado}</strong>.
        </div>

        <div className="grid gap-3 sm:grid-cols-2">
          <div className="space-y-1.5">
            <Label className="text-xs">Como foi avaliado</Label>
            <Select value={metodo} onValueChange={(v) => setMetodo(v as MetodoDisc)}>
              <SelectTrigger className="h-8 text-xs" aria-label="Como foi avaliado">
                <SelectValue />
              </SelectTrigger>
              <SelectContent>
                {METODOS_DISC.map((m) => (
                  <SelectItem key={m} value={m} className="text-xs">
                    {ROTULO_METODO_DISC[m]}
                  </SelectItem>
                ))}
              </SelectContent>
            </Select>
          </div>
          <div className="space-y-1.5">
            <div className="flex items-center justify-between">
              <Label className="text-xs">Confiança na avaliação</Label>
              <span className="text-xs font-semibold">{confianca}%</span>
            </div>
            <Slider
              value={[confianca]}
              min={0}
              max={100}
              step={5}
              aria-label="Confiança na avaliação"
              onValueChange={([valor]) => setConfianca(valor)}
            />
          </div>
        </div>

        <div className="space-y-1.5">
          <Label className="text-xs">Observações</Label>
          <Textarea
            value={observacoes}
            onChange={(e) => setObservacoes(e.target.value)}
            rows={2}
            className="text-xs"
            placeholder="O que levou a esse placar"
            aria-label="Observações"
          />
        </div>

        <Button onClick={gravar} disabled={salvar.isPending || isLoading} size="sm" className="gap-1.5">
          <Save className="h-3.5 w-3.5" />
          {salvar.isPending ? 'Gravando…' : 'Gravar avaliação'}
        </Button>

        {avaliacoes.length > 0 && (
          <div className="border-t pt-2">
            <p className="mb-1 text-xs font-medium text-muted-foreground">Histórico</p>
            <ul className="space-y-1">
              {avaliacoes.slice(0, 5).map((a) => (
                <li key={a.id} className="flex items-center justify-between text-[11px]">
                  <span>
                    {a.combined_profile ?? a.primary_profile} · D{a.d_score} I{a.i_score} S{a.s_score} C{a.c_score}
                  </span>
                  <span className="text-muted-foreground">
                    {a.created_at ? new Date(a.created_at).toLocaleDateString('pt-BR') : '—'}
                    {a.is_current ? ' · vigente' : ''}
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
