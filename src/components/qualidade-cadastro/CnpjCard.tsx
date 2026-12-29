import { useQuery } from '@tanstack/react-query';
import { Link } from 'react-router-dom';
import { Button } from '@/components/ui/button';
import { Card, CardContent, CardDescription, CardHeader, CardTitle } from '@/components/ui/card';
import { Skeleton } from '@/components/ui/skeleton';
import { supabase } from '@/integrations/supabase/client';
import { useAuth } from '@/hooks/useAuth';

/** Classes de vw_empresas_sem_cnpj (migration 20261231210500) e o que fazer com cada uma. */
const CLASSES: Record<string, { rotulo: string; acao: string }> = {
  cliente: { rotulo: 'Cliente com nome', acao: 'Pesquisar o CNPJ pelo nome e pela cidade.' },
  agencia_de_cooperativa: { rotulo: 'Agência de cooperativa', acao: 'Pode não ter CNPJ próprio; confirmar na lista do Banco Central.' },
  mesmo_nome_com_cnpj: { rotulo: 'Mesmo nome de outra que tem CNPJ', acao: 'Se a cidade também bate, está na fila de revisão; senão, conferir se é filial.' },
  fornecedor_ou_transportadora: { rotulo: 'Fornecedor ou transportadora', acao: 'Pedir o CNPJ ao parceiro; sem ele não há compra nem pagamento.' },
  cooperativa: { rotulo: 'Cooperativa', acao: 'Buscar o CNPJ na lista do Banco Central.' },
  so_raiz: { rotulo: 'Só os 8 primeiros dígitos', acao: 'Completar com a filial certa.' },
  cnpj_incompleto: { rotulo: 'CNPJ incompleto', acao: 'Corrigir o número.' },
  sem_nome: { rotulo: 'Sem nome de verdade', acao: 'Identificar pelos contatos ou pelas conversas.' },
};

export function CnpjCard() {
  const { user } = useAuth();
  const { data, isLoading, isError, refetch } = useQuery({
    queryKey: ['qualidade-cadastro', 'cnpj', user?.id],
    enabled: !!user,
    staleTime: 5 * 60_000,
    retry: false,
    queryFn: async () => {
      const { data: linhas, error } = await supabase.rpc('empresas_cnpj_resumo');
      if (error) throw error;
      return linhas ?? [];
    },
  });
  const repetidos = data?.find((l) => l.grupo === 'cnpj_repetido')?.total ?? 0;
  const semCnpj = (data ?? []).filter((l) => l.grupo === 'sem_cnpj').sort((a, b) => b.total - a.total);

  return (
    <Card>
      <CardHeader>
        <CardTitle>CNPJ das empresas</CardTitle>
        <CardDescription>Um CNPJ, um cadastro. Mostra só as empresas que você enxerga.</CardDescription>
      </CardHeader>
      <CardContent className="space-y-4">
        {isLoading && <Skeleton className="h-32 w-full" />}
        {isError && (
          <div role="alert" className="flex items-center gap-3 text-sm text-destructive">
            Não foi possível carregar a situação dos CNPJs.
            <Button size="sm" variant="outline" onClick={() => void refetch()}>Tentar de novo</Button>
          </div>
        )}
        {data && (
          <>
            <p className="text-sm">
              {repetidos === 0
                ? 'Nenhum CNPJ repetido.'
                : <>{repetidos.toLocaleString('pt-BR')} cadastros dividem o CNPJ com outro. <Link to="/fila-revisao" className="text-primary hover:underline">Decidir na fila de revisão</Link></>}
            </p>
            {semCnpj.length === 0 ? (
              <p className="text-sm text-muted-foreground">Nenhuma empresa sem CNPJ.</p>
            ) : (
              <ul className="divide-y divide-border">
                {semCnpj.map((l) => (
                  <li key={l.classe} className="flex flex-wrap items-baseline gap-x-3 gap-y-0.5 py-2 text-sm">
                    <span className="w-14 text-right font-medium tabular-nums">{l.total.toLocaleString('pt-BR')}</span>
                    <span className="font-medium">{CLASSES[l.classe]?.rotulo ?? l.classe}</span>
                    <span className="text-muted-foreground">{CLASSES[l.classe]?.acao}</span>
                  </li>
                ))}
              </ul>
            )}
          </>
        )}
      </CardContent>
    </Card>
  );
}
