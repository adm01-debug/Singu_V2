import { Badge } from '@/components/ui/badge';
import { situacaoReceitaAtiva, textoSituacaoReceita } from '@/lib/situacaoReceita';

/** Só aparece quando há o que fazer: falta o CNPJ, ou a Receita não dá a empresa como ativa. */
export function SeloReceita({ cnpj, situacao, data }: { cnpj?: string | null; situacao?: string | null; data?: string | null }) {
  if (situacao && !situacaoReceitaAtiva(situacao)) return <Badge variant="destructive">{textoSituacaoReceita(situacao, data)}</Badge>;
  if (!cnpj?.trim()) return <Badge variant="outline">Falta o CNPJ</Badge>;
  return null;
}
