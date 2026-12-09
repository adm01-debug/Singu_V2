import { Helmet } from 'react-helmet-async';
import { FileText } from 'lucide-react';
import { Tabs, TabsContent, TabsList, TabsTrigger } from '@/components/ui/tabs';
import { ModelosInteracaoPanel } from '@/components/modelos-webhooks/ModelosInteracaoPanel';
import { WebhooksPanel } from '@/components/modelos-webhooks/WebhooksPanel';

export default function ModelosWebhooks() {
  return (
    <>
      <Helmet><title>Modelos e webhooks | SINGU</title></Helmet>
      <div className="space-y-4 p-4 md:p-6">
        <h1 className="flex items-center gap-2 text-2xl font-bold tracking-tight"><FileText className="h-6 w-6" /> Modelos e webhooks</h1>
        <Tabs defaultValue="modelos">
          <TabsList>
            <TabsTrigger value="modelos">Modelos de interação</TabsTrigger>
            <TabsTrigger value="webhooks">Webhooks</TabsTrigger>
          </TabsList>
          <TabsContent value="modelos" className="mt-4"><ModelosInteracaoPanel /></TabsContent>
          <TabsContent value="webhooks" className="mt-4"><WebhooksPanel /></TabsContent>
        </Tabs>
      </div>
    </>
  );
}
