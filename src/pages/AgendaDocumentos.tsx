import { Helmet } from 'react-helmet-async';
import { FolderKanban } from 'lucide-react';
import { Tabs, TabsContent, TabsList, TabsTrigger } from '@/components/ui/tabs';
import { AgendaPanel } from '@/components/agenda-documentos/AgendaPanel';
import { AlertasAvisosPanel } from '@/components/agenda-documentos/AlertasAvisosPanel';
import { DocumentosPanel } from '@/components/agenda-documentos/DocumentosPanel';
import { ModelosPropostasPanel } from '@/components/agenda-documentos/ModelosPropostasPanel';
import { AtividadePanel } from '@/components/agenda-documentos/AtividadePanel';
import { NpsPanel } from '@/components/agenda-documentos/NpsPanel';
import { CustoIaPanel } from '@/components/agenda-documentos/CustoIaPanel';

export default function AgendaDocumentos() {
  return (
    <>
      <Helmet><title>Agenda e documentos | SINGU</title></Helmet>
      <div className="mx-auto max-w-4xl space-y-4 p-4 md:p-6">
        <header className="space-y-1">
          <h1 className="flex items-center gap-2 text-2xl font-bold tracking-tight"><FolderKanban className="h-6 w-6" /> Agenda e documentos</h1>
          <p className="text-sm text-muted-foreground">Compromissos, alertas, documentos por link, modelos de mensagem, atividades, NPS e estimativa de custo de IA.</p>
        </header>
        <Tabs defaultValue="agenda">
          <TabsList className="flex h-auto flex-wrap justify-start">
            <TabsTrigger value="agenda">Agenda</TabsTrigger>
            <TabsTrigger value="alertas">Alertas e avisos</TabsTrigger>
            <TabsTrigger value="documentos">Documentos</TabsTrigger>
            <TabsTrigger value="modelos">Modelos e propostas</TabsTrigger>
            <TabsTrigger value="atividade">Atividade e NPS</TabsTrigger>
            <TabsTrigger value="custo">Custo de IA</TabsTrigger>
          </TabsList>
          <TabsContent value="agenda" className="mt-4"><AgendaPanel /></TabsContent>
          <TabsContent value="alertas" className="mt-4"><AlertasAvisosPanel /></TabsContent>
          <TabsContent value="documentos" className="mt-4"><DocumentosPanel /></TabsContent>
          <TabsContent value="modelos" className="mt-4"><ModelosPropostasPanel /></TabsContent>
          <TabsContent value="atividade" className="mt-4 space-y-4"><AtividadePanel /><NpsPanel /></TabsContent>
          <TabsContent value="custo" className="mt-4"><CustoIaPanel /></TabsContent>
        </Tabs>
      </div>
    </>
  );
}
