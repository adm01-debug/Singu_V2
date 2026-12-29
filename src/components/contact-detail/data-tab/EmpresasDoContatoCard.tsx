import { useState } from 'react';
import { Link } from 'react-router-dom';
import { Building2, X } from 'lucide-react';
import { Badge } from '@/components/ui/badge';
import { Button } from '@/components/ui/button';
import { Card, CardContent, CardHeader, CardTitle } from '@/components/ui/card';
import { Input } from '@/components/ui/input';
import { Label } from '@/components/ui/label';
import { Skeleton } from '@/components/ui/skeleton';
import { EntityPicker } from '@/components/cadastro/EntityPicker';
import { useEmpresasDoContato, useVincularContato } from '@/hooks/useEmpresaPapeis';
import { useEndEntityRelationship } from '@/hooks/useEntityRelationships';

/** Todas as empresas em que a pessoa atua: a principal do cadastro e as ligadas depois. */
export function EmpresasDoContatoCard({ contactId }: { contactId: string }) {
  const { data, isLoading, isError, refetch } = useEmpresasDoContato(contactId);
  const vincular = useVincularContato(contactId);
  const encerrar = useEndEntityRelationship();
  const [empresa, setEmpresa] = useState<{ id: string; label: string } | null>(null);
  const [cargo, setCargo] = useState('');

  const salvar = () => {
    if (!empresa) return;
    vincular.mutate({ companyId: empresa.id, cargo }, { onSuccess: () => { setEmpresa(null); setCargo(''); } });
  };

  return (
    <Card>
      <CardHeader className="pb-3">
        <CardTitle className="flex items-center gap-2 text-sm font-medium"><Building2 className="h-4 w-4" />Empresas em que atua</CardTitle>
      </CardHeader>
      <CardContent className="space-y-3">
        {isLoading && <Skeleton className="h-12 w-full" />}
        {isError && (
          <div role="alert" className="flex items-center gap-3 text-sm text-destructive">
            Não foi possível carregar as empresas.
            <Button size="sm" variant="outline" onClick={() => void refetch()}>Tentar de novo</Button>
          </div>
        )}
        {data?.length === 0 && <p className="text-sm text-muted-foreground">Nenhuma empresa ligada a este contato.</p>}
        <ul className="space-y-1.5">
          {data?.map((e) => (
            <li key={e.vinculo_id ?? e.company_id} className="flex items-center gap-2 text-sm">
              {e.abre_ficha
                ? <Link to={`/empresas/${e.company_id}`} className="min-w-0 truncate text-primary hover:underline">{e.empresa}</Link>
                : <span className="min-w-0 truncate text-muted-foreground">{e.empresa}</span>}
              {e.cargo && <span className="truncate text-muted-foreground">{e.cargo}</span>}
              {e.principal && <Badge variant="secondary">Principal</Badge>}
              {e.vinculo_id && (
                <Button
                  size="icon" variant="ghost" className="ml-auto h-7 w-7 shrink-0"
                  aria-label={`Encerrar vínculo com ${e.empresa}`}
                  disabled={encerrar.isPending}
                  onClick={() => e.vinculo_id && encerrar.mutate(e.vinculo_id)}
                >
                  <X className="h-3.5 w-3.5" />
                </Button>
              )}
            </li>
          ))}
        </ul>
        <div className="space-y-2 border-t border-border pt-3">
          <EntityPicker label="Ligar a outra empresa" entityType="company" value={empresa} onChange={setEmpresa} disabledIds={(data ?? []).map((e) => e.company_id)} />
          <div className="space-y-1.5">
            <Label htmlFor="cargo-vinculo">Cargo nesta empresa</Label>
            <Input id="cargo-vinculo" value={cargo} maxLength={120} onChange={(ev) => setCargo(ev.target.value)} />
          </div>
          <Button size="sm" disabled={!empresa || vincular.isPending} onClick={salvar}>Ligar</Button>
        </div>
      </CardContent>
    </Card>
  );
}
