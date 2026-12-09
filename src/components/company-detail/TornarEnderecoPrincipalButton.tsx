import { Loader2, Star } from 'lucide-react';
import { Button } from '@/components/ui/button';
import { podeTornarPrincipal } from '@/hooks/enderecoPrincipal.regras';
import { useTornarEnderecoPrincipal } from '@/hooks/useEnderecoPrincipal';
import type { CompanyAddress } from '@/hooks/useCompanyRelatedData';

export function TornarEnderecoPrincipalButton({ companyId, endereco }: { companyId: string; endereco: CompanyAddress }) {
  const tornar = useTornarEnderecoPrincipal(companyId);
  if (endereco.is_primary) return <span className="text-xs text-primary">Principal</span>;
  if (!podeTornarPrincipal(endereco)) return null;
  return (
    <Button size="sm" variant="ghost" className="ml-auto h-6 px-2 text-xs" disabled={tornar.isPending} onClick={() => tornar.mutate(endereco)}>
      {tornar.isPending ? <Loader2 className="mr-1 h-3 w-3 animate-spin" /> : <Star className="mr-1 h-3 w-3" />}Tornar principal
    </Button>
  );
}
