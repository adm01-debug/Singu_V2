import { useState } from 'react';
import { Helmet } from 'react-helmet-async';
import { Truck } from 'lucide-react';
import { Tabs, TabsContent, TabsList, TabsTrigger } from '@/components/ui/tabs';
import { BuscaParceiros } from '@/components/parceiros-rotinas/BuscaParceiros';
import { FichaParceiroDialog } from '@/components/parceiros-rotinas/FichaParceiroDialog';
import { RecalculoEmLoteCard } from '@/components/parceiros-rotinas/RecalculoEmLoteCard';
import type { TipoParceiroRotina } from '@/hooks/parceirosRotinasRegras';

export default function ParceirosRotinas() {
  const [tipo, setTipo] = useState<TipoParceiroRotina>('fornecedor');
  const [fichaId, setFichaId] = useState<string | null>(null);

  return (
    <>
      <Helmet><title>Rotinas de parceiros | SINGU</title></Helmet>
      <div className="mx-auto max-w-6xl space-y-4 p-4 md:p-6">
        <header className="space-y-1">
          <h1 className="flex items-center gap-2 text-2xl font-bold tracking-tight"><Truck className="h-6 w-6" /> Rotinas de parceiros</h1>
          <p className="text-sm text-muted-foreground">Busca com filtros, ficha completa e recálculo de score de fornecedores e transportadoras. O recálculo é restrito a administradores.</p>
        </header>
        <Tabs value={tipo} onValueChange={(v) => { setTipo(v as TipoParceiroRotina); setFichaId(null); }}>
          <TabsList>
            <TabsTrigger value="fornecedor">Fornecedores</TabsTrigger>
            <TabsTrigger value="transportadora">Transportadoras</TabsTrigger>
          </TabsList>
          {(['fornecedor', 'transportadora'] as const).map((t) => (
            <TabsContent key={t} value={t} className="mt-4 space-y-6">
              <BuscaParceiros tipo={t} onAbrirFicha={setFichaId} />
              <RecalculoEmLoteCard tipo={t} />
            </TabsContent>
          ))}
        </Tabs>
        <FichaParceiroDialog tipo={tipo} parceiroId={fichaId} onClose={() => setFichaId(null)} />
      </div>
    </>
  );
}
