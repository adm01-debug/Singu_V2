import { 
  Target, 
  Zap, 
  Shield, 
  TrendingUp, 
  Clock, 
  Award,
  Scale,
  BrainCircuit
} from 'lucide-react';
import { Card, CardContent } from '@/components/ui/card';
import { Badge } from '@/components/ui/badge';


import { motion } from 'framer-motion';
import { useContactBehavior } from '@/hooks/useContactBehavior';
import { cn } from '@/lib/utils';

interface Props {
  contactId: string;
}

const CRITERIA_ICONS: Record<string, typeof Target> = {
  price: Scale,
  quality: Award,
  speed: Clock,
  support: Shield,
  innovation: Zap,
  security: Shield,
  roi: TrendingUp,
  default: Target
};

// A tela que grava os criterios e a aba Comportamental > Decisao
// (`DecisionMakingSubTab`), que escreve em `contact_decision_making`. A tabela
// `decision_criteria`, que este card lia antes, nao tem escritor no sistema:
// por isso o card ficava eternamente em "Critérios não detectados".
export function DecisionCriteriaElite({ contactId }: Props) {
  const { decision, isLoading } = useContactBehavior(contactId);
  const criteria = (decision?.decision_criteria ?? [])
    .map((name, index) => ({
      id: `${index}-${name}`,
      name,
      criteria_type: 'default',
      how_to_address: null as string | null,
      priority: 5,
    }))
    .reverse();

  if (isLoading) {
    return <div className="h-48 flex items-center justify-center animate-pulse bg-muted/20 rounded-xl" />;
  }

  if (!criteria || criteria.length === 0) {
    return (
      <Card className="border-dashed">
        <CardContent className="py-8 text-center">
          <Target className="h-8 w-8 text-muted-foreground/30 mx-auto mb-2" />
          <p className="text-sm font-medium">Critérios não informados</p>
          <p className="text-xs text-muted-foreground">Cadastre na aba Comportamental › Decisão, no campo de critérios, para ver a prioridade aqui.</p>
        </CardContent>
      </Card>
    );
  }

  return (
    <div className="space-y-4">
      <div className="flex items-center justify-between">
        <div className="flex items-center gap-2">
          <div className="p-1.5 rounded-lg bg-blue-500/10 text-blue-600">
            <Target className="h-4 w-4" />
          </div>
          <div>
            <h3 className="text-sm font-bold">Critérios de Decisão</h3>
            <p className="text-[10px] text-muted-foreground uppercase font-semibold tracking-wider">Prioridade na decisão</p>
          </div>
        </div>
        <BrainCircuit className="h-4 w-4 text-primary/40" />
      </div>

      <div className="grid gap-3">
        {criteria.map((item, index) => {
          const Icon = CRITERIA_ICONS[item.criteria_type.toLowerCase()] || CRITERIA_ICONS.default;
          // A origem (aba Comportamental) guarda uma lista de criterios sem peso;
          // o que existe de real e a ordem em que foram cadastrados.
          const rank = index + 1;

          return (
            <motion.div
              key={item.id}
              initial={{ opacity: 0, x: -10 }}
              animate={{ opacity: 1, x: 0 }}
              transition={{ delay: index * 0.1 }}
            >
              <Card className="group hover:border-primary/30 transition-all cursor-default overflow-hidden">
                <CardContent className="p-4 relative">
                  <div className="flex items-start gap-4">
                    <div className={cn(
                      "p-2.5 rounded-xl transition-colors",
                      rank === 1 ? "bg-red-500/10 text-red-600" :
                      rank === 2 ? "bg-orange-500/10 text-orange-600" :
                      "bg-blue-500/10 text-blue-600"
                    )}>
                      <Icon className="h-5 w-5" />
                    </div>
                    
                    <div className="flex-1 space-y-2">
                      <div className="flex items-center justify-between">
                        <h4 className="text-sm font-bold">{item.name}</h4>
                        <Badge variant="outline" className="text-[9px] uppercase tracking-tighter h-4">
                          Prioridade #{rank}
                        </Badge>
                      </div>

                      {item.how_to_address && (
                        <div className="mt-2 p-2 rounded-lg bg-primary/5 border border-primary/10 group-hover:bg-primary/10 transition-colors">
                          <div className="flex items-center gap-1.5 text-[10px] font-bold text-primary uppercase mb-1">
                            <Zap className="h-3 w-3 fill-current" />
                            Estratégia Recomendada
                          </div>
                          <p className="text-[11px] text-foreground/80 leading-snug">
                            {item.how_to_address}
                          </p>
                        </div>
                      )}
                    </div>
                  </div>
                </CardContent>
              </Card>
            </motion.div>
          );
        })}
      </div>
    </div>
  );
}