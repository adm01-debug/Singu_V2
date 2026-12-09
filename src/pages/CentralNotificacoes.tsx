import { Helmet } from 'react-helmet-async';
import { Tabs, TabsContent, TabsList, TabsTrigger } from '@/components/ui/tabs';
import { NotificacoesListaCard } from '@/components/notificacoes-eventos/NotificacoesListaCard';
import { EventosAgendaCard } from '@/components/notificacoes-eventos/EventosAgendaCard';
import { ConversaStatusCard } from '@/components/notificacoes-eventos/ConversaStatusCard';
import { RegistrarMensagemWhatsappCard } from '@/components/notificacoes-eventos/RegistrarMensagemWhatsappCard';
import { RegistrarWhatsappCard } from '@/components/notificacoes-eventos/RegistrarWhatsappCard';

/** Central de notificações, eventos e registros de conversa do usuário. */
const CentralNotificacoes = () => (
  <>
    <Helmet>
      <title>Central de notificações | SINGU</title>
    </Helmet>
    <div className="container mx-auto max-w-4xl space-y-6 py-6">
      <div>
        <h1 className="text-2xl font-bold text-foreground">Central de notificações</h1>
        <p className="mt-1 text-sm text-muted-foreground">
          Notificações, compromissos da agenda e registros de conversa em um só lugar.
        </p>
      </div>
      <Tabs defaultValue="notificacoes" className="space-y-4">
        <TabsList className="flex h-auto flex-wrap">
          <TabsTrigger value="notificacoes">Notificações</TabsTrigger>
          <TabsTrigger value="eventos">Eventos</TabsTrigger>
          <TabsTrigger value="whatsapp">Registrar WhatsApp</TabsTrigger>
          <TabsTrigger value="conversas">Conversas pendentes</TabsTrigger>
        </TabsList>
        <TabsContent value="notificacoes"><NotificacoesListaCard /></TabsContent>
        <TabsContent value="eventos"><EventosAgendaCard /></TabsContent>
        <TabsContent value="whatsapp" className="space-y-4"><RegistrarWhatsappCard /><RegistrarMensagemWhatsappCard /></TabsContent>
        <TabsContent value="conversas"><ConversaStatusCard /></TabsContent>
      </Tabs>
    </div>
  </>
);

export default CentralNotificacoes;
