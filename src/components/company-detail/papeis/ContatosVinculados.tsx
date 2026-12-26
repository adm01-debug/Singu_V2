import { Link } from 'react-router-dom';
import { useContatosVinculados } from '@/hooks/useEmpresaPapeis';

/**
 * Contatos cuja empresa principal é outra, mas que também atendem esta. O banco só entrega nome, cargo, empresa e
 * contato comercial; a ficha completa abre para quem tem acesso próprio ao contato. Sem vínculo, não ocupa espaço.
 */
export function ContatosVinculados({ companyId }: { companyId: string }) {
  const { data, isError } = useContatosVinculados(companyId);
  if (isError) return <p role="alert" className="text-xs text-destructive">Não foi possível carregar os contatos ligados a esta empresa.</p>;
  if (!data || data.length === 0) return null;
  return (
    <div className="border-t border-border pt-3">
      <p className="mb-1 text-xs font-semibold text-muted-foreground">Contatos de outras empresas que também atendem esta</p>
      <ul className="space-y-2 text-sm">
        {data.map((c) => {
          const nome = c.nome || 'Sem nome';
          const contato = [c.telefone, c.email].filter(Boolean).join(' · ');
          return (
            <li key={c.vinculo_id}>
              {c.abre_ficha
                ? <Link to={`/contatos/${c.contact_id}`} className="text-primary hover:underline">{nome}</Link>
                : <span className="font-medium">{nome}</span>}
              {c.cargo && <span className="text-muted-foreground"> · {c.cargo}</span>}
              {c.empresa && <span className="block text-xs text-muted-foreground">Também em {c.empresa}</span>}
              {contato && <span className="block break-all text-xs text-muted-foreground">{contato}</span>}
            </li>
          );
        })}
      </ul>
    </div>
  );
}
