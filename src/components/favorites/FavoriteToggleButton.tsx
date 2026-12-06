import { Star } from 'lucide-react';
import { toast } from 'sonner';
import { Button } from '@/components/ui/button';
import { cn } from '@/lib/utils';
import { useFavoriteEntities, type FavoriteEntityType } from '@/hooks/useFavoriteEntities';

/**
 * PD-2.2: alterna o favorito de uma empresa/contato. O favorito aparece no
 * mega menu do menu lateral (SidebarQuickAccess) na próxima renderização.
 */
export function FavoriteToggleButton({
  entityType,
  entityId,
  entityLabel,
  compact = false,
  className,
}: {
  entityType: FavoriteEntityType;
  entityId: string;
  entityLabel?: string;
  compact?: boolean;
  className?: string;
}) {
  const { isFavorite, toggle, isToggling } = useFavoriteEntities(entityType, { enabled: Boolean(entityId) });
  const favorited = isFavorite(entityId);

  return (
    <Button
      type="button"
      variant="outline"
      size={compact ? 'icon' : 'sm'}
      disabled={isToggling}
      aria-pressed={favorited}
      aria-label={favorited ? `Remover ${entityLabel ?? 'registro'} dos favoritos` : `Favoritar ${entityLabel ?? 'registro'}`}
      title={favorited ? 'Remover dos favoritos' : 'Favoritar (aparece no menu lateral)'}
      className={cn('gap-1.5', compact && 'h-9 w-9', className)}
      onClick={() =>
        toggle(entityId, {
          onSuccess: ({ added }) =>
            toast.success(added ? 'Adicionado aos favoritos do menu lateral' : 'Removido dos favoritos'),
          onError: () => toast.error('Não foi possível atualizar os favoritos'),
        })
      }
    >
      <Star className={cn('h-4 w-4', favorited && 'fill-warning text-warning')} />
      {!compact && <span className="hidden sm:inline">{favorited ? 'Favorito' : 'Favoritar'}</span>}
    </Button>
  );
}