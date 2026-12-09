import { useState } from 'react';
import { Search, X } from 'lucide-react';
import { Input } from '@/components/ui/input';
import { Button } from '@/components/ui/button';
import { Label } from '@/components/ui/label';
import { Skeleton } from '@/components/ui/skeleton';
import { useBuscaMinhasEmpresas, type EmpresaResumo } from '@/hooks/useCicloCliente';

interface Props {
  selecionada: EmpresaResumo | null;
  onSelecionar: (empresa: EmpresaResumo | null) => void;
  disabled?: boolean;
  rotulo?: string;
}

/** Busca por nome entre as empresas da carteira do usuário (as RPCs só aceitam empresas do dono). */
export function EmpresaSeletor({ selecionada, onSelecionar, disabled, rotulo = 'Empresa' }: Props) {
  const [termo, setTermo] = useState('');
  const busca = useBuscaMinhasEmpresas(termo);

  if (selecionada) {
    return (
      <div className="space-y-1.5">
        <Label>{rotulo}</Label>
        <div className="flex items-center justify-between rounded-md border bg-muted/40 px-3 py-2 text-sm">
          <span className="truncate font-medium">{selecionada.nome_crm}</span>
          <Button
            type="button"
            variant="ghost"
            size="icon"
            className="h-6 w-6"
            disabled={disabled}
            aria-label="Trocar empresa"
            onClick={() => onSelecionar(null)}
          >
            <X className="h-4 w-4" />
          </Button>
        </div>
      </div>
    );
  }

  return (
    <div className="space-y-1.5">
      <Label htmlFor="busca-empresa">{rotulo}</Label>
      <div className="relative">
        <Search className="pointer-events-none absolute left-2.5 top-2.5 h-4 w-4 text-muted-foreground" />
        <Input
          id="busca-empresa"
          className="pl-8"
          placeholder="Digite ao menos 2 letras do nome"
          value={termo}
          disabled={disabled}
          onChange={(e) => setTermo(e.target.value)}
          autoComplete="off"
        />
      </div>
      {busca.isFetching && <Skeleton className="h-9 w-full" />}
      {busca.isError && (
        <p className="text-sm text-destructive">Não foi possível buscar as empresas. Tente novamente.</p>
      )}
      {!busca.isFetching && busca.data && busca.data.length === 0 && termo.trim().length >= 2 && (
        <p className="text-sm text-muted-foreground">Nenhuma empresa da sua carteira com esse nome.</p>
      )}
      {!busca.isFetching && busca.data && busca.data.length > 0 && (
        <ul className="max-h-48 overflow-y-auto rounded-md border bg-card text-sm">
          {busca.data.map((empresa) => (
            <li key={empresa.id}>
              <button
                type="button"
                className="w-full px-3 py-2 text-left hover:bg-muted focus-visible:bg-muted focus-visible:outline-none"
                onClick={() => {
                  onSelecionar(empresa);
                  setTermo('');
                }}
              >
                {empresa.nome_crm}
              </button>
            </li>
          ))}
        </ul>
      )}
    </div>
  );
}
