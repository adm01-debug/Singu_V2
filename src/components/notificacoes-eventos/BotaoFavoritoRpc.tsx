import { Loader2, Star } from 'lucide-react';
import { Button } from '@/components/ui/button';
import { useFavoritoRpc } from '@/hooks/useFavoritoRpc';
import type { TipoFavorito } from '@/hooks/notificacoesEventosRegras';
import { cn } from '@/lib/utils';

interface BotaoFavoritoRpcProps {
  tipo: TipoFavorito;
  entidadeId: string;
  className?: string;
}

/**
 * Estrela de favorito (RPC toggle_favorite). Encaixável nos cards/cabeçalhos de
 * empresa e contato. Compartilha o cache de favoritos com a sidebar.
 */
export function BotaoFavoritoRpc({ tipo, entidadeId, className }: BotaoFavoritoRpcProps) {
  const { favorito, carregando, alternando, alternar } = useFavoritoRpc(tipo, entidadeId);
  const rotulo = favorito ? 'Remover dos favoritos' : 'Adicionar aos favoritos';
  return (
    <Button
      type="button"
      size="icon"
      variant="ghost"
      className={className}
      disabled={carregando || alternando}
      aria-pressed={favorito}
      aria-label={rotulo}
      title={rotulo}
      onClick={() => alternar()}
    >
      {alternando ? (
        <Loader2 className="h-4 w-4 animate-spin" />
      ) : (
        <Star className={cn('h-4 w-4', favorito ? 'fill-warning text-warning' : 'text-muted-foreground')} />
      )}
    </Button>
  );
}
