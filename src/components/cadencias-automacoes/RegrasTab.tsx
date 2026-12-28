import { useState } from 'react';
import { Plus } from 'lucide-react';
import { Badge } from '@/components/ui/badge';
import { Button } from '@/components/ui/button';
import { Card, CardContent } from '@/components/ui/card';
import { Skeleton } from '@/components/ui/skeleton';
// eslint-disable-next-line @typescript-eslint/no-restricted-imports -- caso anterior a fronteira components/pages
import { RuleFormDialog } from '@/pages/automacoes/RuleFormDialog';
import { TRIGGER_OPTIONS, type CreateRuleData } from '@/hooks/useAutomationRules';
import { useCriarRegraV2, useRegrasAutomacao } from '@/hooks/useCadenciasAutomacoes';

/**
 * Criação de regras "Se X acontecer → Faça Y" via create_automation_rule_v2.
 * O RuleFormDialog fecha ao enviar; o rascunho é guardado para reabrir sem perder
 * o que foi digitado quando a validação ou o banco recusar a regra.
 */
export function RegrasTab() {
  const [aberto, setAberto] = useState(false);
  const [rascunho, setRascunho] = useState<(CreateRuleData & { id?: string }) | undefined>(undefined);
  const regras = useRegrasAutomacao();
  const criar = useCriarRegraV2();

  const enviar = (dados: CreateRuleData) => {
    setRascunho(dados);
    criar.mutate(dados, {
      onSuccess: () => setRascunho(undefined),
      onError: () => setAberto(true),
    });
  };

  return (
    <div className="space-y-4">
      <div className="flex items-center justify-between gap-2">
        <p className="text-sm text-muted-foreground">
          Regras automáticas da sua conta. Novas regras nascem ativas.
        </p>
        <Button onClick={() => setAberto(true)} disabled={criar.isPending}>
          <Plus className="mr-1 h-4 w-4" /> {criar.isPending ? 'Criando...' : 'Nova regra'}
        </Button>
      </div>

      {regras.isLoading && <Skeleton className="h-24 w-full" />}
      {regras.isError && <p className="text-sm text-destructive">Não foi possível carregar as regras.</p>}
      {regras.data && regras.data.length === 0 && (
        <Card>
          <CardContent className="p-6 text-center text-sm text-muted-foreground">
            Nenhuma regra criada ainda.
          </CardContent>
        </Card>
      )}

      <div className="grid gap-3 md:grid-cols-2">
        {(regras.data ?? []).map((r) => (
          <Card key={r.id}>
            <CardContent className="space-y-1 p-4">
              <div className="flex items-start justify-between gap-2">
                <p className="font-medium">{r.name}</p>
                <Badge variant={r.is_active ? 'default' : 'secondary'}>{r.is_active ? 'Ativa' : 'Pausada'}</Badge>
              </div>
              {r.description && <p className="text-xs text-muted-foreground">{r.description}</p>}
              <p className="text-xs text-muted-foreground">
                Gatilho: {TRIGGER_OPTIONS.find((t) => t.value === r.trigger_type)?.label ?? r.trigger_type} · {r.execution_count} execuções
              </p>
            </CardContent>
          </Card>
        ))}
      </div>

      <RuleFormDialog open={aberto} onOpenChange={setAberto} onSubmit={enviar} initialData={rascunho} />
    </div>
  );
}
