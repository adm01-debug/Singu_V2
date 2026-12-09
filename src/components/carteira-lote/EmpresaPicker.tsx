import { useState } from 'react';
import { Check, Search, X } from 'lucide-react';
import { Button } from '@/components/ui/button';
import { Input } from '@/components/ui/input';
import { Label } from '@/components/ui/label';
import { Skeleton } from '@/components/ui/skeleton';
import { useDebounce } from '@/hooks/useDebounce';
import { useBuscarEmpresas, type EmpresaLite } from '@/hooks/useCarteiraLote';
import type { TipoCooperativa } from '@/hooks/carteiraLoteRegras';

interface Props {
  rotulo: string;
  valor: EmpresaLite | null;
  onChange: (empresa: EmpresaLite | null) => void;
  /** Padrão: só empresas do usuário (as RPCs de escrita exigem ser o dono). */
  apenasMinhas?: boolean;
  tipoCooperativa?: TipoCooperativa;
  /** Empresas que não podem ser escolhidas (ex.: a própria empresa na hierarquia). */
  excluirIds?: readonly string[];
  disabled?: boolean;
}

/** Busca por nome ou CNPJ e escolha de UMA empresa. */
export function EmpresaPicker({ rotulo, valor, onChange, apenasMinhas = true, tipoCooperativa, excluirIds = [], disabled }: Props) {
  const [busca, setBusca] = useState('');
  const buscaAtiva = useDebounce(busca, 350);
  const { data = [], isLoading, isError } = useBuscarEmpresas({
    busca: buscaAtiva,
    apenasMinhas,
    tipoCooperativa,
    limite: 8,
    minimoCaracteres: 2,
  });
  const resultados = data.filter((e) => !excluirIds.includes(e.id));

  if (valor) {
    return (
      <div className="space-y-1.5">
        <Label>{rotulo}</Label>
        <div className="flex items-center justify-between gap-2 rounded-md border bg-muted/40 px-3 py-2 text-sm">
          <span className="flex min-w-0 items-center gap-2">
            <Check className="h-4 w-4 shrink-0 text-primary" />
            <span className="truncate font-medium">{valor.nome_crm}</span>
            {valor.cnpj && <span className="shrink-0 text-xs text-muted-foreground">{valor.cnpj}</span>}
          </span>
          <Button type="button" size="icon" variant="ghost" className="h-6 w-6" disabled={disabled}
            aria-label={`Remover ${valor.nome_crm}`} onClick={() => onChange(null)}>
            <X className="h-3.5 w-3.5" />
          </Button>
        </div>
      </div>
    );
  }

  return (
    <div className="space-y-1.5">
      <Label>{rotulo}</Label>
      <div className="relative">
        <Search className="absolute left-2.5 top-2.5 h-4 w-4 text-muted-foreground" />
        <Input className="pl-8" placeholder="Digite 2 letras do nome ou do CNPJ" value={busca}
          disabled={disabled} onChange={(e) => setBusca(e.target.value)} />
      </div>
      {buscaAtiva.trim().length >= 2 && (
        <div className="rounded-md border">
          {isLoading && <Skeleton className="m-2 h-8" />}
          {isError && <p className="p-2 text-sm text-destructive">Erro ao buscar empresas.</p>}
          {!isLoading && !isError && resultados.length === 0 && (
            <p className="p-2 text-sm text-muted-foreground">Nenhuma empresa encontrada.</p>
          )}
          {resultados.map((e) => (
            <button key={e.id} type="button" disabled={disabled}
              className="flex w-full items-center justify-between gap-2 px-3 py-2 text-left text-sm hover:bg-muted"
              onClick={() => { onChange(e); setBusca(''); }}>
              <span className="truncate">{e.nome_crm}</span>
              <span className="shrink-0 text-xs text-muted-foreground">{e.cnpj ?? 'sem CNPJ'}</span>
            </button>
          ))}
        </div>
      )}
    </div>
  );
}
