import { Helmet } from 'react-helmet-async';
import { CalendarClock } from 'lucide-react';
import { PageHeader } from '@/components/navigation/PageHeader';
import { Tabs, TabsContent, TabsList, TabsTrigger } from '@/components/ui/tabs';
import { AgendarRelatorioCard } from '@/components/relatorios-agendados/AgendarRelatorioCard';
import { EmailMassaCard } from '@/components/relatorios-agendados/EmailMassaCard';
import { ImportacaoCard } from '@/components/relatorios-agendados/ImportacaoCard';
import { ListaRelatoriosAgendados } from '@/components/relatorios-agendados/ListaRelatoriosAgendados';
import { ReativacaoCard } from '@/components/relatorios-agendados/ReativacaoCard';
import { SalvarRelatorioCard } from '@/components/relatorios-agendados/SalvarRelatorioCard';

export default function RelatoriosAgendados() {
  return (
    <div className="space-y-6 p-4 md:p-6">
      <Helmet><title>Relatórios agendados e campanhas | SINGU</title></Helmet>
      <PageHeader
        title="Relatórios agendados e campanhas"
        actions={<CalendarClock className="h-5 w-5 text-muted-foreground" aria-hidden />}
      />
      <Tabs defaultValue="agendados" className="space-y-4">
        <TabsList className="flex h-auto flex-wrap">
          <TabsTrigger value="agendados">Relatórios agendados</TabsTrigger>
          <TabsTrigger value="salvos">Salvar relatório</TabsTrigger>
          <TabsTrigger value="email">E-mail em massa</TabsTrigger>
          <TabsTrigger value="reativacao">Reativação</TabsTrigger>
          <TabsTrigger value="importacao">Importação</TabsTrigger>
        </TabsList>
        <TabsContent value="agendados" className="space-y-4">
          <AgendarRelatorioCard />
          <ListaRelatoriosAgendados />
        </TabsContent>
        <TabsContent value="salvos"><SalvarRelatorioCard /></TabsContent>
        <TabsContent value="email"><EmailMassaCard /></TabsContent>
        <TabsContent value="reativacao"><ReativacaoCard /></TabsContent>
        <TabsContent value="importacao"><ImportacaoCard /></TabsContent>
      </Tabs>
    </div>
  );
}
