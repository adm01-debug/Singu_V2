import { useState } from 'react';
import { Input } from '@/components/ui/input';
import { Label } from '@/components/ui/label';
import { Select, SelectContent, SelectItem, SelectTrigger, SelectValue } from '@/components/ui/select';
import { useEmpresasDoUsuario, type EmpresaOpcao } from '@/hooks/useCadenciasAutomacoes';

interface SeletorEmpresaProps {
  id: string;
  value: string;
  onChange: (empresaId: string) => void;
  disabled?: boolean;
}

/** Busca e seleciona uma empresa da carteira do usuário. */
export function SeletorEmpresa({ id, value, onChange, disabled }: SeletorEmpresaProps) {
  const [termo, setTermo] = useState('');
  const [escolhida, setEscolhida] = useState<EmpresaOpcao | null>(null);
  const { data = [], isLoading, isError } = useEmpresasDoUsuario(termo);

  const opcoes = escolhida && !data.some((e) => e.id === escolhida.id) ? [escolhida, ...data] : data;

  return (
    <div className="space-y-2">
      <Label htmlFor={`${id}-busca`}>Empresa</Label>
      <Input
        id={`${id}-busca`}
        value={termo}
        onChange={(e) => setTermo(e.target.value)}
        placeholder="Buscar empresa pelo nome..."
        disabled={disabled}
      />
      <Select
        value={value}
        onValueChange={(v) => {
          setEscolhida(opcoes.find((e) => e.id === v) ?? null);
          onChange(v);
        }}
        disabled={disabled || isLoading}
      >
        <SelectTrigger id={id} aria-label="Empresa">
          <SelectValue placeholder={isLoading ? 'Carregando empresas...' : 'Selecione a empresa'} />
        </SelectTrigger>
        <SelectContent>
          {opcoes.map((e) => (
            <SelectItem key={e.id} value={e.id}>{e.nome}</SelectItem>
          ))}
        </SelectContent>
      </Select>
      {isError && <p className="text-xs text-destructive">Não foi possível carregar as empresas.</p>}
      {!isLoading && !isError && opcoes.length === 0 && (
        <p className="text-xs text-muted-foreground">Nenhuma empresa da sua carteira encontrada.</p>
      )}
    </div>
  );
}
