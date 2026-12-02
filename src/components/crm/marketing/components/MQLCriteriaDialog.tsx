import { useState, useEffect } from 'react';
import { Dialog, DialogContent, DialogFooter, DialogHeader, DialogTitle, DialogDescription } from '@/components/ui/dialog';
import { Button } from '@/components/ui/button';
import { Input } from '@/components/ui/input';
import { Label } from '@/components/ui/label';
import { Switch } from '@/components/ui/switch';
import { Textarea } from '@/components/ui/textarea';
import type { MQLCriteria } from '@/hooks/useMQL';

export interface MQLCriteriaDraft {
  id?: string;
  name: string;
  description: string | null;
  conditions: { min_score: number };
  is_active: boolean;
  priority: number;
}

interface MQLCriteriaDialogProps {
  open: boolean;
  onOpenChange: (open: boolean) => void;
  /** Critério em edição; ausente = novo. */
  criteria?: MQLCriteria | null;
  onSave: (draft: MQLCriteriaDraft) => void;
  isSaving?: boolean;
}

const PADRAO: MQLCriteriaDraft = {
  name: '',
  description: null,
  conditions: { min_score: 50 },
  is_active: true,
  priority: 0,
};

/**
 * Editor de critério de MQL.
 *
 * Só expõe o que a avaliação em produção realmente usa: `evaluate_mql` lê
 * `conditions->>'min_score'` e ordena por `priority DESC`, e o cron
 * `mql-evaluator` só olha os critérios com `is_active = true`. Os campos
 * `auto_handoff` e `handoff_to_role` existem na tabela mas nenhum consumidor
 * os lê hoje — ficam de fora para a tela não prometer automação inexistente.
 */
export function MQLCriteriaDialog({ open, onOpenChange, criteria, onSave, isSaving }: MQLCriteriaDialogProps) {
  const [draft, setDraft] = useState<MQLCriteriaDraft>(PADRAO);

  useEffect(() => {
    if (!open) return;
    setDraft(criteria
      ? {
          id: criteria.id,
          name: criteria.name,
          description: criteria.description,
          conditions: { min_score: criteria.conditions?.min_score ?? 0 },
          is_active: criteria.is_active,
          priority: criteria.priority,
        }
      : PADRAO);
  }, [open, criteria]);

  const nomeValido = draft.name.trim().length > 0;

  const salvar = () => {
    if (!nomeValido || isSaving) return;
    onSave({
      ...draft,
      name: draft.name.trim(),
      description: draft.description?.trim() ? draft.description.trim() : null,
    });
  };

  return (
    <Dialog open={open} onOpenChange={onOpenChange}>
      <DialogContent className="max-w-md">
        <DialogHeader>
          <DialogTitle>{criteria ? 'Editar critério' : 'Novo critério de MQL'}</DialogTitle>
          <DialogDescription>
            Um lead é qualificado quando o score dele alcança o mínimo. Entre vários
            critérios, vale o de maior prioridade.
          </DialogDescription>
        </DialogHeader>

        <div className="space-y-4">
          <div className="space-y-1.5">
            <Label htmlFor="mql-nome">Nome</Label>
            <Input
              id="mql-nome"
              value={draft.name}
              onChange={(e) => setDraft(d => ({ ...d, name: e.target.value }))}
              placeholder="Ex.: Lead quente de inbound"
            />
          </div>

          <div className="space-y-1.5">
            <Label htmlFor="mql-descricao">Descrição (opcional)</Label>
            <Textarea
              id="mql-descricao"
              value={draft.description ?? ''}
              onChange={(e) => setDraft(d => ({ ...d, description: e.target.value }))}
              placeholder="Quando este critério deve valer"
              rows={2}
            />
          </div>

          <div className="grid grid-cols-2 gap-3">
            <div className="space-y-1.5">
              <Label htmlFor="mql-score">Score mínimo</Label>
              <Input
                id="mql-score"
                type="number"
                min={0}
                max={100}
                value={draft.conditions.min_score}
                onChange={(e) => setDraft(d => ({ ...d, conditions: { min_score: Number(e.target.value) } }))}
              />
            </div>
            <div className="space-y-1.5">
              <Label htmlFor="mql-prioridade">Prioridade</Label>
              <Input
                id="mql-prioridade"
                type="number"
                min={0}
                value={draft.priority}
                onChange={(e) => setDraft(d => ({ ...d, priority: Number(e.target.value) }))}
              />
            </div>
          </div>

          <div className="flex items-center justify-between rounded-lg border border-border/50 p-3">
            <div>
              <Label htmlFor="mql-ativo" className="cursor-pointer">Critério ativo</Label>
              <p className="text-xs text-muted-foreground">
                Só os ativos entram na avaliação automática de hora em hora.
              </p>
            </div>
            <Switch
              id="mql-ativo"
              checked={draft.is_active}
              onCheckedChange={(checked) => setDraft(d => ({ ...d, is_active: checked }))}
            />
          </div>
        </div>

        <DialogFooter>
          <Button variant="outline" onClick={() => onOpenChange(false)} disabled={isSaving}>
            Cancelar
          </Button>
          <Button onClick={salvar} disabled={!nomeValido || isSaving}>
            {isSaving ? 'Salvando...' : 'Salvar critério'}
          </Button>
        </DialogFooter>
      </DialogContent>
    </Dialog>
  );
}
