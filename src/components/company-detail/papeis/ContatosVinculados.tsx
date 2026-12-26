import { Link } from 'react-router-dom';
import { useContatosVinculados } from '@/hooks/useEmpresaPapeis';

/** Contatos cuja empresa principal é outra, mas que também atendem esta. Sem vínculo, não ocupa espaço. */
export function ContatosVinculados({ companyId }: { companyId: string }) {
  const { data, isError } = useContatosVinculados(companyId);
  if (isError) return <p role="alert" className="text-xs text-destructive">Não foi possível carregar os contatos ligados a esta empresa.</p>;
  if (!data || data.length === 0) return null;
  return (
    <div className="border-t border-border pt-3">
      <p className="mb-1 text-xs font-semibold text-muted-foreground">Contatos de outras empresas que também atendem esta</p>
      <ul className="space-y-1 text-sm">
        {data.map((c) => (
          <li key={c.vinculo_id}>
            <Link to={`/contatos/${c.contact_id}`} className="text-primary hover:underline">{c.nome || 'Sem nome'}</Link>
            {c.cargo && <span className="text-muted-foreground"> · {c.cargo}</span>}
          </li>
        ))}
      </ul>
    </div>
  );
}
