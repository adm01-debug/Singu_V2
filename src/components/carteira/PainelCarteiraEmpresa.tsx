import { Briefcase } from 'lucide-react';
import { useCarteiraSelo } from '@/hooks/useCarteiraSelo';
import { SelosDaLinha } from '@/components/carteira/CarteiraSeloBadges';
import { ProtegerEmpresaButton } from '@/components/carteira/ProtegerEmpresaButton';

/**
 * Faixa da carteira na ficha da empresa: selos (situação e saída) e o botão de proteção.
 * Não aparece para quem não tem a empresa na carteira (nem é gestor/admin).
 */
export function PainelCarteiraEmpresa({ companyId }: { companyId: string }) {
  const { data: selo, isLoading, isError, refetch } = useCarteiraSelo(companyId);

  if (isLoading) {
    return <div role="status" className="h-10 animate-pulse rounded-xl bg-muted/50" aria-label="Carregando situação da carteira" />;
  }
  if (isError) {
    return (
      <div role="alert" className="flex items-center justify-between gap-2 rounded-xl border border-destructive/30 px-3 py-2 text-sm text-destructive">
        <span>Não foi possível carregar a situação da carteira.</span>
        <button type="button" className="underline" onClick={() => void refetch()}>Tentar novamente</button>
      </div>
    );
  }
  if (!selo) return null;

  return (
    <div className="flex flex-wrap items-center justify-between gap-2 rounded-xl border border-border/60 bg-card px-3 py-2">
      <div className="flex flex-wrap items-center gap-2">
        <Briefcase className="h-4 w-4 text-muted-foreground" aria-hidden="true" />
        <span className="text-sm font-medium">{selo.eh_sua ? 'Sua carteira' : 'Carteira'}</span>
        <SelosDaLinha selo={selo} />
      </div>
      <ProtegerEmpresaButton
        customerId={selo.customer_id}
        protegida={selo.protegida}
        podeProteger={selo.eh_sua && selo.situacao !== 'ATIVO'}
      />
    </div>
  );
}
