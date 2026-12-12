import { useState, type KeyboardEvent } from 'react';
import { X } from 'lucide-react';
import { Badge } from '@/components/ui/badge';
import { Button } from '@/components/ui/button';
import { Input } from '@/components/ui/input';
import { Label } from '@/components/ui/label';

interface Props {
  rotulo: string;
  itens: string[];
  onMudar: (itens: string[]) => void;
  exemplo?: string;
  descricao?: string;
}

/**
 * Entrada de lista de textos para as colunas `text[]` do motor de relacionamento
 * (palavras frequentes, gatilhos, aberturas de conversa, sugestões de melhoria).
 * Enter ou o botão adiciona; o X remove. Não aceita item vazio nem repetido.
 */
export function ListaDeTextos({ rotulo, itens, onMudar, exemplo, descricao }: Props) {
  const [rascunho, setRascunho] = useState('');

  const adicionar = () => {
    const valor = rascunho.trim();
    if (!valor || itens.includes(valor)) return;
    onMudar([...itens, valor]);
    setRascunho('');
  };

  const aoTeclar = (evento: KeyboardEvent<HTMLInputElement>) => {
    if (evento.key !== 'Enter') return;
    evento.preventDefault();
    adicionar();
  };

  return (
    <div className="space-y-1.5">
      <Label className="text-xs">{rotulo}</Label>
      {descricao && <p className="text-[11px] text-muted-foreground">{descricao}</p>}
      <div className="flex gap-2">
        <Input
          value={rascunho}
          placeholder={exemplo}
          onChange={(e) => setRascunho(e.target.value)}
          onKeyDown={aoTeclar}
          className="h-8 text-xs"
          aria-label={rotulo}
        />
        <Button type="button" variant="outline" size="sm" className="h-8" onClick={adicionar} disabled={!rascunho.trim()}>
          Adicionar
        </Button>
      </div>
      {itens.length > 0 && (
        <div className="flex flex-wrap gap-1 pt-1">
          {itens.map((item) => (
            <Badge key={item} variant="secondary" className="gap-1 text-[10px]">
              {item}
              <button
                type="button"
                aria-label={`Remover ${item}`}
                onClick={() => onMudar(itens.filter((i) => i !== item))}
                className="rounded-full hover:text-destructive"
              >
                <X className="h-3 w-3" />
              </button>
            </Badge>
          ))}
        </div>
      )}
    </div>
  );
}
