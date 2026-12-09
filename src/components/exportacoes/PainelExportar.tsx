import { CartaoExportacao } from '@/components/exportacoes/CartaoExportacao';
import { EXPORTACOES, type GrupoExportacao } from '@/hooks/exportacoesCatalogo';

const GRUPOS: GrupoExportacao[] = ['Empresas', 'Contatos', 'Negócios e interações', 'Uma empresa', 'Backup'];

export function PainelExportar() {
  return (
    <div className="space-y-6">
      {GRUPOS.map((g) => (
        <section key={g} className="space-y-3">
          <h2 className="text-lg font-semibold">{g}</h2>
          <div className="grid gap-3 lg:grid-cols-2">
            {EXPORTACOES.filter((e) => e.grupo === g).map((e) => <CartaoExportacao key={e.id} exportacao={e} />)}
          </div>
        </section>
      ))}
    </div>
  );
}
