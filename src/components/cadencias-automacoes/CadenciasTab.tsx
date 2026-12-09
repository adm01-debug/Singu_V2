import { useState } from 'react';
import { Plus, UserPlus } from 'lucide-react';
import { Badge } from '@/components/ui/badge';
import { Button } from '@/components/ui/button';
import { Card, CardContent, CardHeader, CardTitle } from '@/components/ui/card';
import { Skeleton } from '@/components/ui/skeleton';
import {
  useCadencias,
  useInscricoes,
  useNomesEmpresas,
  type CadenciaLinha,
} from '@/hooks/useCadenciasAutomacoes';
import { rotuloCanal, STATUS_INSCRICAO } from '@/hooks/cadenciasAutomacoesRegras';
import { CadenciaFormDialog } from './CadenciaFormDialog';
import { InscreverCadenciaDialog } from './InscreverCadenciaDialog';

function formatarData(iso: string | null): string {
  return iso ? new Date(iso).toLocaleDateString('pt-BR') : '—';
}

export function CadenciasTab() {
  const [criando, setCriando] = useState(false);
  const [inscrevendo, setInscrevendo] = useState<CadenciaLinha | null>(null);
  const cadencias = useCadencias();
  const inscricoes = useInscricoes();
  const nomes = useNomesEmpresas((inscricoes.data ?? []).flatMap((i) => (i.company_id ? [i.company_id] : [])));

  const nomeCadencia = (id: string | null) => cadencias.data?.find((c) => c.id === id)?.name ?? 'Cadência removida';

  return (
    <div className="space-y-6">
      <div className="flex items-center justify-between gap-2">
        <p className="text-sm text-muted-foreground">
          Modelos de sequência de contato e as empresas inscritas em cada um.
        </p>
        <Button onClick={() => setCriando(true)}>
          <Plus className="mr-1 h-4 w-4" /> Nova cadência
        </Button>
      </div>

      {cadencias.isLoading && <Skeleton className="h-32 w-full" />}
      {cadencias.isError && (
        <p className="text-sm text-destructive">Não foi possível carregar as cadências. Tente novamente.</p>
      )}
      {cadencias.data && cadencias.data.length === 0 && (
        <Card>
          <CardContent className="p-6 text-center text-sm text-muted-foreground">
            Nenhuma cadência criada ainda. Crie a primeira para inscrever empresas.
          </CardContent>
        </Card>
      )}

      <div className="grid gap-4 md:grid-cols-2">
        {(cadencias.data ?? []).map((c) => (
          <Card key={c.id}>
            <CardHeader className="pb-2">
              <div className="flex items-start justify-between gap-2">
                <CardTitle className="text-base">{c.name}</CardTitle>
                <Badge variant={c.is_active === false ? 'secondary' : 'default'}>
                  {c.is_active === false ? 'Inativa' : 'Ativa'}
                </Badge>
              </div>
              {c.description && <p className="text-xs text-muted-foreground">{c.description}</p>}
            </CardHeader>
            <CardContent className="space-y-3">
              {c.target_segment && <Badge variant="outline">{c.target_segment}</Badge>}
              <ol className="space-y-1 text-sm">
                {c.passos.map((p) => (
                  <li key={p.order} className="flex gap-2">
                    <span className="text-muted-foreground">{p.order}.</span>
                    <span>
                      {rotuloCanal(p.channel)}: {p.title}
                      <span className="text-muted-foreground"> · espera {p.delay_days} {p.delay_days === 1 ? 'dia' : 'dias'}</span>
                    </span>
                  </li>
                ))}
              </ol>
              <Button
                size="sm"
                variant="outline"
                disabled={c.is_active === false}
                onClick={() => setInscrevendo(c)}
              >
                <UserPlus className="mr-1 h-4 w-4" /> Inscrever empresa
              </Button>
            </CardContent>
          </Card>
        ))}
      </div>

      <Card>
        <CardHeader>
          <CardTitle className="text-base">Minhas inscrições</CardTitle>
        </CardHeader>
        <CardContent>
          {inscricoes.isLoading && <Skeleton className="h-16 w-full" />}
          {inscricoes.isError && <p className="text-sm text-destructive">Não foi possível carregar as inscrições.</p>}
          {inscricoes.data && inscricoes.data.length === 0 && (
            <p className="text-sm text-muted-foreground">Você ainda não inscreveu nenhuma empresa em cadências.</p>
          )}
          <ul className="divide-y">
            {(inscricoes.data ?? []).map((i) => (
              <li key={i.id} className="flex flex-wrap items-center justify-between gap-2 py-2 text-sm">
                <div>
                  <p className="font-medium">{(i.company_id && nomes.data?.[i.company_id]) || 'Empresa'}</p>
                  <p className="text-xs text-muted-foreground">
                    {nomeCadencia(i.cadence_id)} · etapa {i.current_step ?? 1} · próxima ação {formatarData(i.next_action_at)}
                  </p>
                </div>
                <Badge variant={i.status === 'active' ? 'default' : 'secondary'}>
                  {STATUS_INSCRICAO[i.status ?? ''] ?? i.status ?? '—'}
                </Badge>
              </li>
            ))}
          </ul>
        </CardContent>
      </Card>

      <CadenciaFormDialog open={criando} onOpenChange={setCriando} />
      <InscreverCadenciaDialog
        cadencia={inscrevendo}
        inscricoes={inscricoes.data ?? []}
        onOpenChange={(aberto) => !aberto && setInscrevendo(null)}
      />
    </div>
  );
}
