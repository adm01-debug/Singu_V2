import { useState } from 'react';
import { UserCheck } from 'lucide-react';
import { Button } from '@/components/ui/button';
import { Card, CardContent, CardDescription, CardHeader, CardTitle } from '@/components/ui/card';
import { Select, SelectContent, SelectItem, SelectTrigger, SelectValue } from '@/components/ui/select';
import { useConfirmarPar, useFichasLivres, useLoginsSemFicha } from '@/hooks/useParLoginFicha';

type Login = NonNullable<ReturnType<typeof useLoginsSemFicha>['data']>['logins'][number];

function LinhaLogin({ login }: { login: Login }) {
  const [ficha, setFicha] = useState(login.ficha_id ? String(login.ficha_id) : '');
  const [outra, setOutra] = useState(!login.ficha_id);
  const fichas = useFichasLivres(outra);
  const confirmar = useConfirmarPar();
  return (
    <li className="flex flex-wrap items-center gap-2 py-3 text-sm">
      <div className="min-w-56">
        <p className="font-medium">{login.nome}</p>
        <p className="text-xs text-muted-foreground">
          {login.email} · {login.ultimo_acesso ? `entrou em ${new Date(login.ultimo_acesso).toLocaleDateString('pt-BR')}` : 'nunca entrou'}
        </p>
      </div>
      {outra ? (
        <Select value={ficha} onValueChange={setFicha}>
          <SelectTrigger className="w-64" aria-label={`Ficha de ${login.nome}`}><SelectValue placeholder={fichas.isError ? 'Não foi possível carregar as fichas' : 'Escolha a ficha'} /></SelectTrigger>
          <SelectContent>
            {(fichas.data ?? []).map((f) => <SelectItem key={f.id} value={String(f.id)}>{f.name ?? 'Sem nome'} ({f.id}){f.is_active ? '' : ', inativa'}</SelectItem>)}
          </SelectContent>
        </Select>
      ) : (
        <span>
          Ficha sugerida: <strong>{login.ficha_nome} ({login.ficha_id})</strong>
          <span className="text-muted-foreground">, {login.sugestao}{login.clientes ? `, ${login.clientes.toLocaleString('pt-BR')} clientes` : ''}</span>
        </span>
      )}
      <div className="ml-auto flex gap-2">
        {!outra && <Button size="sm" variant="ghost" onClick={() => { setOutra(true); setFicha(''); }}>É outra</Button>}
        <Button size="sm" disabled={!ficha || confirmar.isPending} aria-label={`Confirmar a ficha de ${login.nome}`} onClick={() => confirmar.mutate({ perfilId: login.perfil_id, fichaId: Number(ficha) })}>Confirmar</Button>
      </div>
    </li>
  );
}

/** Quem tem login e ainda não tem ficha ligada: sem isso a carteira da pessoa aparece vazia. O administrador confirma uma vez. */
export function LoginsSemFichaCard() {
  const { data, isError, refetch } = useLoginsSemFicha(true);
  if (isError) {
    return (
      <div role="alert" className="flex items-center justify-between gap-2 rounded-md border p-3 text-sm text-destructive">
        <span>Não foi possível ver os logins sem ficha.</span>
        <Button size="sm" variant="outline" onClick={() => void refetch()}>Tentar novamente</Button>
      </div>
    );
  }
  if (data?.faltaSegundoFator) return <p className="rounded-md border p-3 text-sm text-muted-foreground">Entre com o segundo fator para confirmar de quem é cada login.</p>;
  if (!data?.logins.length) return null;
  return (
    <Card>
      <CardHeader className="pb-2">
        <CardTitle className="flex items-center gap-2 text-base"><UserCheck className="h-4 w-4" /> De quem é este login? ({data.logins.length})</CardTitle>
        <CardDescription>Sem a ficha ligada, a pessoa entra e não vê a própria carteira. Ligar não ativa ninguém no rodízio.</CardDescription>
      </CardHeader>
      <CardContent>
        <ul className="divide-y">{data.logins.map((l) => <LinhaLogin key={l.perfil_id} login={l} />)}</ul>
      </CardContent>
    </Card>
  );
}
