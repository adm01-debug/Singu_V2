import { Check, Loader2, Search } from 'lucide-react';
import { Button } from '@/components/ui/button';
import { Input } from '@/components/ui/input';
import { Label } from '@/components/ui/label';
import { BUSCA_MIN_CARACTERES } from '@/hooks/recalculos.regras';
import type { OpcaoBusca } from '@/hooks/useRecalculos';

interface Props {
  id: string;
  rotulo: string;
  placeholder: string;
  termo: string;
  onTermo: (termo: string) => void;
  opcoes: OpcaoBusca[];
  carregando: boolean;
  erro: boolean;
  selecionado: OpcaoBusca | null;
  onEscolher: (opcao: OpcaoBusca | null) => void;
}

/** Busca por nome com lista de resultados; devolve a opção escolhida. */
export function SeletorBusca({ id, rotulo, placeholder, termo, onTermo, opcoes, carregando, erro, selecionado, onEscolher }: Props) {
  const buscou = termo.trim().length >= BUSCA_MIN_CARACTERES;

  return (
    <div className="space-y-2">
      <Label htmlFor={id}>{rotulo}</Label>
      <div className="relative max-w-md">
        <Search className="absolute left-2 top-2.5 h-4 w-4 text-muted-foreground" />
        <Input
          id={id} className="pl-8" placeholder={placeholder} value={termo}
          onChange={(e) => { onTermo(e.target.value); if (selecionado) onEscolher(null); }}
        />
        {carregando && <Loader2 className="absolute right-2 top-2.5 h-4 w-4 animate-spin text-muted-foreground" />}
      </div>
      {selecionado && (
        <p className="flex items-center gap-1 text-sm text-primary"><Check className="h-4 w-4" /> {selecionado.rotulo}</p>
      )}
      {!selecionado && buscou && !carregando && erro && <p className="text-xs text-destructive">Não foi possível buscar agora.</p>}
      {!selecionado && buscou && !carregando && !erro && opcoes.length === 0 && (
        <p className="text-xs text-muted-foreground">Nada encontrado na sua carteira com esse nome.</p>
      )}
      {!selecionado && opcoes.length > 0 && (
        <ul className="max-w-md divide-y rounded-md border">
          {opcoes.map((o) => (
            <li key={o.id}>
              <Button variant="ghost" className="h-auto w-full justify-start rounded-none px-3 py-2 text-left font-normal" onClick={() => { onEscolher(o); }}>
                {o.rotulo}
              </Button>
            </li>
          ))}
        </ul>
      )}
    </div>
  );
}
