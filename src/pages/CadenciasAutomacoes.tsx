import { Helmet } from 'react-helmet-async';
import { Workflow } from 'lucide-react';
import { Tabs, TabsContent, TabsList, TabsTrigger } from '@/components/ui/tabs';
import { CadenciasTab } from '@/components/cadencias-automacoes/CadenciasTab';
import { RegrasTab } from '@/components/cadencias-automacoes/RegrasTab';
import { EventoWorkflowCard } from '@/components/cadencias-automacoes/EventoWorkflowCard';
import { TarefaAgendadaCard } from '@/components/cadencias-automacoes/TarefaAgendadaCard';

export default function CadenciasAutomacoes() {
  return (
    <>
      <Helmet>
        <title>Cadências e automações | SINGU</title>
      </Helmet>
      <div className="container mx-auto max-w-5xl space-y-6 p-4 md:p-6">
        <header className="flex items-start gap-3">
          <Workflow className="mt-1 h-6 w-6 text-primary" aria-hidden="true" />
          <div>
            <h1 className="text-2xl font-bold tracking-tight">Cadências e automações</h1>
            <p className="text-sm text-muted-foreground">
              Sequências de contato, regras automáticas, eventos de workflow e tarefas agendadas.
            </p>
          </div>
        </header>

        <Tabs defaultValue="cadencias" className="space-y-4">
          <TabsList>
            <TabsTrigger value="cadencias">Cadências</TabsTrigger>
            <TabsTrigger value="regras">Regras</TabsTrigger>
            <TabsTrigger value="eventos">Eventos e tarefas</TabsTrigger>
          </TabsList>
          <TabsContent value="cadencias"><CadenciasTab /></TabsContent>
          <TabsContent value="regras"><RegrasTab /></TabsContent>
          <TabsContent value="eventos" className="grid gap-4 lg:grid-cols-2">
            <EventoWorkflowCard />
            <TarefaAgendadaCard />
          </TabsContent>
        </Tabs>
      </div>
    </>
  );
}
