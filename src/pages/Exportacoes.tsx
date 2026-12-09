import { Helmet } from 'react-helmet-async';
import { FileDown } from 'lucide-react';
import { Tabs, TabsContent, TabsList, TabsTrigger } from '@/components/ui/tabs';
import { PainelAuditoria } from '@/components/exportacoes/PainelAuditoria';
import { PainelExportar } from '@/components/exportacoes/PainelExportar';

export default function Exportacoes() {
  return (
    <>
      <Helmet><title>Exportações e auditoria | SINGU</title></Helmet>
      <div className="space-y-4 p-4 md:p-6">
        <div>
          <h1 className="flex items-center gap-2 text-2xl font-bold tracking-tight"><FileDown className="h-6 w-6" /> Exportações e auditoria</h1>
          <p className="text-sm text-muted-foreground">
            Baixe empresas, contatos, negócios e interações em CSV ou JSON, e consulte quem alterou o quê. Você só exporta o que as suas permissões já permitem ver.
          </p>
        </div>
        <Tabs defaultValue="exportar">
          <TabsList>
            <TabsTrigger value="exportar">Exportar dados</TabsTrigger>
            <TabsTrigger value="auditoria">Auditoria</TabsTrigger>
          </TabsList>
          <TabsContent value="exportar" className="mt-4"><PainelExportar /></TabsContent>
          <TabsContent value="auditoria" className="mt-4"><PainelAuditoria /></TabsContent>
        </Tabs>
      </div>
    </>
  );
}
