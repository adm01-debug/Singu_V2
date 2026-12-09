import { Helmet } from 'react-helmet-async';
import { Tabs, TabsContent, TabsList, TabsTrigger } from '@/components/ui/tabs';
import { ClienteSdrCard } from '@/components/carteira-lote/ClienteSdrCard';
import { GrupoEconomicoCard } from '@/components/carteira-lote/GrupoEconomicoCard';
import { HierarquiaCooperativaCard } from '@/components/carteira-lote/HierarquiaCooperativaCard';
import { LoteEmpresasCard } from '@/components/carteira-lote/LoteEmpresasCard';
import { MesclarEmpresasCard } from '@/components/carteira-lote/MesclarEmpresasCard';
import { RedistribuicaoCard } from '@/components/carteira-lote/RedistribuicaoCard';
import { TerritorioCard } from '@/components/carteira-lote/TerritorioCard';

/** Carteira em lote e estrutura: ações sobre várias empresas, redistribuição, mescla, território, grupos e SDR. */
export default function CarteiraLote() {
  return (
    <>
      <Helmet>
        <title>Carteira em lote | SINGU</title>
        <meta name="description" content="Ações em lote na carteira, redistribuição, mescla de duplicadas, territórios, grupos econômicos e SDR." />
      </Helmet>
      <div className="container mx-auto max-w-6xl space-y-6 px-4 py-6">
        <div>
          <h1 className="text-2xl font-bold text-foreground">Carteira em lote e estrutura</h1>
          <p className="text-sm text-muted-foreground">
            Altere várias empresas de uma vez e organize a estrutura da carteira. Toda ação em lote pede confirmação com a
            contagem; mesclar e redistribuir exigem digitar a palavra de confirmação.
          </p>
        </div>
        <Tabs defaultValue="lote" className="space-y-4">
          <TabsList className="flex h-auto flex-wrap justify-start">
            <TabsTrigger value="lote">Ações em lote</TabsTrigger>
            <TabsTrigger value="redistribuicao">Redistribuição</TabsTrigger>
            <TabsTrigger value="duplicadas">Duplicadas</TabsTrigger>
            <TabsTrigger value="territorio">Território</TabsTrigger>
            <TabsTrigger value="estrutura">Grupos e hierarquia</TabsTrigger>
            <TabsTrigger value="clientes">Cliente e SDR</TabsTrigger>
          </TabsList>
          <TabsContent value="lote"><LoteEmpresasCard /></TabsContent>
          <TabsContent value="redistribuicao"><RedistribuicaoCard /></TabsContent>
          <TabsContent value="duplicadas"><MesclarEmpresasCard /></TabsContent>
          <TabsContent value="territorio"><TerritorioCard /></TabsContent>
          <TabsContent value="estrutura" className="space-y-4">
            <GrupoEconomicoCard />
            <HierarquiaCooperativaCard />
          </TabsContent>
          <TabsContent value="clientes"><ClienteSdrCard /></TabsContent>
        </Tabs>
      </div>
    </>
  );
}
