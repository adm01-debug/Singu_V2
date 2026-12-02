import { useContactProposals, type StatusProposta } from '@/hooks/useContactProposals';
import { ExternalDataCard } from '@/components/ui/external-data-card';
import { Card, CardContent, CardHeader, CardTitle } from '@/components/ui/card';
import { Badge } from '@/components/ui/badge';
import { FileText } from 'lucide-react';
import { format } from 'date-fns';
import { NovaPropostaForm } from './NovaPropostaForm';
import { ProposalActions } from './ProposalActions';

interface Props { contactId: string; companyId?: string; }

const statusConfig: Record<StatusProposta, { label: string; className: string }> = {
  rascunho: { label: 'Rascunho', className: 'bg-muted text-muted-foreground' },
  enviada: { label: 'Enviada', className: 'bg-primary/10 text-primary' },
  visualizada: { label: 'Visualizada', className: 'bg-warning/10 text-warning' },
  aceita: { label: 'Aceita', className: 'bg-success/10 text-success' },
  rejeitada: { label: 'Rejeitada', className: 'bg-destructive/10 text-destructive' },
  expirada: { label: 'Expirada', className: 'bg-muted text-muted-foreground' },
};

const formatarValor = (valor: number) =>
  `R$ ${valor.toLocaleString('pt-BR', { minimumFractionDigits: 2 })}`;

export function ProposalsCard({ contactId, companyId }: Props) {
  const { data: proposals, isLoading, error, refetch } = useContactProposals(contactId);

  return (
    // Um único filho do grid da aba: o formulário fica FORA do ExternalDataCard, que não
    // renderiza children nos estados de carregando, erro, circuito aberto e vazio.
    <div className="space-y-2">
      {companyId && <NovaPropostaForm companyId={companyId} contactId={contactId} />}
      <ExternalDataCard title="Propostas" icon={<FileText className="h-4 w-4" />} isLoading={isLoading} error={error} onRetry={refetch} hasData={!!proposals?.length} emptyMessage="Nenhuma proposta vinculada">
        <Card>
          <CardHeader className="pb-2">
            <CardTitle className="flex items-center justify-between text-sm font-medium">
              <span className="flex items-center gap-2"><FileText className="h-4 w-4" /> Propostas</span>
              <Badge variant="outline" className="text-[10px]">{proposals?.length}</Badge>
            </CardTitle>
          </CardHeader>
          <CardContent>
            <div className="space-y-2 max-h-60 overflow-y-auto">
              {proposals?.map(p => {
                const cfg = statusConfig[p.status ?? 'rascunho'] ?? statusConfig.rascunho;
                const valor = p.valor_final ?? p.valor_total;
                return (
                  <div key={p.id} className="flex items-center justify-between p-2 rounded-md border border-border/50 hover:bg-muted/30 transition-colors">
                    <div className="min-w-0 flex-1">
                      <p className="text-xs font-medium truncate">{p.titulo}</p>
                      <div className="flex items-center gap-2 mt-0.5">
                        {valor != null && <span className="text-[10px] text-muted-foreground">{formatarValor(valor)}</span>}
                        <span className="text-[10px] text-muted-foreground">{format(new Date(p.created_at), 'dd/MM/yy')}</span>
                      </div>
                    </div>
                    <div className="flex items-center gap-2 ml-2 shrink-0">
                      <ProposalActions proposal={p} />
                      <Badge className={`text-[9px] ${cfg.className}`}>{cfg.label}</Badge>
                    </div>
                  </div>
                );
              })}
            </div>
          </CardContent>
        </Card>
      </ExternalDataCard>
    </div>
  );
}
