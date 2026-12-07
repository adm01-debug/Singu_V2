import { useMemo, useState } from 'react';
import { Helmet } from 'react-helmet-async';
import { AlertTriangle, Database, Lock, Play, Search, ShieldCheck, Terminal } from 'lucide-react';
import { Badge } from '@/components/ui/badge';
import { Button } from '@/components/ui/button';
import { Card, CardContent } from '@/components/ui/card';
import {
  Dialog, DialogContent, DialogDescription, DialogHeader, DialogTitle,
} from '@/components/ui/dialog';
import { Input } from '@/components/ui/input';
import { Select, SelectContent, SelectItem, SelectTrigger, SelectValue } from '@/components/ui/select';
import { Skeleton } from '@/components/ui/skeleton';
import { RpcArgsForm } from '@/components/admin/rpc-catalog/RpcArgsForm';
import { RpcResultTable } from '@/components/admin/rpc-catalog/RpcResultTable';
import { useRpcCatalog, useRunRpc, type RpcCatalogItem } from '@/hooks/useRpcCatalog';

type FiltroTipo = 'todas' | 'leitura' | 'mutacao';

function Stat({ icon: Icon, valor, label }: { icon: React.ElementType; valor: number; label: string }) {
  return (
    <Card>
      <CardContent className="flex items-center gap-3 p-4">
        <Icon className="h-5 w-5 text-muted-foreground" />
        <div>
          <p className="text-2xl font-bold">{valor}</p>
          <p className="text-xs text-muted-foreground">{label}</p>
        </div>
      </CardContent>
    </Card>
  );
}

function LinhaFuncao({ item, onAbrir }: { item: RpcCatalogItem; onAbrir: (f: RpcCatalogItem) => void }) {
  return (
    <div className="flex items-start justify-between gap-4 rounded-lg border bg-card p-3">
      <div className="min-w-0 flex-1 space-y-1">
        <div className="flex flex-wrap items-center gap-2">
          <code className="text-sm font-semibold">{item.nome}</code>
          {item.categoria && <Badge variant="secondary">{item.categoria}</Badge>}
          <Badge variant={item.somente_leitura ? 'outline' : 'destructive'}>
            {item.somente_leitura ? 'leitura' : 'mutação'}
          </Badge>
          {item.security_definer && (
            <Badge variant="outline" className="gap-1">
              <ShieldCheck className="h-3 w-3" /> definer
            </Badge>
          )}
        </div>
        <p className="truncate font-mono text-xs text-muted-foreground" title={item.assinatura}>
          ({item.assinatura}) → {item.tipo_retorno}
        </p>
        {item.comentario && <p className="text-xs text-muted-foreground">{item.comentario}</p>}
      </div>
      <Button
        size="sm"
        variant={item.somente_leitura ? 'outline' : 'ghost'}
        disabled={!item.somente_leitura}
        onClick={() => onAbrir(item)}
        title={item.somente_leitura ? 'Executar consulta' : 'Função de mutação: use a tela do módulo correspondente'}
      >
        {item.somente_leitura ? <Play className="h-4 w-4" /> : <Lock className="h-4 w-4" />}
        <span className="ml-1 hidden sm:inline">{item.somente_leitura ? 'Executar' : 'Bloqueada'}</span>
      </Button>
    </div>
  );
}

export default function AdminCatalogoRpc() {
  const { data: funcoes, isLoading, error } = useRpcCatalog();
  const executar = useRunRpc();

  const [busca, setBusca] = useState('');
  const [categoria, setCategoria] = useState('todas');
  const [tipo, setTipo] = useState<FiltroTipo>('todas');
  const [selecionada, setSelecionada] = useState<RpcCatalogItem | null>(null);
  const [valores, setValores] = useState<Record<string, string>>({});

  const lista = useMemo(() => funcoes ?? [], [funcoes]);

  const categorias = useMemo(
    () => Array.from(new Set(lista.map((f) => f.categoria).filter((c): c is string => !!c))).sort(),
    [lista],
  );

  const filtradas = useMemo(() => {
    const termo = busca.trim().toLowerCase();
    return lista.filter((f) => {
      if (termo && !f.nome.includes(termo) && !(f.comentario ?? '').toLowerCase().includes(termo)) return false;
      if (categoria !== 'todas' && f.categoria !== categoria) return false;
      if (tipo === 'leitura' && !f.somente_leitura) return false;
      if (tipo === 'mutacao' && f.somente_leitura) return false;
      return true;
    });
  }, [lista, busca, categoria, tipo]);

  function abrir(f: RpcCatalogItem) {
    setSelecionada(f);
    setValores({});
    executar.reset();
  }

  function fechar() {
    setSelecionada(null);
    setValores({});
    executar.reset();
  }

  if (isLoading) {
    return (
      <div className="space-y-4 p-6">
        <Skeleton className="h-8 w-72" />
        <div className="grid grid-cols-2 gap-4 md:grid-cols-4">
          {[0, 1, 2, 3].map((i) => <Skeleton key={i} className="h-20" />)}
        </div>
        {[0, 1, 2, 3, 4].map((i) => <Skeleton key={i} className="h-16" />)}
      </div>
    );
  }

  if (error) {
    return (
      <div className="p-6">
        <Card>
          <CardContent className="space-y-2 p-8 text-center">
            <AlertTriangle className="mx-auto h-8 w-8 text-destructive" />
            <p className="font-medium">Não foi possível carregar o catálogo</p>
            <p className="text-sm text-muted-foreground">{(error as Error).message}</p>
          </CardContent>
        </Card>
      </div>
    );
  }

  return (
    <div className="mx-auto max-w-5xl space-y-6 p-6">
      <Helmet><title>Catálogo de funções do banco | Singu</title></Helmet>

      <div>
        <h1 className="flex items-center gap-2 text-2xl font-bold">
          <Database className="h-6 w-6" /> Catálogo de funções do banco
        </h1>
        <p className="mt-1 text-sm text-muted-foreground">
          Todas as funções do banco que o sistema pode chamar. As de leitura rodam aqui mesmo, com os
          seus próprios acessos; as que alteram dados ficam bloqueadas e só podem ser usadas pela tela do módulo.
        </p>
      </div>

      <div className="grid grid-cols-2 gap-4 md:grid-cols-4">
        <Stat icon={Database} valor={lista.length} label="Funções disponíveis" />
        <Stat icon={Play} valor={lista.filter((f) => f.somente_leitura).length} label="De leitura (executáveis)" />
        <Stat icon={Lock} valor={lista.filter((f) => !f.somente_leitura).length} label="De mutação (bloqueadas)" />
        <Stat icon={Terminal} valor={categorias.length} label="Categorias" />
      </div>

      <div className="flex flex-col gap-2 sm:flex-row">
        <div className="relative flex-1">
          <Search className="absolute left-3 top-1/2 h-4 w-4 -translate-y-1/2 text-muted-foreground" />
          <Input
            className="pl-9"
            placeholder="Buscar por nome ou descrição"
            value={busca}
            onChange={(e) => setBusca(e.target.value)}
          />
        </div>
        <Select value={categoria} onValueChange={setCategoria}>
          <SelectTrigger className="sm:w-48"><SelectValue /></SelectTrigger>
          <SelectContent>
            <SelectItem value="todas">Todas as categorias</SelectItem>
            {categorias.map((c) => <SelectItem key={c} value={c}>{c}</SelectItem>)}
          </SelectContent>
        </Select>
        <Select value={tipo} onValueChange={(v) => setTipo(v as FiltroTipo)}>
          <SelectTrigger className="sm:w-44"><SelectValue /></SelectTrigger>
          <SelectContent>
            <SelectItem value="todas">Leitura e mutação</SelectItem>
            <SelectItem value="leitura">Só leitura</SelectItem>
            <SelectItem value="mutacao">Só mutação</SelectItem>
          </SelectContent>
        </Select>
      </div>

      {filtradas.length === 0 ? (
        <Card>
          <CardContent className="p-8 text-center text-sm text-muted-foreground">
            Nenhuma função corresponde aos filtros.
          </CardContent>
        </Card>
      ) : (
        <div className="space-y-2">
          <p className="text-xs text-muted-foreground">{filtradas.length} de {lista.length} funções</p>
          {filtradas.map((f) => <LinhaFuncao key={f.nome} item={f} onAbrir={abrir} />)}
        </div>
      )}

      <Dialog open={!!selecionada} onOpenChange={(aberto) => { if (!aberto) fechar(); }}>
        <DialogContent className="max-w-3xl">
          {selecionada && (
            <>
              <DialogHeader>
                <DialogTitle className="font-mono text-base">{selecionada.nome}</DialogTitle>
                <DialogDescription>
                  Retorna {selecionada.tipo_retorno}. {selecionada.comentario ?? ''}
                </DialogDescription>
              </DialogHeader>

              <div className="space-y-4">
                <RpcArgsForm
                  argumentos={selecionada.argumentos}
                  valores={valores}
                  onChange={(nome, valor) => setValores((v) => ({ ...v, [nome]: valor }))}
                  disabled={executar.isPending}
                />

                <Button
                  onClick={() => executar.mutate({
                    nome: selecionada.nome,
                    argumentos: selecionada.argumentos,
                    valores,
                  })}
                  disabled={executar.isPending}
                >
                  <Play className="mr-1 h-4 w-4" />
                  {executar.isPending ? 'Executando...' : 'Executar'}
                </Button>

                {executar.isError && (
                  <div className="rounded-lg border border-destructive/40 bg-destructive/5 p-3 text-sm">
                    <p className="font-medium text-destructive">Erro ao executar</p>
                    <p className="font-mono text-xs text-muted-foreground">{executar.error.message}</p>
                  </div>
                )}

                {executar.isSuccess && (
                  <RpcResultTable
                    nome={selecionada.nome}
                    rows={executar.data.rows}
                    ms={executar.data.ms}
                  />
                )}
              </div>
            </>
          )}
        </DialogContent>
      </Dialog>
    </div>
  );
}
