import { Ban, ClipboardCheck, ShieldCheck } from 'lucide-react';
import { Badge } from '@/components/ui/badge';
import { Button } from '@/components/ui/button';
import { Skeleton } from '@/components/ui/skeleton';
import { Table, TableBody, TableCell, TableHead, TableHeader, TableRow } from '@/components/ui/table';
import type { ParceiroLinha } from '@/hooks/useAvaliacaoParceiros';

export type AcaoParceiro = 'avaliar' | 'homologar' | 'suspender';

interface ParceirosTabelaProps {
  linhas: ParceiroLinha[];
  carregando: boolean;
  onAcao: (acao: AcaoParceiro, parceiro: ParceiroLinha) => void;
}

const SITUACAO: Record<string, { label: string; variant: 'default' | 'secondary' | 'outline' | 'destructive' | 'success' | 'warning' }> = {
  VIGENTE: { label: 'Vigente', variant: 'success' },
  VENCENDO_EM_BREVE: { label: 'Vencendo em 30 dias', variant: 'warning' },
  VENCIDA: { label: 'Vencida', variant: 'destructive' },
  NUNCA_SOLICITADA: { label: 'Nunca solicitada', variant: 'outline' },
  pendente: { label: 'Pendente', variant: 'secondary' },
  em_analise: { label: 'Em análise', variant: 'secondary' },
  homologado: { label: 'Homologado', variant: 'success' },
  reprovado: { label: 'Reprovado', variant: 'destructive' },
  suspenso: { label: 'Suspenso', variant: 'destructive' },
};

function formatarData(valor: string | null): string {
  if (!valor) return '—';
  const data = new Date(`${valor.slice(0, 10)}T12:00:00`);
  return Number.isNaN(data.getTime()) ? '—' : data.toLocaleDateString('pt-BR');
}

function SituacaoBadge({ linha }: { linha: ParceiroLinha }) {
  const chave = linha.situacao ?? linha.ultimoStatus ?? '';
  const info = SITUACAO[chave];
  return <Badge variant={info?.variant ?? 'outline'}>{info?.label ?? 'Sem registro'}</Badge>;
}

export function ParceirosTabela({ linhas, carregando, onAcao }: ParceirosTabelaProps) {
  if (carregando) {
    return (
      <div className="space-y-2" aria-busy="true" aria-label="Carregando parceiros">
        {Array.from({ length: 6 }, (_, i) => (
          <Skeleton key={i} className="h-12 w-full" />
        ))}
      </div>
    );
  }

  return (
    <Table>
      <TableHeader>
        <TableRow>
          <TableHead>Parceiro</TableHead>
          <TableHead className="hidden md:table-cell">CNPJ</TableHead>
          <TableHead>Situação</TableHead>
          <TableHead className="hidden lg:table-cell">Validade</TableHead>
          <TableHead className="text-right">Ações</TableHead>
        </TableRow>
      </TableHeader>
      <TableBody>
        {linhas.map((linha) => (
          <TableRow key={linha.id}>
            <TableCell className="font-medium">
              {linha.nome}
              {linha.motivoReprovacao && (
                <p className="mt-0.5 line-clamp-1 text-xs font-normal text-muted-foreground" title={linha.motivoReprovacao}>
                  Motivo: {linha.motivoReprovacao}
                </p>
              )}
            </TableCell>
            <TableCell className="hidden md:table-cell">{linha.cnpj ?? '—'}</TableCell>
            <TableCell><SituacaoBadge linha={linha} /></TableCell>
            <TableCell className="hidden lg:table-cell">{formatarData(linha.validade)}</TableCell>
            <TableCell>
              <div className="flex flex-wrap justify-end gap-1.5">
                <Button size="sm" variant="outline" onClick={() => onAcao('avaliar', linha)}>
                  <ClipboardCheck className="mr-1.5 h-4 w-4" />
                  Avaliar
                </Button>
                <Button size="sm" variant="outline" onClick={() => onAcao('homologar', linha)}>
                  <ShieldCheck className="mr-1.5 h-4 w-4" />
                  Homologar
                </Button>
                <Button size="sm" variant="outline" className="text-destructive hover:text-destructive" onClick={() => onAcao('suspender', linha)}>
                  <Ban className="mr-1.5 h-4 w-4" />
                  Suspender
                </Button>
              </div>
            </TableCell>
          </TableRow>
        ))}
      </TableBody>
    </Table>
  );
}
