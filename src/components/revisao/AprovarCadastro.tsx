import { useState } from 'react';
import { Link } from 'react-router-dom';
import { AlertTriangle, Check } from 'lucide-react';
import { Badge } from '@/components/ui/badge';
import { Button } from '@/components/ui/button';
import { Input } from '@/components/ui/input';
import { useParecidas } from '@/hooks/usePedidoDeCadastro';

type Props = { pedidoId: string; ocupado: boolean; aoAprovar: (motivo?: string) => void };

/** Aprovar cria a empresa. Antes, quem aprova vê as parecidas; havendo alguma, diz por que esta é outra. */
export function AprovarCadastro({ pedidoId, ocupado, aoAprovar }: Props) {
  const parecidas = useParecidas(pedidoId, true);
  const [motivo, setMotivo] = useState('');

  if (parecidas.isLoading) return <p className="text-sm text-muted-foreground">Procurando empresas parecidas...</p>;
  if (parecidas.isError) {
    return (
      <p role="alert" className="text-sm text-destructive">
        Não foi possível conferir se a empresa já existe.{' '}
        <Button size="sm" variant="link" onClick={() => void parecidas.refetch()}>Tentar de novo</Button>
      </p>
    );
  }
  const lista = parecidas.data ?? [];
  if (lista.length === 0) {
    return (
      <div className="flex flex-wrap items-center gap-3 rounded-md border border-border p-2 text-sm">
        <span>Nenhuma empresa parecida por CNPJ, nome ou domínio do e-mail.</span>
        <Button size="sm" disabled={ocupado} onClick={() => aoAprovar()}><Check className="mr-1 h-4 w-4" /> Aprovar e cadastrar</Button>
      </div>
    );
  }
  return (
    <div className="space-y-2 rounded-md border border-warning/40 bg-warning/5 p-2 text-sm">
      <p className="flex items-center gap-1.5 font-medium">
        <AlertTriangle className="h-4 w-4 text-warning" aria-hidden="true" />
        {lista.length === 1 ? 'Já existe uma empresa parecida' : `Já existem ${lista.length} empresas parecidas`}
      </p>
      <ul className="divide-y">
        {lista.map((e) => (
          <li key={e.company_id} className="flex flex-wrap items-center gap-2 py-1.5">
            <Link to={`/empresas/${e.company_id}`} target="_blank" className="font-medium text-primary hover:underline">{e.nome}</Link>
            {[e.cnpj, e.papeis].filter(Boolean).map((t) => <span key={t} className="text-muted-foreground">{t}</span>)}
            {e.arquivada && <Badge variant="outline">Arquivada</Badge>}
            <span className="text-muted-foreground">parecida por: {(e.por ?? []).join(', ')}</span>
          </li>
        ))}
      </ul>
      <form className="flex flex-wrap items-center gap-2" onSubmit={(ev) => { ev.preventDefault(); aoAprovar(motivo.trim()); }}>
        <Input
          value={motivo} maxLength={1000} onChange={(ev) => setMotivo(ev.target.value)} className="h-9 max-w-md text-sm"
          placeholder="Por que não é nenhuma destas? Ex.: é a filial de Curitiba" aria-label="Por que não é nenhuma das parecidas"
        />
        <Button type="submit" size="sm" disabled={motivo.trim().length < 3 || ocupado}>É outra: cadastrar</Button>
      </form>
    </div>
  );
}
