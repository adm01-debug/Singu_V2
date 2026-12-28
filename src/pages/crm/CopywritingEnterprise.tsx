 import { Helmet } from 'react-helmet-async';
 import { Tabs, TabsContent, TabsList, TabsTrigger } from '@/components/ui/tabs';
 import { Wand2, BarChart3, Layers } from 'lucide-react';
 import { CopyAnalyzer } from '@/components/crm/copywriting/CopyAnalyzer';
 import { SalesScriptGenerator } from '@/components/crm/copywriting/SalesScriptGenerator';
 import { PersuasionFrameworks } from '@/components/crm/copywriting/PersuasionFrameworks';
 
 export default function CopywritingEnterprise() {
   return (
     <div className="container max-w-7xl py-6 space-y-6">
       <Helmet>
         <title>Copywriting — SINGU</title>
         <meta name="description" content="Checklist de copy, modelos de script por perfil DISC/VAK e prévias por canal." />
       </Helmet>
 
       <div className="flex flex-col md:flex-row md:items-center justify-between gap-4 border-b pb-6">
         <div className="space-y-1">
           <h1 className="text-3xl font-bold tracking-tight bg-gradient-to-r from-primary to-primary/60 bg-clip-text text-transparent">
             Copywriting & Sales Tools
           </h1>
           <p className="text-muted-foreground">
             Checklist de copy e modelos de script por perfil comportamental.
           </p>
         </div>
       </div>
 
       <Tabs defaultValue="analyzer" className="space-y-6">
         <TabsList className="bg-muted/50 p-1">
           <TabsTrigger value="analyzer" className="gap-2">
             <BarChart3 className="w-4 h-4" /> Checklist de copy
           </TabsTrigger>
           <TabsTrigger value="scripts" className="gap-2">
             <Wand2 className="w-4 h-4" /> Modelos de script
           </TabsTrigger>
           <TabsTrigger value="frameworks" className="gap-2">
             <Layers className="w-4 h-4" /> Frameworks de Persuasão
           </TabsTrigger>
         </TabsList>
 
         <TabsContent value="analyzer" className="space-y-4 animate-in fade-in-50 duration-500">
           <CopyAnalyzer />
         </TabsContent>
 
         <TabsContent value="scripts" className="space-y-4 animate-in fade-in-50 duration-500">
           <SalesScriptGenerator />
         </TabsContent>
 
          <TabsContent value="frameworks" className="space-y-4 animate-in fade-in-50 duration-500">
            <PersuasionFrameworks />
          </TabsContent>
 
       </Tabs>
     </div>
   );
 }