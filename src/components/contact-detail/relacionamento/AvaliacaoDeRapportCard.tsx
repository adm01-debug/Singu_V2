import { useState } from 'react';
import { HeartHandshake, TrendingUp } from 'lucide-react';
import { Badge } from '@/components/ui/badge';
import { Button } from '@/components/ui/button';
import {
  Card, CardContent, CardDescription, CardHeader, CardTitle,
} from '@/components/ui/card';
import { Input } from '@/components/ui/input';
import { Label } from '@/components/ui/label';
import { Progress } from '@/components/ui/progress';
import { useToast } from '@/hooks/use-toast';
import { mensagemDeErroRelacionamento } from '@/hooks/useInteligenciaRelacionamento';
import {
  useHistoricoRapport,
  useRapportVigente,
  useSalvarAvaliacaoDeRapport,
} from '@/hooks/useHistoricoRapport';
import { ListaDeTextos } from '@/components/contact-detail/relacionamento/ListaDeTextos';
import {
  ROTULO_NIVEL_RAPPORT, ROTULO_SUB_NIVEL, SUB_NIVEIS,
  nivelDeRapport, scoreDeRapport, subNiveisPreenchidos,
  type NivelRapport, type SubNiveisRapport,
} from '@/types/rapport';

interface Props {
  contactId: string;
}

const ZERADO: SubNiveisRapport = { trust: 0, comfort: 0, engagement: 0, understanding: 0 };

/**
 * O escritor que `rapport_score_history` nunca teve.
 *
 * Enquanto não houver uma linha aqui, `generate_rapport_suggestions` devolve o padrão 50 e o
 * cartão de sugestões ao lado mostra score 50 para todo contato — e a view
 * `vw_rapport_points` fica sem nível para traduzir.
 *
 * O total não é digitado: é a média das quatro partes, para o resumo nunca contradizer o
 * detalhe. O nível sai da faixa que a view sabe traduzir.
 */
export function AvaliacaoDeRapportCard({ contactId }: Props) {
  const { toast } = useToast();
  const vigente = useRapportVigente(contactId);
  const historico = useHistoricoRapport(contactId, 10);
  const salvar = useSalvarAvaliacaoDeRapport();

  const [sub, setSub] = useState<SubNiveisRapport>(ZERADO);
  const [positivos, setPositivos] = useState<string[]>([]);
  const [negativos, setNegativos] = useState<string[]>([]);
  const [melhorias, setMelhorias] = useState<string[]>([]);

  const preenchido = subNiveisPreenchidos(sub);
  const scorePrevisto = preenchido ? scoreDeRapport(sub) : null;
  const nivelPrevisto = scorePrevisto === null ? null : nivelDeRapport(scorePrevisto);

  const anteriores = (historico.data ?? []).filter((r) => !r.is_current);
  const tendencia =
    vigente.data?.rapport_score != null && anteriores[0]?.rapport_score != null
      ? vigente.data.rapport_score - anteriores[0].rapport_score
      : null;

  async function aoSalvar() {
    if (!preenchido) return;
    try {
      await salvar.mutateAsync({
        contatoId: contactId,
        subNiveis: sub,
        indicadoresPositivos: positivos,
        indicadoresNegativos: negativos,
        sugestoesDeMelhoria: melhorias,
      });
      setSub(ZERADO);
      setPositivos([]);
      setNegativos([]);
      setMelhorias([]);
      toast({
        title: 'Rapport avaliado',
        description: 'As sugestões de rapport passam a usar este score em vez do padrão 50.',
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
        <CardTitle className="flex items-center justify-between text-sm">
          <span className="flex items-center gap-2">
            <HeartHandshake className="h-4 w-4 text-success" /> Avaliação de rapport
          </span>
          {vigente.data?.rapport_score != null && (
            <Badge variant="secondary" className="text-[10px]">
              {vigente.data.rapport_score}
              {vigente.data.rapport_level
                ? ` · ${ROTULO_NIVEL_RAPPORT[vigente.data.rapport_level as NivelRapport] ?? vigente.data.rapport_level}`
                : ''}
            </Badge>
          )}
        </CardTitle>
        <CardDescription className="text-xs">
          Sem nenhuma avaliação, as sugestões de rapport usam o padrão 50 — igual para todo
          contato.
        </CardDescription>
      </CardHeader>
      <CardContent className="space-y-4">
        {vigente.isLoading && <p className="text-xs text-muted-foreground">Carregando…</p>}
        {vigente.error && (
          <p className="text-xs text-destructive">{mensagemDeErroRelacionamento(vigente.error)}</p>
        )}

        {vigente.data && (
          <div className="space-y-1.5">
            <Progress value={vigente.data.rapport_score ?? 0} className="h-2" />
            <div className="flex flex-wrap gap-1.5">
              {SUB_NIVEIS.map((eixo) => {
                const valor =
                  eixo === 'trust' ? vigente.data?.trust_level
                  : eixo === 'comfort' ? vigente.data?.comfort_level
                  : eixo === 'engagement' ? vigente.data?.engagement_level
                  : vigente.data?.mutual_understanding;
                return (
                  <Badge key={eixo} variant="outline" className="text-[10px]">
                    {ROTULO_SUB_NIVEL[eixo]}: {valor ?? '—'}
                  </Badge>
                );
              })}
            </div>
            {tendencia !== null && (
              <p className="flex items-center gap-1 text-[10px] text-muted-foreground">
                <TrendingUp className="h-3 w-3" />
                {tendencia > 0 ? `+${tendencia}` : tendencia} em relação à avaliação anterior
              </p>
            )}
            {(vigente.data.improvement_suggestions ?? []).map((s) => (
              <p key={s} className="text-xs text-muted-foreground">• {s}</p>
            ))}
          </div>
        )}

        <div className="space-y-3 border-t pt-3">
          <p className="text-xs font-medium">
            {vigente.data ? 'Nova avaliação' : 'Primeira avaliação'}
          </p>

          {SUB_NIVEIS.map((eixo) => (
            <div key={eixo} className="space-y-1">
              <Label htmlFor={`rapport-${eixo}`} className="text-xs">
                {ROTULO_SUB_NIVEL[eixo]}: {sub[eixo]}
              </Label>
              <Input
                id={`rapport-${eixo}`}
                type="range"
                min={0}
                max={100}
                step={5}
                value={sub[eixo]}
                aria-label={`${ROTULO_SUB_NIVEL[eixo]}, de 0 a 100`}
                onChange={(e) => setSub({ ...sub, [eixo]: Number(e.target.value) })}
              />
            </div>
          ))}

          {scorePrevisto !== null && nivelPrevisto && (
            <p className="rounded-md bg-muted/50 p-2 text-xs">
              Score que será gravado: <strong>{scorePrevisto}</strong> (
              {ROTULO_NIVEL_RAPPORT[nivelPrevisto]}) — média das quatro partes.
            </p>
          )}

          <ListaDeTextos
            rotulo="Sinais positivos"
            itens={positivos}
            onMudar={setPositivos}
            exemplo="Ex.: devolveu a ligação no mesmo dia"
          />
          <ListaDeTextos
            rotulo="Sinais negativos"
            itens={negativos}
            onMudar={setNegativos}
            exemplo="Ex.: respostas curtas por escrito"
          />
          <ListaDeTextos
            rotulo="O que fazer para melhorar"
            itens={melhorias}
            onMudar={setMelhorias}
            descricao="Aparece no cartão de pontos de rapport e na view do painel."
            exemplo="Ex.: mandar o resumo por escrito antes da call"
          />

          {!preenchido && (
            <p className="text-xs text-muted-foreground">
              Com as quatro partes em zero não há avaliação para salvar.
            </p>
          )}

          <Button size="sm" disabled={!preenchido || salvar.isPending} onClick={() => void aoSalvar()}>
            {salvar.isPending ? 'Salvando…' : 'Salvar avaliação'}
          </Button>
        </div>

        {anteriores.length > 0 && (
          <div className="space-y-1 border-t pt-3">
            <p className="text-xs font-medium">Avaliações anteriores</p>
            <ul className="space-y-1">
              {anteriores.map((r) => (
                <li key={r.id} className="flex items-center justify-between text-xs">
                  <span>
                    {r.rapport_score}
                    {r.rapport_level
                      ? ` · ${ROTULO_NIVEL_RAPPORT[r.rapport_level as NivelRapport] ?? r.rapport_level}`
                      : ''}
                  </span>
                  <span className="text-muted-foreground">
                    {r.assessed_at ? new Date(r.assessed_at).toLocaleDateString('pt-BR') : '—'}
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
