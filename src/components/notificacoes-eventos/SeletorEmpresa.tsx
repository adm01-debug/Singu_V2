import { useState } from 'react';
import { Input } from '@/components/ui/input';
import { Label } from '@/components/ui/label';
import { Select, SelectContent, SelectItem, SelectTrigger, SelectValue } from '@/components/ui/select';
import { useMinhasEmpresas } from '@/hooks/useConversaStatus';

interface SeletorEmpresaProps {
  valor: string | null;
  onChange: (empresaId: string | null) => void;
  disabled?: boolean;
}

/** Busca por nome + lista das empresas da carteira do usuário (até 50 por busca). */
export function SeletorEmpresa({ valor, onChange, disabled }: SeletorEmpresaProps) {
  const [busca, setBusca] = useState('');
  const empresas = useMinhasEmpresas(busca);
  const opcoes = empresas.data ?? [];

  return (
    <div className="space-y-2">
      <Label htmlFor="busca-empresa">Empresa</Label>
      <Input
        id="busca-empresa"
        placeholder="Buscar pelo nome"
        value={busca}
        disabled={disabled}
        onChange={(e) => setBusca(e.target.value)}
      />
      <Select value={valor ?? ''} onValueChange={(v) => onChange(v || null)} disabled={disabled}>
        <SelectTrigger aria-label="Empresa">
          <SelectValue placeholder={empresas.isLoading ? 'Carregando...' : 'Selecione a empresa'} />
        </SelectTrigger>
        <SelectContent>
          {opcoes.length === 0 && (
            <p className="px-2 py-1.5 text-sm text-muted-foreground">
              {empresas.error ? 'Erro ao carregar empresas.' : 'Nenhuma empresa encontrada.'}
            </p>
          )}
          {opcoes.map((e) => (
            <SelectItem key={e.id} value={e.id}>{e.nome}</SelectItem>
          ))}
        </SelectContent>
      </Select>
    </div>
  );
}
