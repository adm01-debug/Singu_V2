import { useState } from 'react';
import { UserPlus } from 'lucide-react';
import { Badge } from '@/components/ui/badge';
import { Button } from '@/components/ui/button';
import { Card, CardContent, CardDescription, CardHeader, CardTitle } from '@/components/ui/card';
import { Label } from '@/components/ui/label';
import { Select, SelectContent, SelectItem, SelectTrigger, SelectValue } from '@/components/ui/select';
import { Skeleton } from '@/components/ui/skeleton';
import { EmpresaPicker } from '@/components/carteira-lote/EmpresaPicker';
import { dataLocalHoje, formatarDataBr } from '@/hooks/carteiraLoteRegras';
import { useUsuariosComercial, type EmpresaLite } from '@/hooks/useCarteiraLote';
import { useAtribuirSdr, useClienteDaEmpresa, useCriarCliente } from '@/hooks/useEstruturaComercial';

/** Cria o registro de cliente da empresa (com vendedor opcional) e atribui o SDR responsável. */
export function ClienteSdrCard() {
  const [empresa, setEmpresa] = useState<EmpresaLite | null>(null);
  const [vendedorId, setVendedorId] = useState('');
  const [sdrId, setSdrId] = useState('');
  const { data: usuarios = [], isLoading: carregandoUsuarios } = useUsuariosComercial();
  const { data: cliente, isLoading: carregandoCliente, isError } = useClienteDaEmpresa(empresa?.id ?? null);
  const criar = useCriarCliente();
  const atribuir = useAtribuirSdr();
  const hoje = dataLocalHoje();

  const vendedores = usuarios.filter((u) => u.is_vendedor);
  const sdrs = usuarios.filter((u) => u.is_sdr);
  const sdr = sdrs.find((u) => String(u.id) === sdrId);
  const nomeDe = (id: number | null) => usuarios.find((u) => u.id === id)?.name;

  return (
    <Card>
      <CardHeader className="pb-3">
        <CardTitle className="flex items-center gap-2 text-base"><UserPlus className="h-4 w-4" /> Cliente e SDR</CardTitle>
        <CardDescription>
          Transforme a empresa em cliente e defina o SDR que a trabalha. Cada troca de SDR fica no histórico do cliente.
        </CardDescription>
      </CardHeader>
      <CardContent className="space-y-3">
        <EmpresaPicker rotulo="Empresa" valor={empresa} onChange={(e) => { setEmpresa(e); setSdrId(''); }}
          disabled={criar.isPending || atribuir.isPending} />
        {empresa && carregandoCliente && <Skeleton className="h-16" />}
        {empresa && isError && <p className="text-sm text-destructive">Erro ao consultar o cliente desta empresa.</p>}

        {empresa && !carregandoCliente && !isError && !cliente && (
          <div className="space-y-3 rounded-md border p-3">
            <p className="text-sm">Esta empresa ainda não tem registro de cliente visível para você.</p>
            <div className="space-y-1.5">
              <Label>Vendedor (opcional)</Label>
              <Select value={vendedorId} onValueChange={setVendedorId} disabled={criar.isPending || carregandoUsuarios}>
                <SelectTrigger><SelectValue placeholder="Sem vendedor definido" /></SelectTrigger>
                <SelectContent>
                  {vendedores.map((v) => (
                    <SelectItem key={v.id} value={String(v.id)}>
                      {v.name}{v.afastado_ate && v.afastado_ate >= hoje ? ` (afastado até ${formatarDataBr(v.afastado_ate)})` : ''}
                    </SelectItem>
                  ))}
                </SelectContent>
              </Select>
            </div>
            <Button type="button" disabled={criar.isPending}
              onClick={() => criar.mutate({ empresaId: empresa.id, vendedorId: vendedorId ? Number(vendedorId) : null })}>
              {criar.isPending ? 'Criando...' : 'Criar cliente'}
            </Button>
          </div>
        )}

        {empresa && cliente && (
          <div className="space-y-3 rounded-md border p-3">
            <div className="flex flex-wrap items-center gap-2 text-sm">
              <Badge variant="secondary">Vendedor: {nomeDe(cliente.vendedor_id) ?? 'não definido'}</Badge>
              <Badge variant="secondary">SDR atual: {cliente.sdr_nome ?? 'não definido'}</Badge>
            </div>
            <div className="space-y-1.5">
              <Label>Novo SDR</Label>
              <Select value={sdrId} onValueChange={setSdrId} disabled={atribuir.isPending || carregandoUsuarios}>
                <SelectTrigger><SelectValue placeholder="Escolha o SDR" /></SelectTrigger>
                <SelectContent>
                  {sdrs.map((u) => <SelectItem key={u.id} value={String(u.id)}>{u.name}</SelectItem>)}
                </SelectContent>
              </Select>
            </div>
            <Button type="button" disabled={atribuir.isPending || !sdr}
              onClick={() => atribuir.mutate({ customerId: cliente.id, sdrId: sdr?.id ?? null, sdrNome: sdr?.name ?? null }, { onSuccess: () => setSdrId('') })}>
              {atribuir.isPending ? 'Atribuindo...' : 'Atribuir SDR'}
            </Button>
          </div>
        )}
      </CardContent>
    </Card>
  );
}
