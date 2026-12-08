import React, { useState } from 'react';
import { cn } from '@/lib/utils';
import { Skeleton } from '@/components/ui/skeleton';

interface OptimizedImageProps extends React.ImgHTMLAttributes<HTMLImageElement> {
  fallbackSrc?: string;
  containerClassName?: string;
  /** Larguras (px) das variantes servidas em `srcSet`. */
  widths?: readonly number[];
  /** Dica de tamanho renderizado para o navegador escolher a variante. */
  sizes?: string;
}

export const LARGURAS_PADRAO = [48, 96, 192, 384, 768] as const;

const SUPABASE_PUBLICO = '/storage/v1/object/public/';
const SUPABASE_RENDER = '/storage/v1/render/image/public/';

/**
 * Gera a URL de uma variante redimensionada. Só objetos públicos do Supabase
 * Storage aceitam `render/image`; URLs externas devolvem `null` e a imagem é
 * servida no tamanho original.
 */
export function varianteResponsiva(src: string | undefined, largura: number): string | null {
  if (!src || !src.includes(SUPABASE_PUBLICO)) return null;
  const [base, query] = src.split('?');
  const parametros = new URLSearchParams(query ?? '');
  parametros.set('width', String(largura));
  parametros.set('quality', '75');
  parametros.set('resize', 'contain');
  return `${base.replace(SUPABASE_PUBLICO, SUPABASE_RENDER)}?${parametros.toString()}`;
}

export function construirSrcSet(src: string | undefined, widths: readonly number[] = LARGURAS_PADRAO): string | undefined {
  const variantes = widths
    .map((largura) => {
      const url = varianteResponsiva(src, largura);
      return url ? `${url} ${largura}w` : null;
    })
    .filter((item): item is string => Boolean(item));
  return variantes.length > 1 ? variantes.join(', ') : undefined;
}

/**
 * Componente de imagem otimizado com suporte a:
 * - `srcSet` responsivo (Supabase Storage Image Transformations)
 * - Lazy loading nativo
 * - Decoding assíncrono
 * - Placeholder de loading (Skeleton)
 * - Fallback para erros
 */
export function OptimizedImage({
  src,
  alt,
  className,
  containerClassName,
  fallbackSrc = '/placeholder.svg',
  widths = LARGURAS_PADRAO,
  sizes = '100vw',
  ...props
}: OptimizedImageProps) {
  const [isLoading, setIsLoading] = useState(true);
  const [error, setError] = useState(false);

  return (
    <div className={cn('relative overflow-hidden', containerClassName)}>
      {isLoading && <Skeleton className="absolute inset-0 z-10" />}
      
      <img
        src={error ? fallbackSrc : src}
        srcSet={error ? undefined : construirSrcSet(src, widths)}
        sizes={error ? undefined : sizes}
        alt={alt}
        className={cn(
          'transition-opacity duration-300',
          isLoading ? 'opacity-0' : 'opacity-100',
          className
        )}
        onLoad={() => setIsLoading(false)}
        onError={() => {
          setError(true);
          setIsLoading(false);
        }}
        loading="lazy"
        decoding="async"
        {...props}
      />
    </div>
  );
}