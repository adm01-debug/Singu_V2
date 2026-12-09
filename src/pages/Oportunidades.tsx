import { Helmet } from 'react-helmet-async';
import { Tabs, TabsContent, TabsList, TabsTrigger } from '@/components/ui/tabs';
import { NovaOportunidadeDialog } from '@/components/oportunidades/NovaOportunidadeDialog';
import { ListaOportunidades } from '@/components/oportunidades/ListaOportunidades';
import { PerdaCompetitivaCard } from '@/components/oportunidades/PerdaCompetitivaCard';
import { CicloClienteCard } from '@/components/oportunidades/CicloClienteCard';

export default function Oportunidades() {
  return (
    <>
      <Helmet>
        <title>Oportunidades | SINGU</title>
      </Helmet>
      <div className="space-y-6 p-4 md:p-6">
        <div className="flex flex-col gap-3 sm:flex-row sm:items-center sm:justify-between">
          <div>
            <h1 className="text-2xl font-bold tracking-tight">Oportunidades</h1>
            <p className="text-sm text-muted-foreground">
              Oportunidades de venda, perdas para concorrentes e o ciclo de vida dos clientes.
            </p>
          </div>
          <NovaOportunidadeDialog />
        </div>
        <Tabs defaultValue="oportunidades">
          <TabsList>
            <TabsTrigger value="oportunidades">Oportunidades</TabsTrigger>
            <TabsTrigger value="perdas">Perdas para concorrentes</TabsTrigger>
            <TabsTrigger value="ciclo">Ciclo do cliente</TabsTrigger>
          </TabsList>
          <TabsContent value="oportunidades" className="mt-4">
            <ListaOportunidades />
          </TabsContent>
          <TabsContent value="perdas" className="mt-4">
            <PerdaCompetitivaCard />
          </TabsContent>
          <TabsContent value="ciclo" className="mt-4">
            <CicloClienteCard />
          </TabsContent>
        </Tabs>
      </div>
    </>
  );
}
