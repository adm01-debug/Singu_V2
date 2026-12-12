import { Helmet } from 'react-helmet-async';
import { ListChecks } from 'lucide-react';
import { Tabs, TabsContent, TabsList, TabsTrigger } from '@/components/ui/tabs';
import { SalesTasksPanel } from '@/components/vendas/SalesTasksPanel';
import { ClientesAvulsosPanel } from '@/components/vendas/ClientesAvulsosPanel';
import { DesempenhoVendedorPanel } from '@/components/vendas/DesempenhoVendedorPanel';
import { NegocioHistoricoPanel } from '@/components/vendas/NegocioHistoricoPanel';

export default function TarefasVendas() {
  return (
    <>
      <Helmet><title>Tarefas de vendas | SINGU</title></Helmet>
      <div className="space-y-4 p-4 md:p-6">
        <h1 className="flex items-center gap-2 text-2xl font-bold tracking-tight"><ListChecks className="h-6 w-6" /> Tarefas de vendas</h1>
        <Tabs defaultValue="tarefas">
          <TabsList>
            <TabsTrigger value="tarefas">Tarefas</TabsTrigger>
            <TabsTrigger value="clientes">Clientes avulsos</TabsTrigger>
            <TabsTrigger value="desempenho">Meu desempenho</TabsTrigger>
            <TabsTrigger value="negocios">Histórico do negócio</TabsTrigger>
          </TabsList>
          <TabsContent value="tarefas" className="mt-4"><SalesTasksPanel /></TabsContent>
          <TabsContent value="clientes" className="mt-4"><ClientesAvulsosPanel /></TabsContent>
          <TabsContent value="desempenho" className="mt-4"><DesempenhoVendedorPanel /></TabsContent>
          <TabsContent value="negocios" className="mt-4"><NegocioHistoricoPanel /></TabsContent>
        </Tabs>
      </div>
    </>
  );
}
