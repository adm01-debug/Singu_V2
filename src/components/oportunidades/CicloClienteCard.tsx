import { useState } from 'react';
import { Badge } from '@/components/ui/badge';
import { Card, CardContent } from '@/components/ui/card';
import { Skeleton } from '@/components/ui/skeleton';
import { Button } from '@/components/ui/button';
import { EmpresaSeletor } from '@/components/oportunidades/EmpresaSeletor';
import {
  AvancarLeadCard,
  ReativarEmpresaCard,
  RegistrarCompraCard,
} from '@/components/oportunidades/AcoesCicloCliente';
import { useEmpresaCiclo, type EmpresaResumo } from '@/hooks/useCicloCliente';
import { ROTULO_STATUS_LEAD, ehStatusLead } from '@/hooks/oportunidadesRegras';

function rotuloLead(status: string | null): string {
  if (!status) return 'Sem status';
  if (ehStatusLead(status)) return ROTULO_STATUS_LEAD[status];
  return status === 'reativado' ? 'Reativado' : status;
}

/** Ações sobre o ciclo de vida do cliente: lead, reativação e compras. */
export function CicloClienteCard() {
  const [empresa, setEmpresa] = useState<EmpresaResumo | null>(null);
  const ciclo = useEmpresaCiclo(empresa?.id ?? null);

  return (
    <div className="space-y-4">
      <Card>
        <CardContent className="space-y-3 pt-6">
          <EmpresaSeletor selecionada={empresa} onSelecionar={setEmpresa} />
          {empresa && ciclo.isLoading && <Skeleton className="h-8 w-48" />}
          {empresa && ciclo.isError && (
            <div className="flex items-center gap-3">
              <p className="text-sm text-destructive">Não foi possível carregar os dados da empresa.</p>
              <Button variant="outline" size="sm" onClick={() => void ciclo.refetch()}>
                Tentar novamente
              </Button>
            </div>
          )}
          {ciclo.data && (
            <p className="text-sm text-muted-foreground">
              Status atual: <Badge variant="secondary">{rotuloLead(ciclo.data.lead_status)}</Badge>
            </p>
          )}
          {!empresa && (
            <p className="text-sm text-muted-foreground">
              Escolha uma empresa da sua carteira para avançar o lead, marcar reativação ou registrar uma compra.
            </p>
          )}
        </CardContent>
      </Card>
      {ciclo.data && (
        <div className="grid gap-4 lg:grid-cols-3">
          <AvancarLeadCard key={`lead-${ciclo.data.id}-${ciclo.data.lead_status}`} empresa={ciclo.data} />
          <ReativarEmpresaCard key={`reat-${ciclo.data.id}-${ciclo.data.lead_status}`} empresa={ciclo.data} />
          <RegistrarCompraCard key={`compra-${ciclo.data.id}`} empresa={ciclo.data} />
        </div>
      )}
    </div>
  );
}
