import { Helmet } from 'react-helmet-async';
import { RefreshCw } from 'lucide-react';
import { Tabs, TabsContent, TabsList, TabsTrigger } from '@/components/ui/tabs';
import { PainelContatos } from '@/components/recalculos/PainelContatos';
import { PainelMetas } from '@/components/recalculos/PainelMetas';
import { PainelScores } from '@/components/recalculos/PainelScores';

export default function Recalculos() {
  return (
    <>
      <Helmet><title>Recálculos | SINGU</title></Helmet>
      <div className="space-y-4 p-4 md:p-6">
        <div>
          <h1 className="flex items-center gap-2 text-2xl font-bold tracking-tight"><RefreshCw className="h-6 w-6" /> Recálculos</h1>
          <p className="text-sm text-muted-foreground">
            Atualize na hora scores, RFM, alertas, metas e previsões. Tudo aqui age só sobre a sua carteira e já roda sozinho nas rotinas automáticas.
          </p>
        </div>
        <Tabs defaultValue="scores">
          <TabsList>
            <TabsTrigger value="scores">Scores e RFM</TabsTrigger>
            <TabsTrigger value="contatos">Contatos e alertas</TabsTrigger>
            <TabsTrigger value="metas">Metas e previsão</TabsTrigger>
          </TabsList>
          <TabsContent value="scores" className="mt-4"><PainelScores /></TabsContent>
          <TabsContent value="contatos" className="mt-4"><PainelContatos /></TabsContent>
          <TabsContent value="metas" className="mt-4"><PainelMetas /></TabsContent>
        </Tabs>
      </div>
    </>
  );
}
