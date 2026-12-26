import type { ReactNode } from 'react';
import { Label } from '@/components/ui/label';
import { Select, SelectContent, SelectItem, SelectTrigger, SelectValue } from '@/components/ui/select';
import { BRAZILIAN_STATES } from '@/lib/brazilianStates';
import { NAO_INFORMADO } from './personalProfile';

export function Campo({ id, rotulo, children }: { id: string; rotulo: string; children: ReactNode }) {
  return (
    <div className="space-y-1">
      <Label htmlFor={id} className="text-xs">{rotulo}</Label>
      {children}
    </div>
  );
}

export function SelectOpcional({ id, valor, onChange, opcoes }: {
  id: string;
  valor: string;
  onChange: (valor: string) => void;
  opcoes: ReadonlyArray<{ valor: string; rotulo: string }>;
}) {
  return (
    <Select value={valor || NAO_INFORMADO} onValueChange={(v) => onChange(v === NAO_INFORMADO ? '' : v)}>
      <SelectTrigger id={id} className="h-8"><SelectValue /></SelectTrigger>
      <SelectContent>
        <SelectItem value={NAO_INFORMADO}>Não informado</SelectItem>
        {opcoes.map((o) => <SelectItem key={o.valor} value={o.valor}>{o.rotulo}</SelectItem>)}
      </SelectContent>
    </Select>
  );
}

export const OPCOES_UF = BRAZILIAN_STATES.map(({ uf }) => ({ valor: uf as string, rotulo: uf as string }));

export function Linha({ rotulo, valor }: { rotulo: string; valor: string | null | undefined }) {
  if (!valor) return null;
  return (
    <div className="flex items-start justify-between gap-3 text-xs">
      <dt className="text-muted-foreground shrink-0">{rotulo}</dt>
      <dd className="text-foreground text-right break-words min-w-0">{valor}</dd>
    </div>
  );
}
