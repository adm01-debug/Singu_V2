import React, { useRef } from 'react';
import { Card, CardContent, CardHeader, CardTitle } from '@/components/ui/card';
import { Badge } from '@/components/ui/badge';
import { toast } from 'sonner';
import { Progress } from '@/components/ui/progress';
import { Button } from '@/components/ui/button';
import { Tabs, TabsContent, TabsList, TabsTrigger } from '@/components/ui/tabs';
import { 
  Brain, 
  Lightbulb,
  ChevronRight,
  RefreshCcw,
  ShieldCheck
} from 'lucide-react';
import { VAK_LABELS } from '@/types/vak';
import { METAPROGRAM_LABELS } from '@/types/metaprograms';
import { useNLPAnalysisValidation } from '@/hooks/useNLPAnalysisValidation';
import { Dialog, DialogContent, DialogDescription, DialogHeader, DialogTitle, DialogTrigger } from '@/components/ui/dialog';

interface VAKProfile {
  primary: string;
  confidence: number;
  scores: Record<string, number>;
  historyId?: string;
}

interface MetaprogramProfile {
  motivationDirection: string;
  motivationConfidence: number;
  referenceFrame: string;
  referenceConfidence: number;
  workingStyle: string;
  workingConfidence: number;
}

interface Reframing {
  objection: string;
  suggested_response: string;
}

interface Props {
  contactId: string;
  vakProfile: VAKProfile | null;
  metaprogramProfile: MetaprogramProfile | null;
  reframings: Reframing[];
  onRefetch?: () => void;
}

export function NLPAnalysisCard({ contactId: _contactId, vakProfile, metaprogramProfile, reframings, onRefetch }: Props) {
  const { validateVAK } = useNLPAnalysisValidation();
  const ultimaValidacao = useRef<{ id: string; em: number } | null>(null);

  const renderVAK = () => {
    if (!vakProfile) return <div className="py-8 text-center text-muted-foreground text-sm">Nenhuma análise VAK disponível.</div>;

    return (
      <div className="space-y-6">
        <div className="flex items-center justify-between">
          <div className="flex items-center gap-2">
            <span className="text-2xl">{VAK_LABELS[vakProfile.primary as keyof typeof VAK_LABELS]?.icon}</span>
            <div>
              <p className="text-sm font-bold">{VAK_LABELS[vakProfile.primary as keyof typeof VAK_LABELS]?.fullName}</p>
              <p className="text-[10px] text-muted-foreground">Sistema Dominante</p>
            </div>
          </div>
          <div className="text-right">
            <p className="text-xs font-bold">{vakProfile.confidence}%</p>
            <p className="text-[10px] text-muted-foreground">Confiança</p>
          </div>
        </div>

        <div className="space-y-3">
          {Object.entries(vakProfile.scores).map(([key, score]) => {
            const label = VAK_LABELS[key[0].toUpperCase() as keyof typeof VAK_LABELS];
            return (
              <div key={key} className="space-y-1">
                <div className="flex justify-between text-[10px] uppercase font-bold">
                  <span>{label.name}</span>
                  <span>{Math.round(score)}%</span>
                </div>
                <Progress value={score} className={`h-1.5 ${label.color.replace('text', 'bg')}/20`} />
              </div>
            );
          })}
        </div>

        <div className="pt-4 border-t border-border/50">
          <p className="text-[10px] uppercase font-bold text-muted-foreground mb-2 flex items-center gap-1">
            <Lightbulb className="h-3 w-3" /> Dica de Comunicação
          </p>
          <p className="text-xs italic text-foreground leading-relaxed">
            "{VAK_LABELS[vakProfile.primary as keyof typeof VAK_LABELS]?.description}"
          </p>
        </div>
      </div>
    );
  };

  const renderMetaprograms = () => {
    if (!metaprogramProfile) return <div className="py-8 text-center text-muted-foreground text-sm">Nenhuma análise de metaprogramas.</div>;

    const programs = [
      { key: 'motivationDirection', value: metaprogramProfile.motivationDirection, confidence: metaprogramProfile.motivationConfidence },
      { key: 'referenceFrame', value: metaprogramProfile.referenceFrame, confidence: metaprogramProfile.referenceConfidence },
      { key: 'workingStyle', value: metaprogramProfile.workingStyle, confidence: metaprogramProfile.workingConfidence },
    ];

    return (
      <div className="space-y-4">
        {programs.map((p) => {
          const labels = (METAPROGRAM_LABELS as Record<string, Record<string, { icon: string; name: string; description: string }>>)[p.key];
          const current = labels[String(p.value)];
          
          return (
            <div key={p.key} className="p-3 rounded-lg bg-muted/30 border border-border/50">
              <div className="flex items-center justify-between mb-2">
                <p className="text-[10px] uppercase font-bold text-muted-foreground">{p.key.replace(/([A-Z])/g, ' $1')}</p>
                <Badge variant="outline" className="text-[8px] h-4">{p.confidence}%</Badge>
              </div>
              <div className="flex items-center gap-2">
                <span className="text-lg">{current.icon}</span>
                <p className="text-sm font-medium">{current.name}</p>
              </div>
              <p className="text-[10px] text-muted-foreground mt-1 leading-tight">
                {current.description}
              </p>
            </div>
          );
        })}
      </div>
    );
  };

  return (
    <Card className="h-full">
      <CardHeader className="pb-3 border-b border-border/50">
        <CardTitle className="flex items-center gap-2 text-base">
          <Brain className="h-4 w-4 text-primary" />
          Análise NLP & PNL
        </CardTitle>
      </CardHeader>
      <CardContent className="pt-4">
        <Tabs defaultValue="vak">
          <TabsList className="grid grid-cols-3 w-full mb-4">
            <TabsTrigger value="vak" className="text-[10px] uppercase">VAK</TabsTrigger>
            <TabsTrigger value="meta" className="text-[10px] uppercase">Metas</TabsTrigger>
            <TabsTrigger value="reframes" className="text-[10px] uppercase">Reframes</TabsTrigger>
          </TabsList>

          <TabsContent value="vak">
            {renderVAK()}
          </TabsContent>

          <TabsContent value="meta">
            {renderMetaprograms()}
          </TabsContent>

          <TabsContent value="reframes">
            <div className="space-y-3">
              {reframings.length === 0 ? (
                <div className="py-8 text-center text-muted-foreground text-sm">Sem reenquadramentos recentes.</div>
              ) : (
                reframings.map((r, i) => (
                  <div key={i} className="p-2 rounded border bg-card/50 text-xs">
                    <p className="font-bold text-muted-foreground mb-1">"{r.objection}"</p>
                    <p className="text-foreground italic">{r.suggested_response}</p>
                  </div>
                ))
              )}
            </div>
          </TabsContent>
        </Tabs>

        <div className="mt-6 pt-4 border-t border-border/50 flex items-center justify-between">
          <div className="flex gap-2">
            <Button variant="ghost" size="icon" aria-label="Atualizar" className="h-7 w-7 rounded-full" onClick={() => onRefetch?.()}>
              <RefreshCcw className="h-3 w-3" />
            </Button>
            <Button
              variant="ghost"
              size="icon"
              aria-label="Validar análise VAK"
              title="Validar análise VAK (registra a validação no histórico)"
              className="h-7 w-7 rounded-full text-success"
              disabled={!vakProfile}
              onClick={() => {
                if (!vakProfile) return;
                // vak_analysis_history.id vem preenchido pelo perfil carregado na ficha
                const registrationId = vakProfile.historyId;
                if (!registrationId) { toast.error('Análise sem histórico para validar'); return; }
                const anterior = ultimaValidacao.current;
                if (anterior && anterior.id === registrationId && Date.now() - anterior.em < 5_000) return;
                ultimaValidacao.current = { id: registrationId, em: Date.now() };
                void validateVAK(registrationId, true).catch(() => { /* toast tratado no hook */ });
              }}
            >
              <ShieldCheck className="h-3.5 w-3.5" />
            </Button>
          </div>
          <Dialog>
            <DialogTrigger asChild>
              <Button variant="link" size="sm" className="h-auto p-0 text-[10px] uppercase font-bold text-primary">
                Ver análise completa <ChevronRight className="h-3 w-3" />
              </Button>
            </DialogTrigger>
            <DialogContent className="max-w-lg max-h-[85vh] overflow-y-auto">
              <DialogHeader>
                <DialogTitle>Análise comportamental completa</DialogTitle>
                <DialogDescription>
                  Perfis VAK e metaprogramas calculados a partir das interações deste contato.
                </DialogDescription>
              </DialogHeader>
              <div className="space-y-4 pt-2">
                <section>
                  <p className="text-[10px] uppercase font-bold text-muted-foreground mb-2">Sistema representacional (VAK)</p>
                  {renderVAK()}
                </section>
                <section className="pt-2 border-t border-border/50">
                  <p className="text-[10px] uppercase font-bold text-muted-foreground mb-2">Metaprogramas</p>
                  {renderMetaprograms()}
                </section>
              </div>
            </DialogContent>
          </Dialog>
        </div>
      </CardContent>
    </Card>
  );
}
