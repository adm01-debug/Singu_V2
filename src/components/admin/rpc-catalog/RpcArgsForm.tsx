import { Input } from '@/components/ui/input';
import { Label } from '@/components/ui/label';
import { Select, SelectContent, SelectItem, SelectTrigger, SelectValue } from '@/components/ui/select';
import type { RpcArgumento } from '@/hooks/useRpcCatalog';

interface Props {
  argumentos: RpcArgumento[];
  valores: Record<string, string>;
  onChange: (nome: string, valor: string) => void;
  disabled?: boolean;
}

function placeholderPara(tipo: string): string {
  const t = tipo.toLowerCase();
  if (t === 'uuid') return '00000000-0000-0000-0000-000000000000';
  if (t === 'date') return 'AAAA-MM-DD';
  if (t.startsWith('timestamp')) return 'AAAA-MM-DDTHH:MM:SSZ';
  if (t === 'json' || t === 'jsonb') return '{"chave": "valor"}';
  if (t.endsWith('[]')) return '["a", "b"]';
  return tipo;
}

export function RpcArgsForm({ argumentos, valores, onChange, disabled }: Props) {
  if (argumentos.length === 0) {
    return <p className="text-sm text-muted-foreground">Esta função não recebe parâmetros.</p>;
  }

  return (
    <div className="grid gap-3 sm:grid-cols-2">
      {argumentos.map((arg) => (
        <div key={arg.nome} className="space-y-1.5">
          <Label htmlFor={`arg-${arg.nome}`} className="text-xs font-mono">
            {arg.nome}
            <span className="ml-1 text-muted-foreground">({arg.tipo})</span>
            {!arg.tem_default && <span className="ml-1 text-destructive">*</span>}
          </Label>

          {arg.tipo.toLowerCase() === 'boolean' ? (
            <Select
              value={valores[arg.nome] ?? ''}
              onValueChange={(v) => onChange(arg.nome, v)}
              disabled={disabled}
            >
              <SelectTrigger id={`arg-${arg.nome}`} className="h-9">
                <SelectValue placeholder={arg.tem_default ? 'usar padrão' : 'escolha'} />
              </SelectTrigger>
              <SelectContent>
                <SelectItem value="true">true</SelectItem>
                <SelectItem value="false">false</SelectItem>
              </SelectContent>
            </Select>
          ) : (
            <Input
              id={`arg-${arg.nome}`}
              className="h-9 font-mono text-xs"
              value={valores[arg.nome] ?? ''}
              placeholder={arg.tem_default ? `padrão do banco · ${placeholderPara(arg.tipo)}` : placeholderPara(arg.tipo)}
              onChange={(e) => onChange(arg.nome, e.target.value)}
              disabled={disabled}
            />
          )}
        </div>
      ))}
    </div>
  );
}
