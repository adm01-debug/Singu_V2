import { useEffect, useState } from 'react';
import { Helmet } from 'react-helmet-async';
import { ChevronLeft, ChevronRight, RefreshCw, Search, Truck } from 'lucide-react';
import { Alert } from '@/components/ui/alert';
import { Button } from '@/components/ui/button';
import { Card, CardContent, CardHeader, CardTitle } from '@/components/ui/card';
import { Input } from '@/components/ui/input';
import { Select, SelectContent, SelectItem, SelectTrigger, SelectValue } from '@/components/ui/select';
import { Tabs, TabsList, TabsTrigger } from '@/components/ui/tabs';
import { AvaliarDialog } from '@/components/avaliacao-parceiros/AvaliarDialog';
import { HomologarDialog } from '@/components/avaliacao-parceiros/HomologarDialog';
import { SuspenderDialog } from '@/components/avaliacao-parceiros/SuspenderDialog';
import { ParceirosTabela, type AcaoParceiro } from '@/components/avaliacao-parceiros/ParceirosTabela';
import {
  AVALIACAO_PARCEIROS_PAGE_SIZE,
  useAvaliadorAtual,
  useParceirosParaAvaliar,
  type ParceiroLinha,
} from '@/hooks/useAvaliacaoParceiros';
import { DEPARTAMENTO_DECISOR, SITUACAO_FILTRO, avaliadorPodeDecidir } from '@/hooks/avaliacaoParceirosRegras';
import type { TipoParceiro } from '@/hooks/useParceiros';

const SEARCH_DEBOUNCE_MS = 400;

interface AcaoAberta {
  acao: AcaoParceiro;
  parceiro: ParceiroLinha;
}

export default function AvaliacaoParceiros() {
  const [tipo, setTipo] = useState<TipoParceiro>('fornecedor');
  const [busca, setBusca] = useState('');
  const [buscaAplicada, setBuscaAplicada] = useState('');
  const [situacao, setSituacao] = useState('todas');
  const [pagina, setPagina] = useState(0);
  const [aberta, setAberta] = useState<AcaoAberta | null>(null);

  useEffect(() => {
    const timer = setTimeout(() => {
      setBuscaAplicada(busca);
      setPagina(0);
    }, SEARCH_DEBOUNCE_MS);
    return () => clearTimeout(timer);
  }, [busca]);

  const avaliadorQuery = useAvaliadorAtual();
  const avaliador = avaliadorQuery.data;
  const lista = useParceirosParaAvaliar(tipo, { page: pagina, search: buscaAplicada, situacao });

  const linhas = lista.data?.linhas ?? [];
  const total = lista.data?.total ?? 0;
  const totalPaginas = Math.max(1, Math.ceil(total / AVALIACAO_PARCEIROS_PAGE_SIZE));
  const rotuloTipo = tipo === 'fornecedor' ? 'fornecedores' : 'transportadoras';
  const podeDecidir = avaliadorPodeDecidir(tipo, avaliador);

  const trocarTipo = (novo: TipoParceiro) => {
    setTipo(novo);
    setPagina(0);
    setAberta(null);
  };

  const fechar = () => setAberta(null);

  return (
    <>
      <Helmet>
        <title>Avaliação de Parceiros | SINGU</title>
        <meta
          name="description"
          content="Avalie, homologue e suspenda fornecedores e transportadoras com registro de motivo."
        />
      </Helmet>

      <div className="container mx-auto max-w-7xl space-y-6 py-6">
        <div className="flex flex-col gap-2 sm:flex-row sm:items-end sm:justify-between">
          <div>
            <h1 className="flex items-center gap-2 text-2xl font-bold text-foreground">
              <Truck className="h-6 w-6 text-primary" aria-hidden="true" />
              Avaliação de Parceiros
            </h1>
            <p className="mt-1 text-sm text-muted-foreground">
              Registre notas, decida a homologação e suspenda fornecedores e transportadoras. Toda decisão sensível exige motivo e confirmação.
            </p>
          </div>
          <Button variant="outline" size="sm" onClick={() => void lista.refetch()} disabled={lista.isFetching}>
            <RefreshCw className={lista.isFetching ? 'mr-2 h-4 w-4 animate-spin' : 'mr-2 h-4 w-4'} />
            {lista.isFetching ? 'Atualizando…' : 'Atualizar'}
          </Button>
        </div>

        {avaliadorQuery.isError && (
          <Alert variant="destructive" className="text-sm">
            Não foi possível identificar seu usuário na equipe. As ações de avaliação ficam indisponíveis até recarregar.
          </Alert>
        )}
        {avaliadorQuery.isSuccess && !avaliador && (
          <Alert variant="destructive" className="text-sm">
            Seu login não está vinculado a um usuário da equipe (pelo e-mail). Sem esse vínculo o banco recusa avaliações, homologações e suspensões.
          </Alert>
        )}
        {avaliador && !podeDecidir && (
          <Alert className="text-sm">
            Você pode avaliar, mas só usuários ativos do departamento {DEPARTAMENTO_DECISOR[tipo]} homologam ou suspendem {rotuloTipo}.
          </Alert>
        )}

        <Tabs value={tipo} onValueChange={(valor) => trocarTipo(valor as TipoParceiro)}>
          <TabsList>
            <TabsTrigger value="fornecedor">Fornecedores</TabsTrigger>
            <TabsTrigger value="transportadora">Transportadoras</TabsTrigger>
          </TabsList>
        </Tabs>

        <Card>
          <CardHeader className="space-y-3">
            <CardTitle className="text-base">
              {tipo === 'fornecedor' ? 'Fornecedores' : 'Transportadoras'}
              {!lista.isLoading && <span className="ml-2 text-sm font-normal text-muted-foreground">({total.toLocaleString('pt-BR')})</span>}
            </CardTitle>
            <div className="flex flex-col gap-2 sm:flex-row">
              <div className="relative flex-1">
                <Search className="pointer-events-none absolute left-3 top-1/2 h-4 w-4 -translate-y-1/2 text-muted-foreground" />
                <Input
                  className="pl-9"
                  placeholder={`Buscar ${rotuloTipo} por nome ou CNPJ`}
                  aria-label={`Buscar ${rotuloTipo}`}
                  value={busca}
                  onChange={(e) => setBusca(e.target.value)}
                />
              </div>
              <Select
                value={situacao}
                onValueChange={(valor) => {
                  setSituacao(valor);
                  setPagina(0);
                }}
              >
                <SelectTrigger className="sm:w-56" aria-label="Filtrar por situação">
                  <SelectValue />
                </SelectTrigger>
                <SelectContent>
                  {SITUACAO_FILTRO.map((opcao) => (
                    <SelectItem key={opcao.valor} value={opcao.valor}>{opcao.label}</SelectItem>
                  ))}
                </SelectContent>
              </Select>
            </div>
          </CardHeader>
          <CardContent>
            {lista.isError ? (
              <Alert variant="destructive" className="flex items-center justify-between gap-3 text-sm">
                <span>Não foi possível carregar {rotuloTipo}.</span>
                <Button size="sm" variant="outline" onClick={() => void lista.refetch()}>Tentar de novo</Button>
              </Alert>
            ) : !lista.isLoading && linhas.length === 0 ? (
              <p className="py-10 text-center text-sm text-muted-foreground">
                Nenhum {tipo === 'fornecedor' ? 'fornecedor' : 'transportadora'} encontrado com esses filtros.
              </p>
            ) : (
              <ParceirosTabela
                linhas={linhas}
                carregando={lista.isLoading}
                onAcao={(acao, parceiro) => setAberta({ acao, parceiro })}
              />
            )}

            {total > AVALIACAO_PARCEIROS_PAGE_SIZE && (
              <div className="mt-4 flex items-center justify-between text-sm text-muted-foreground">
                <span>Página {pagina + 1} de {totalPaginas}</span>
                <div className="flex gap-2">
                  <Button size="sm" variant="outline" onClick={() => setPagina((p) => Math.max(0, p - 1))} disabled={pagina === 0 || lista.isFetching}>
                    <ChevronLeft className="mr-1 h-4 w-4" />
                    Anterior
                  </Button>
                  <Button size="sm" variant="outline" onClick={() => setPagina((p) => p + 1)} disabled={pagina + 1 >= totalPaginas || lista.isFetching}>
                    Próxima
                    <ChevronRight className="ml-1 h-4 w-4" />
                  </Button>
                </div>
              </div>
            )}
          </CardContent>
        </Card>
      </div>

      {aberta?.acao === 'avaliar' && (
        <AvaliarDialog key={aberta.parceiro.id} tipo={tipo} parceiro={aberta.parceiro} avaliador={avaliador} onClose={fechar} />
      )}
      {aberta?.acao === 'homologar' && (
        <HomologarDialog key={aberta.parceiro.id} tipo={tipo} parceiro={aberta.parceiro} avaliador={avaliador} onClose={fechar} />
      )}
      {aberta?.acao === 'suspender' && (
        <SuspenderDialog key={aberta.parceiro.id} tipo={tipo} parceiro={aberta.parceiro} avaliador={avaliador} onClose={fechar} />
      )}
    </>
  );
}
