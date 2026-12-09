import { useMemo, useState } from 'react';
import { Helmet } from 'react-helmet-async';
import { FileBarChart, Play, Search } from 'lucide-react';
import { Button } from '@/components/ui/button';
import { Card, CardContent, CardDescription, CardHeader, CardTitle } from '@/components/ui/card';
import { Input } from '@/components/ui/input';
import { Badge } from '@/components/ui/badge';
import { Tabs, TabsContent, TabsList, TabsTrigger } from '@/components/ui/tabs';
import { RpcResultTable } from '@/components/admin/rpc-catalog/RpcResultTable';
import { FiltroRelatorio } from '@/components/relatorios/FiltroRelatorio';
import { ResultadoObjeto } from '@/components/relatorios/ResultadoObjeto';
import { DOMINIOS, RELATORIOS, relatoriosDoDominio, valorPadrao, type Relatorio } from '@/domain/relatoriosCatalogo';
import { useRodarRelatorio } from '@/hooks/useBibliotecaRelatorios';

function PainelRelatorio({ relatorio }: { relatorio: Relatorio }) {
  const [valores, setValores] = useState<Record<string, string>>(
    () => Object.fromEntries(relatorio.params.map((p) => [p.nome, valorPadrao(p)])),
  );
  const rodar = useRodarRelatorio();
  const resultado = rodar.data;
  const objetoUnico = resultado && resultado.rows.length === 1 && Object.values(resultado.rows[0]).some((v) => v !== null && typeof v === 'object');

  return (
    <Card>
      <CardHeader>
        <CardTitle className="flex items-center gap-2 text-base">
          {relatorio.titulo}
          {relatorio.automatico && <Badge variant="outline">Automático</Badge>}
        </CardTitle>
        <CardDescription>{relatorio.descricao}</CardDescription>
      </CardHeader>
      <CardContent className="space-y-4">
        {relatorio.params.length > 0 && (
          <div className="grid gap-3 sm:grid-cols-2 lg:grid-cols-3">
            {relatorio.params.map((p) => (
              <FiltroRelatorio key={p.nome} param={p} valor={valores[p.nome] ?? ''}
                onChange={(v) => setValores((s) => ({ ...s, [p.nome]: v }))} />
            ))}
          </div>
        )}
        <Button onClick={() => rodar.mutate({ relatorio, valores })} disabled={rodar.isPending}>
          <Play className="mr-1 h-4 w-4" /> {rodar.isPending ? 'Gerando…' : 'Gerar relatório'}
        </Button>
        {rodar.isError && <p role="alert" className="text-sm text-destructive">{(rodar.error as Error).message}</p>}
        {resultado && (objetoUnico
          ? <ResultadoObjeto nome={relatorio.rpc} dado={resultado.rows[0]} ms={resultado.ms} />
          : <RpcResultTable nome={relatorio.rpc} rows={resultado.rows} ms={resultado.ms} />)}
      </CardContent>
    </Card>
  );
}

export default function BibliotecaRelatorios() {
  const [busca, setBusca] = useState('');
  const [aberto, setAberto] = useState<string | null>(null);

  const filtrados = useMemo(() => {
    const q = busca.trim().toLowerCase();
    if (!q) return null;
    return RELATORIOS.filter((r) => r.titulo.toLowerCase().includes(q) || r.descricao.toLowerCase().includes(q));
  }, [busca]);

  const lista = (itens: Relatorio[]) => (
    <div className="space-y-3">
      <div className="grid gap-2 sm:grid-cols-2 lg:grid-cols-3">
        {itens.map((r) => (
          <button key={r.rpc} type="button" onClick={() => setAberto(r.rpc)}
            className={`rounded-lg border p-3 text-left transition-colors hover:border-primary/50 ${aberto === r.rpc ? 'border-primary bg-primary/5' : ''}`}>
            <p className="text-sm font-medium">{r.titulo}{r.automatico && <span className="ml-1 text-[10px] font-normal text-muted-foreground">(automático)</span>}</p>
            <p className="line-clamp-2 text-xs text-muted-foreground">{r.descricao}</p>
          </button>
        ))}
        {itens.length === 0 && <p className="text-sm text-muted-foreground">Nenhum relatório encontrado.</p>}
      </div>
      {itens.map((r) => (aberto === r.rpc ? <PainelRelatorio key={r.rpc} relatorio={r} /> : null))}
    </div>
  );

  return (
    <>
      <Helmet><title>Biblioteca de relatórios | SINGU</title></Helmet>
      <div className="mx-auto max-w-6xl space-y-4 p-4 md:p-6">
        <header className="space-y-1">
          <h1 className="flex items-center gap-2 text-2xl font-bold tracking-tight">
            <FileBarChart className="h-6 w-6" /> Biblioteca de relatórios
            <Badge variant="secondary">{RELATORIOS.length}</Badge>
          </h1>
          <p className="text-sm text-muted-foreground">Relatórios prontos do CRM. Escolha um, ajuste os filtros e gere; o resultado pode ser baixado em CSV.</p>
        </header>
        <div className="relative">
          <Search className="absolute left-2 top-2.5 h-4 w-4 text-muted-foreground" />
          <Input className="pl-8" placeholder="Buscar relatório" aria-label="Buscar relatório" value={busca} onChange={(e) => setBusca(e.target.value)} />
        </div>
        {filtrados ? lista(filtrados) : (
          <Tabs defaultValue={DOMINIOS[0]}>
            <TabsList className="flex h-auto flex-wrap justify-start">
              {DOMINIOS.map((d) => <TabsTrigger key={d} value={d}>{d}</TabsTrigger>)}
            </TabsList>
            {DOMINIOS.map((d) => <TabsContent key={d} value={d} className="mt-4">{lista(relatoriosDoDominio(d))}</TabsContent>)}
          </Tabs>
        )}
      </div>
    </>
  );
}
