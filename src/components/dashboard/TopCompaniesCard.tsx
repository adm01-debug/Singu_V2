import { Building2, ArrowRight } from 'lucide-react';
import { Card, CardContent, CardHeader, CardTitle } from '@/components/ui/card';
import { Button } from '@/components/ui/button';
import { Badge } from '@/components/ui/badge';
import { EmptyState } from '@/components/ui/empty-state';
import { Link } from 'react-router-dom';
import { formatDistanceToNow } from 'date-fns';
import { ptBR } from 'date-fns/locale';
import { pluralize } from '@/lib/formatters';
import type { DashboardStats } from '@/hooks/useDashboardStats';

interface Props {
  companies: DashboardStats['topCompanies'];
  compact?: boolean;
}

/**
 * CORE-052: "Top empresas" do dashboard. O consolidado de auditoria listava
 * este card como nao implementado — a tela tinha ranking de contatos e nenhum
 * de empresas, apesar de a base de empresas ser a que mais cresce.
 */
export function TopCompaniesCard({ companies, compact = false }: Props) {
  return (
    <Card>
      <CardHeader className="flex flex-row items-center justify-between pb-3">
        <CardTitle className="flex items-center gap-2 text-sm font-bold">
          <div className="rounded-lg bg-primary/10 p-2">
            <Building2 className="h-4 w-4 text-primary" />
          </div>
          Top empresas
        </CardTitle>
        <Button asChild variant="ghost" size="sm" className="text-xs text-primary">
          <Link to="/empresas">
            Ver todas
            <ArrowRight className="ml-1 h-3 w-3" />
          </Link>
        </Button>
      </CardHeader>
      <CardContent>
        {companies.length === 0 ? (
          <EmptyState
            icon={Building2}
            title="Nenhuma empresa com contato ainda"
            description="O ranking aparece quando as empresas da base tiverem contatos vinculados."
          />
        ) : (
          <ul className="space-y-2">
            {companies.map((empresa, posicao) => (
              <li key={empresa.id}>
                <Link
                  to={`/empresas/${empresa.id}`}
                  className="flex items-center justify-between gap-3 rounded-xl border border-transparent p-2 transition-all hover:border-border/50 hover:bg-muted/50"
                >
                  <div className="flex min-w-0 items-center gap-3">
                    <span className="flex h-7 w-7 shrink-0 items-center justify-center rounded-full bg-primary/5 text-xs font-bold text-primary">
                      {posicao + 1}
                    </span>
                    <div className="min-w-0">
                      <p className="truncate text-sm font-semibold leading-tight">{empresa.name}</p>
                      <p className="mt-0.5 truncate text-[11px] text-muted-foreground">
                        {pluralize(empresa.contactCount, 'contato', 'contatos')}
                        {empresa.lastInteraction && !compact && (
                          <> · último contato {formatDistanceToNow(empresa.lastInteraction, { addSuffix: true, locale: ptBR })}</>
                        )}
                      </p>
                    </div>
                  </div>
                  <div className="flex shrink-0 items-center gap-2">
                    {empresa.averageScore > 0 && (
                      <Badge variant="outline" className="text-[10px]">
                        score {empresa.averageScore}
                      </Badge>
                    )}
                    <div className="text-right">
                      <div className="text-sm font-bold leading-none">{empresa.interactionCount}</div>
                      <div className="text-[10px] text-muted-foreground">
                        {empresa.interactionCount === 1 ? 'interação' : 'interações'}
                      </div>
                    </div>
                  </div>
                </Link>
              </li>
            ))}
          </ul>
        )}
      </CardContent>
    </Card>
  );
}
