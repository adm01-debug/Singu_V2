import { Helmet } from 'react-helmet-async';
import { Shuffle } from 'lucide-react';
import { Tabs, TabsContent, TabsList, TabsTrigger } from '@/components/ui/tabs';
import { RotacionarClienteCard } from '@/components/rodizio-acoes/RotacionarClienteCard';
import { VincularBitrixCard } from '@/components/rodizio-acoes/VincularBitrixCard';
import { ChaveGeralRodizioCard } from '@/components/rodizio-acoes/ChaveGeralRodizioCard';
import { TetosRodizioCard } from '@/components/rodizio-acoes/TetosRodizioCard';
import { DiagnosticoFuncoesCard } from '@/components/rodizio-acoes/DiagnosticoFuncoesCard';

export default function RodizioAcoes() {
  return (
    <>
      <Helmet><title>Ações do rodízio | SINGU</title></Helmet>
      <div className="mx-auto max-w-4xl space-y-4 p-4 md:p-6">
        <header className="space-y-1">
          <h1 className="flex items-center gap-2 text-2xl font-bold tracking-tight"><Shuffle className="h-6 w-6" /> Ações do rodízio</h1>
          <p className="text-sm text-muted-foreground">Chave geral do rodízio automático, rotação avulsa de clientes, vínculo de empresas ao Bitrix e diagnóstico das funções do banco. O rodízio em ondas fica em Rodízio de Carteira.</p>
        </header>
        <Tabs defaultValue="chave">
          <TabsList>
            <TabsTrigger value="chave">Chave geral</TabsTrigger>
            <TabsTrigger value="rotacao">Rotação avulsa</TabsTrigger>
            <TabsTrigger value="bitrix">Bitrix</TabsTrigger>
            <TabsTrigger value="diagnostico">Diagnóstico</TabsTrigger>
          </TabsList>
          <TabsContent value="chave" className="mt-4"><div className="space-y-4"><ChaveGeralRodizioCard /><TetosRodizioCard /></div></TabsContent>
          <TabsContent value="rotacao" className="mt-4"><RotacionarClienteCard /></TabsContent>
          <TabsContent value="bitrix" className="mt-4"><VincularBitrixCard /></TabsContent>
          <TabsContent value="diagnostico" className="mt-4"><DiagnosticoFuncoesCard /></TabsContent>
        </Tabs>
      </div>
    </>
  );
}
