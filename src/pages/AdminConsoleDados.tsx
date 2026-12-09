import { useState } from 'react';
import { Helmet } from 'react-helmet-async';
import { Plus } from 'lucide-react';
import { AlertDialog, AlertDialogAction, AlertDialogCancel, AlertDialogContent, AlertDialogDescription, AlertDialogFooter, AlertDialogHeader, AlertDialogTitle } from '@/components/ui/alert-dialog';
import { Button } from '@/components/ui/button';
import { Card, CardContent } from '@/components/ui/card';
import { ConsultaForm } from '@/components/console-dados/ConsultaForm';
import { EditorLinha } from '@/components/console-dados/EditorLinha';
import { ResultadoTabela } from '@/components/console-dados/ResultadoTabela';
import { CAMPOS_PROTEGIDOS } from '@/hooks/consoleDados.regras';
import { useConsultaConsole, useGravacoesConsole, useTabelasPermitidas, validarConsulta, type ConsultaConsole, type LinhaConsole } from '@/hooks/useConsoleDados';

const CONSULTA_INICIAL: ConsultaConsole = { tabela: '', filtros: '', ordem: 'created_at', direcao: 'desc', linhas: '50', inicio: '0' };

function semProtegidos(l: LinhaConsole): string {
  const copia = { ...l };
  for (const c of CAMPOS_PROTEGIDOS) delete copia[c];
  return JSON.stringify(copia, null, 2);
}

type Edicao = { modo: 'novo' } | { modo: 'editar'; linha: LinhaConsole };

export default function AdminConsoleDados() {
  const tabelas = useTabelasPermitidas();
  const lista = tabelas.data ?? [];
  const [form, setForm] = useState<ConsultaConsole>(CONSULTA_INICIAL);
  const [enviada, setEnviada] = useState<ConsultaConsole | null>(null);
  const [edicao, setEdicao] = useState<Edicao | null>(null);
  const [apagando, setApagando] = useState<LinhaConsole | null>(null);
  const consulta = useConsultaConsole(enviada, lista);
  const { inserir, atualizar, excluir } = useGravacoesConsole(lista);

  const buscar = () => { if ('filtros' in validarConsulta(form, lista)) setEnviada({ ...form }); };
  const tabela = enviada?.tabela ?? form.tabela;
  const idEdicao = edicao?.modo === 'editar' && typeof edicao.linha.id === 'string' ? edicao.linha.id : '';

  const salvar = (json: string) => {
    if (!edicao) return;
    const fim = { onSuccess: () => setEdicao(null) };
    if (edicao.modo === 'novo') inserir.mutate({ tabela, json }, fim);
    else atualizar.mutate({ tabela, id: idEdicao, json }, fim);
  };

  return (
    <>
      <Helmet><title>Console de dados | SINGU</title></Helmet>
      <div className="mx-auto max-w-6xl space-y-4 p-4 md:p-6">
        <header className="space-y-1">
          <h1 className="text-2xl font-bold tracking-tight">Console de dados</h1>
          <p className="text-sm text-muted-foreground">Consulte, crie, edite e apague linhas das tabelas liberadas. Você só enxerga e altera as suas próprias linhas.</p>
        </header>
        <Card>
          <CardContent className="space-y-4 pt-6">
            {tabelas.isError
              ? <p role="alert" className="text-sm text-destructive">Não foi possível carregar a lista de tabelas.</p>
              : <ConsultaForm valor={form} tabelas={lista} onChange={setForm} onBuscar={buscar} carregando={consulta.isFetching || tabelas.isLoading} />}
          </CardContent>
        </Card>
        <div className="flex items-center justify-between">
          <h2 className="text-lg font-semibold">{enviada ? `Resultado: ${enviada.tabela}` : 'Resultado'}</h2>
          <Button variant="outline" disabled={!enviada} onClick={() => setEdicao({ modo: 'novo' })}><Plus className="mr-2 h-4 w-4" />Nova linha</Button>
        </div>
        <ResultadoTabela linhas={enviada ? consulta.data : undefined} carregando={consulta.isFetching} erro={consulta.isError}
          onEditar={(linha) => setEdicao({ modo: 'editar', linha })} onApagar={setApagando} />
      </div>

      <EditorLinha aberto={!!edicao} titulo={edicao?.modo === 'novo' ? 'Nova linha' : 'Editar linha'} tabela={tabela}
        inicial={edicao?.modo === 'editar' ? semProtegidos(edicao.linha) : '{\n  \n}'} salvando={inserir.isPending || atualizar.isPending}
        onSalvar={salvar} onFechar={() => setEdicao(null)} />

      <AlertDialog open={!!apagando} onOpenChange={(o) => { if (!o) setApagando(null); }}>
        <AlertDialogContent>
          <AlertDialogHeader>
            <AlertDialogTitle>Apagar esta linha?</AlertDialogTitle>
            <AlertDialogDescription>A linha será removida de {tabela}. Isso não tem volta.</AlertDialogDescription>
          </AlertDialogHeader>
          <AlertDialogFooter>
            <AlertDialogCancel>Cancelar</AlertDialogCancel>
            <AlertDialogAction onClick={() => {
              const id = apagando && typeof apagando.id === 'string' ? apagando.id : '';
              excluir.mutate({ tabela, id }, { onSettled: () => setApagando(null) });
            }}>Apagar</AlertDialogAction>
          </AlertDialogFooter>
        </AlertDialogContent>
      </AlertDialog>
    </>
  );
}
