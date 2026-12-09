import { Helmet } from 'react-helmet-async';
import { CalendarCheck } from 'lucide-react';
import { Tabs, TabsContent, TabsList, TabsTrigger } from '@/components/ui/tabs';
import { LembretesPanel } from '@/components/meu-dia/LembretesPanel';
import { ReunioesPanel } from '@/components/meu-dia/ReunioesPanel';
import { MetasPanel } from '@/components/meu-dia/MetasPanel';
import { SmartNotificationsCard } from '@/components/dashboard/SmartNotificationsCard';

export default function MeuDia() {
  return (
    <>
      <Helmet><title>Meu dia | SINGU</title></Helmet>
      <div className="space-y-4 p-4 md:p-6">
        <h1 className="flex items-center gap-2 text-2xl font-bold tracking-tight"><CalendarCheck className="h-6 w-6" /> Meu dia</h1>
        <Tabs defaultValue="lembretes">
          <TabsList>
            <TabsTrigger value="lembretes">Lembretes</TabsTrigger>
            <TabsTrigger value="reunioes">Reuniões</TabsTrigger>
            <TabsTrigger value="metas">Metas</TabsTrigger>
            <TabsTrigger value="notificacoes">Notificações</TabsTrigger>
          </TabsList>
          <TabsContent value="lembretes" className="mt-4"><LembretesPanel /></TabsContent>
          <TabsContent value="reunioes" className="mt-4"><ReunioesPanel /></TabsContent>
          <TabsContent value="metas" className="mt-4"><MetasPanel /></TabsContent>
          <TabsContent value="notificacoes" className="mt-4"><SmartNotificationsCard /></TabsContent>
        </Tabs>
      </div>
    </>
  );
}
