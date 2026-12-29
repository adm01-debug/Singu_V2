import { Helmet } from 'react-helmet-async';
import { Tabs, TabsContent, TabsList, TabsTrigger } from '@/components/ui/tabs';
import { ApelidosCard } from '@/components/qualidade-cadastro/ApelidosCard';
import { ImportarApelidosCard } from '@/components/qualidade-cadastro/ImportarApelidosCard';
import { RedesSociaisCard } from '@/components/qualidade-cadastro/RedesSociaisCard';
import { CnpjCard } from '@/components/qualidade-cadastro/CnpjCard';
import { EmpresaCard } from '@/components/qualidade-cadastro/EmpresaCard';
import { ContatoInteligenciaCard } from '@/components/qualidade-cadastro/ContatoInteligenciaCard';
import { SlaViolacoesCard } from '@/components/qualidade-cadastro/SlaViolacoesCard';
import { PrevisaoMetasCard } from '@/components/qualidade-cadastro/PrevisaoMetasCard';

export default function QualidadeCadastro() {
  return (
    <div className="space-y-6">
      <Helmet>
        <title>Qualidade do cadastro | SINGU</title>
      </Helmet>
      <div>
        <h1 className="text-2xl font-bold">Qualidade do cadastro</h1>
        <p className="text-muted-foreground">
          Corrija apelidos, redes sociais, tags e localização, prepare contatos e acompanhe SLA, previsão e metas.
        </p>
      </div>
      <Tabs defaultValue="apelidos" className="space-y-4">
        <TabsList className="flex-wrap">
          <TabsTrigger value="apelidos">Apelidos</TabsTrigger>
          <TabsTrigger value="redes">Redes sociais</TabsTrigger>
          <TabsTrigger value="empresas">Empresas</TabsTrigger>
          <TabsTrigger value="contatos">Preparar contato</TabsTrigger>
          <TabsTrigger value="operacao">SLA, previsão e metas</TabsTrigger>
        </TabsList>
        <TabsContent value="apelidos" className="space-y-4">
          <ApelidosCard />
          <ImportarApelidosCard />
        </TabsContent>
        <TabsContent value="redes">
          <RedesSociaisCard />
        </TabsContent>
        <TabsContent value="empresas" className="space-y-4">
          <CnpjCard />
          <EmpresaCard />
        </TabsContent>
        <TabsContent value="contatos">
          <ContatoInteligenciaCard />
        </TabsContent>
        <TabsContent value="operacao" className="space-y-4">
          <SlaViolacoesCard />
          <PrevisaoMetasCard />
        </TabsContent>
      </Tabs>
    </div>
  );
}
