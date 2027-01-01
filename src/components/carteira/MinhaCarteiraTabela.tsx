import { useState } from 'react';
import { Link } from 'react-router-dom';
import { Briefcase, ChevronLeft, ChevronRight, Search } from 'lucide-react';
import { Button } from '@/components/ui/button';
import { Card, CardContent, CardDescription, CardHeader, CardTitle } from '@/components/ui/card';
import { Input } from '@/components/ui/input';
import { Skeleton } from '@/components/ui/skeleton';
import { Table, TableBody, TableCell, TableHead, TableHeader, TableRow } from '@/components/ui/table';
import { Tabs, TabsList, TabsTrigger } from '@/components/ui/tabs';
import { InlineEmptyState } from '@/components/ui/empty-state';
import { SelosDaLinha } from '@/components/carteira/CarteiraSeloBadges';
import { SeloReceita } from '@/components/carteira/SeloReceita';
import { ProtegerEmpresaButton } from '@/components/carteira/ProtegerEmpresaButton';
import { useCadastroNaReceita } from '@/hooks/useCarteiraReceita';
import { useDebounce } from '@/hooks/useDebounce';
import { TAMANHO_PAGINA_CARTEIRA, useMinhaCarteiraLista, useMinhasVagas, type FiltroCarteira } from '@/hooks/useMinhaCarteira';

/** Clientes da carteira do vendedor logado, com selos e as 20 protegidas. */
export function MinhaCarteiraTabela() {
  const [busca, setBusca] = useState('');
  const [filtro, setFiltro] = useState<FiltroCarteira>(null);
  const [pagina, setPagina] = useState(0);
  const buscaAtiva = useDebounce(busca, 400);
  const { data: vagas } = useMinhasVagas();
  const { data: linhas = [], isLoading, isError, isFetching, refetch } = useMinhaCarteiraLista(buscaAtiva, filtro, pagina);
  const { data: cadastro } = useCadastroNaReceita(linhas.map((l) => l.company_id));
  const total = linhas[0]?.total_count ?? 0;
  const paginas = Math.max(1, Math.ceil(total / TAMANHO_PAGINA_CARTEIRA));

  if (vagas && vagas.vendedor_vinculado === false) {
    return (
      <Card>
        <CardContent className="pt-6">
          <InlineEmptyState icon={Briefcase} title="Seu login não está ligado a um vendedor"
            description="Sem essa ligação não dá para mostrar sua carteira; peça ao administrador. Gestor vê as proteções de todos em Rodízio > Proteções." />
        </CardContent>
      </Card>
    );
  }

  return (
    <Card>
      <CardHeader className="pb-3">
        <CardTitle className="flex items-center gap-2 text-base"><Briefcase className="h-4 w-4" /> Minha carteira</CardTitle>
        <CardDescription>
          {vagas?.usadas !== undefined && vagas.max !== undefined
            ? `Protegidas: ${vagas.usadas}/${vagas.max}. `
            : ''}
          Proteja até 20 prospects ou ex-clientes por 6 meses (primeiro os com negociação aberta). Cada empresa
          só pode ser protegida uma vez por ciclo de compra.
        </CardDescription>
      </CardHeader>
      <CardContent className="space-y-3">
        <div className="flex flex-col gap-2 sm:flex-row sm:items-center sm:justify-between">
          <div className="relative sm:w-72">
            <Search className="absolute left-2.5 top-2.5 h-4 w-4 text-muted-foreground" aria-hidden="true" />
            <Input className="pl-8" placeholder="Buscar por nome ou CNPJ" aria-label="Buscar na minha carteira"
              value={busca} onChange={(e) => { setBusca(e.target.value); setPagina(0); }} />
          </div>
          <Tabs value={filtro ?? 'TODOS'} onValueChange={(v) => { setFiltro(v === 'TODOS' ? null : (v as FiltroCarteira)); setPagina(0); }}>
            <TabsList>
              <TabsTrigger value="TODOS">Todos</TabsTrigger>
              <TabsTrigger value="SAINDO">Saindo em 90 dias</TabsTrigger>
              <TabsTrigger value="PROTEGIDAS">Protegidas</TabsTrigger>
              <TabsTrigger value="RECEITA">Receita</TabsTrigger>
              <TabsTrigger value="SEM_CNPJ">Falta o CNPJ</TabsTrigger>
            </TabsList>
          </Tabs>
        </div>

        {isLoading && <div className="space-y-2">{[0, 1, 2, 3, 4].map((i) => <Skeleton key={i} className="h-10 w-full" />)}</div>}
        {isError && (
          <div role="alert" className="flex items-center justify-between gap-2 text-sm text-destructive">
            <span>Não foi possível carregar sua carteira.</span>
            <Button size="sm" variant="outline" onClick={() => void refetch()}>Tentar novamente</Button>
          </div>
        )}
        {!isLoading && !isError && linhas.length === 0 && (
          <InlineEmptyState icon={Briefcase}
            title={buscaAtiva || filtro ? 'Nada encontrado' : 'Sua carteira está vazia'}
            description={buscaAtiva || filtro ? 'Tente outra busca ou outro filtro.' : 'Nenhum cliente está ligado a você agora.'} />
        )}

        {linhas.length > 0 && (
          <div className={isFetching ? 'opacity-70 transition-opacity' : undefined}>
            <Table>
              <TableHeader>
                <TableRow>
                  <TableHead>Empresa</TableHead>
                  <TableHead>Situação</TableHead>
                  <TableHead className="text-right">Proteção</TableHead>
                </TableRow>
              </TableHeader>
              <TableBody>
                {linhas.map((l) => (
                  <TableRow key={l.customer_id}>
                    <TableCell className="font-medium">
                      <Link to={`/empresas/${l.company_id}`} className="hover:underline">{l.nome ?? 'Empresa sem nome'}</Link>
                      {cadastro?.get(l.company_id) && (
                        <span className="ml-2"><SeloReceita cnpj={cadastro.get(l.company_id)?.cnpj} situacao={cadastro.get(l.company_id)?.situacao_rf} data={cadastro.get(l.company_id)?.situacao_rf_data} /></span>
                      )}
                    </TableCell>
                    <TableCell><SelosDaLinha selo={{ ...l, eh_sua: true }} compacto /></TableCell>
                    <TableCell className="text-right">
                      <ProtegerEmpresaButton customerId={l.customer_id} protegida={l.protegida}
                        podeProteger={l.situacao !== 'ATIVO'} />
                    </TableCell>
                  </TableRow>
                ))}
              </TableBody>
            </Table>
            <div className="mt-3 flex items-center justify-between text-xs text-muted-foreground">
              <span>{total.toLocaleString('pt-BR')} cliente(s)</span>
              <div className="flex items-center gap-2">
                <Button size="sm" variant="outline" disabled={pagina === 0} onClick={() => setPagina((p) => p - 1)} aria-label="Página anterior">
                  <ChevronLeft className="h-4 w-4" />
                </Button>
                <span>Página {pagina + 1} de {paginas}</span>
                <Button size="sm" variant="outline" disabled={pagina + 1 >= paginas} onClick={() => setPagina((p) => p + 1)} aria-label="Próxima página">
                  <ChevronRight className="h-4 w-4" />
                </Button>
              </div>
            </div>
          </div>
        )}
      </CardContent>
    </Card>
  );
}
