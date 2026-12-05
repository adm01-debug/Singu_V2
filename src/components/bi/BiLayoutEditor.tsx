import { useMemo } from 'react';
import { ArrowDown, ArrowUp, Eye, EyeOff, RotateCcw } from 'lucide-react';
import { Button } from '@/components/ui/button';
import { Card, CardContent, CardDescription, CardHeader, CardTitle } from '@/components/ui/card';
import { Switch } from '@/components/ui/switch';
import { Label } from '@/components/ui/label';
import { useToast } from '@/hooks/use-toast';

export interface BitTabDefinition {
  value: string;
  label: string;
}

interface BiLayoutEditorProps {
  tabs: BitTabDefinition[];
  order: string[];
  hidden: string[];
  onChange: (next: { order: string[]; hidden: string[] }) => void;
  onSave: () => void;
  isSaving: boolean;
}

export function BiLayoutEditor({ tabs, order, hidden, onChange, onSave, isSaving }: BiLayoutEditorProps) {
  const { toast } = useToast();

  const ordered = useMemo(() => {
    const known = order.filter((v) => tabs.some((t) => t.value === v));
    const rest = tabs.filter((t) => !known.includes(t.value)).map((t) => t.value);
    return [...known, ...rest].map((v) => tabs.find((t) => t.value === v)!).filter(Boolean);
  }, [tabs, order]);

  const visibleCount = ordered.filter((t) => !hidden.includes(t.value)).length;

  const move = (index: number, delta: number) => {
    const target = index + delta;
    if (target < 0 || target >= ordered.length) return;
    const next = [...ordered.map((t) => t.value)];
    [next[index], next[target]] = [next[target], next[index]];
    onChange({ order: next, hidden });
  };

  const toggle = (value: string) => {
    const nextHidden = hidden.includes(value)
      ? hidden.filter((v) => v !== value)
      : [...hidden, value];
    if (!hidden.includes(value) && visibleCount <= 1) {
      toast({ title: 'Mantenha ao menos uma aba vis\u00edvel', variant: 'destructive' });
      return;
    }
    onChange({ order: ordered.map((t) => t.value), hidden: nextHidden });
  };

  return (
    <Card>
      <CardHeader className="pb-3">
        <CardTitle className="text-base">Layout do painel</CardTitle>
        <CardDescription>
          Escolha a ordem e quais abas aparecem. A prefer\u00eancia fica salva na sua conta.
        </CardDescription>
      </CardHeader>
      <CardContent className="space-y-3">
        {ordered.map((tab, index) => {
          const isHidden = hidden.includes(tab.value);
          return (
            <div
              key={tab.value}
              className="flex items-center justify-between gap-3 rounded-lg border p-2.5"
            >
              <div className="flex items-center gap-2 min-w-0">
                <Switch
                  id={"bi-tab-" + tab.value}
                  checked={!isHidden}
                  onCheckedChange={() => toggle(tab.value)}
                  aria-label={"Mostrar aba " + tab.label}
                />
                <Label htmlFor={"bi-tab-" + tab.value} className="truncate text-sm">
                  {tab.label}
                </Label>
                {isHidden ? (
                  <EyeOff className="h-3.5 w-3.5 text-muted-foreground" aria-hidden="true" />
                ) : (
                  <Eye className="h-3.5 w-3.5 text-muted-foreground" aria-hidden="true" />
                )}
              </div>
              <div className="flex items-center gap-1">
                <Button
                  type="button"
                  size="icon"
                  variant="ghost"
                  className="h-7 w-7"
                  disabled={index === 0}
                  onClick={() => move(index, -1)}
                  aria-label={"Mover " + tab.label + " para cima"}
                >
                  <ArrowUp className="h-4 w-4" />
                </Button>
                <Button
                  type="button"
                  size="icon"
                  variant="ghost"
                  className="h-7 w-7"
                  disabled={index === ordered.length - 1}
                  onClick={() => move(index, 1)}
                  aria-label={"Mover " + tab.label + " para baixo"}
                >
                  <ArrowDown className="h-4 w-4" />
                </Button>
              </div>
            </div>
          );
        })}
        <div className="flex flex-wrap gap-2 pt-1">
          <Button type="button" size="sm" onClick={onSave} disabled={isSaving}>
            {isSaving ? 'Salvando...' : 'Salvar layout'}
          </Button>
          <Button
            type="button"
            size="sm"
            variant="outline"
            onClick={() => onChange({ order: tabs.map((t) => t.value), hidden: [] })}
          >
            <RotateCcw className="mr-1 h-3.5 w-3.5" />
            Restaurar padr\u00e3o
          </Button>
        </div>
      </CardContent>
    </Card>
  );
}