import { Badge } from '@/components/ui/badge';
import { cn } from '@/lib/utils';
import { useCarteiraSelo } from '@/hooks/useCarteiraSelo';
import { selosSituacao, seloSaida, type SeloTexto, type TomSelo } from '@/lib/carteiraTextos';
import type { CarteiraSelo } from '@/types/carteira';

const TOM_CLASSE: Record<TomSelo, string> = {
  neutro: 'border-border bg-muted text-muted-foreground',
  sucesso: 'border-success/30 bg-success/10 text-success',
  atencao: 'border-warning/30 bg-warning/10 text-warning',
  perigo: 'border-destructive/30 bg-destructive/10 text-destructive',
  info: 'border-info/30 bg-info/10 text-info',
};

function Selo({ selo, compacto }: { selo: SeloTexto; compacto: boolean }) {
  return (
    <Badge
      variant="outline"
      title={selo.dica}
      className={cn('font-medium whitespace-nowrap', compacto ? 'h-5 px-1.5 text-[10px]' : 'text-xs', TOM_CLASSE[selo.tom])}
    >
      {selo.texto}
    </Badge>
  );
}

/** Selos já carregados (lista "Minha carteira"). */
export function SelosDaLinha({ selo, compacto = false }: { selo: Omit<CarteiraSelo, 'company_id' | 'customer_id'>; compacto?: boolean }) {
  const saida = seloSaida(selo);
  return (
    <div className="flex flex-wrap items-center gap-1">
      {selosSituacao(selo).map((s) => <Selo key={s.texto} selo={s} compacto={compacto} />)}
      {saida && <Selo selo={saida} compacto={compacto} />}
    </div>
  );
}

/**
 * Selos da carteira de uma empresa (ou do contato, pela empresa dele): situação e contagem de saída.
 * Só aparece para quem tem a empresa na carteira (ou gestor/admin); para os demais não mostra nada.
 */
export function CarteiraSeloBadges({ companyId, compacto = false }: { companyId: string | null | undefined; compacto?: boolean }) {
  const { data: selo, isError } = useCarteiraSelo(companyId);
  if (!companyId || !selo) {
    return isError && !compacto
      ? <span className="text-xs text-muted-foreground">Situação da carteira indisponível</span>
      : null;
  }
  return <SelosDaLinha selo={selo} compacto={compacto} />;
}
