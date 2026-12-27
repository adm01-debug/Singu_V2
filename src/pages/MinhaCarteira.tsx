import { Helmet } from 'react-helmet-async';
import { PesquisaExistenciaCard } from '@/components/carteira/PesquisaExistenciaCard';
import { AlertasCarteiraCard } from '@/components/carteira/AlertasCarteiraCard';
import { MinhaCarteiraTabela } from '@/components/carteira/MinhaCarteiraTabela';
import { SituacaoReceitaCard } from '@/components/carteira/SituacaoReceitaCard';
import { useRBAC } from '@/hooks/useRBAC';

/** Carteira do vendedor: pesquisa de existência, alertas (saída e primeiro contato) e as 20 protegidas. */
export default function MinhaCarteira() {
  const { hasRole } = useRBAC();
  const visaoGestor = hasRole('admin') || hasRole('manager');

  return (
    <>
      <Helmet>
        <title>Minha carteira | SINGU</title>
        <meta name="description" content="Pesquisa de existência de empresa, alertas da carteira e empresas protegidas do rodízio." />
      </Helmet>
      <div className="container mx-auto max-w-6xl space-y-6 px-4 py-6">
        <div>
          <h1 className="text-2xl font-bold text-foreground">Minha carteira</h1>
          <p className="text-sm text-muted-foreground">
            Antes de cadastrar, pesquise se a empresa já existe. Acompanhe quem está para sair da sua carteira e
            proteja as que você está negociando.
          </p>
        </div>
        <PesquisaExistenciaCard />
        <AlertasCarteiraCard visaoGestor={visaoGestor} />
        <SituacaoReceitaCard visaoGestor={visaoGestor} />
        <MinhaCarteiraTabela />
      </div>
    </>
  );
}
