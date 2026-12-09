import { useState } from 'react';
import { Link2, Loader2, Search } from 'lucide-react';
import { Badge } from '@/components/ui/badge';
import { Button } from '@/components/ui/button';
import { Card, CardContent, CardDescription, CardHeader, CardTitle } from '@/components/ui/card';
import { Input } from '@/components/ui/input';
import { Label } from '@/components/ui/label';
import { useBuscarEmpresas, useVincularBitrix, validarBusca, validarVinculoBitrix, type EmpresaBusca } from '@/hooks/useRodizioAcoes';

export function VincularBitrixCard() {
  const [termo, setTermo] = useState('');
  const [buscado, setBuscado] = useState('');
  const [tocado, setTocado] = useState(false);
  const [empresa, setEmpresa] = useState<EmpresaBusca | null>(null);
  const [bitrixId, setBitrixId] = useState('');
  const [confirmouTroca, setConfirmouTroca] = useState(false);

  const busca = useBuscarEmpresas(buscado);
  const vincular = useVincularBitrix();
  const erroBusca = tocado ? validarBusca(termo) : null;
  const erroForm = empresa ? validarVinculoBitrix(empresa.id, bitrixId, empresa.bitrixId, confirmouTroca) : 'Escolha a empresa.';

  const pesquisar = () => {
    setTocado(true);
    if (validarBusca(termo)) return;
    setBuscado(termo);
    setEmpresa(null);
  };

  const gravar = () => {
    if (!empresa || erroForm) return;
    vincular.mutate({ empresaId: empresa.id, bitrixId, atual: empresa.bitrixId, confirmouTroca }, {
      onSuccess: (id) => { setEmpresa({ ...empresa, bitrixId: id }); setBitrixId(''); setConfirmouTroca(false); },
    });
  };

  return (
    <Card>
      <CardHeader>
        <CardTitle className="flex items-center gap-2 text-base"><Link2 className="h-4 w-4" /> Vincular empresa ao Bitrix</CardTitle>
        <CardDescription>
          Grava o ID da empresa no Bitrix24 no cadastro (a função não chama o Bitrix, só registra o vínculo). Cada ID só pode estar em uma empresa e você só altera empresas da sua carteira.
        </CardDescription>
      </CardHeader>
      <CardContent className="space-y-4">
        <div className="flex flex-wrap items-end gap-3">
          <div className="min-w-64 flex-1 space-y-1">
            <Label htmlFor="bx-busca">Empresa (nome ou CNPJ)</Label>
            <Input id="bx-busca" value={termo} onChange={(e) => setTermo(e.target.value)} onKeyDown={(e) => { if (e.key === 'Enter') pesquisar(); }} aria-invalid={!!erroBusca} />
          </div>
          <Button size="sm" variant="outline" onClick={pesquisar} disabled={busca.isLoading}>
            {busca.isLoading ? <Loader2 className="mr-1 h-4 w-4 animate-spin" /> : <Search className="mr-1 h-4 w-4" />}Buscar
          </Button>
        </div>
        {erroBusca && <p className="text-xs text-destructive">{erroBusca}</p>}
        {busca.isError && <p className="text-xs text-destructive">Não foi possível buscar empresas.</p>}
        {buscado && !busca.isLoading && !busca.isError && (busca.data ?? []).length === 0 && <p className="text-sm text-muted-foreground">Nenhuma empresa encontrada.</p>}

        {(busca.data ?? []).length > 0 && (
          <ul className="divide-y rounded-md border" aria-label="Empresas encontradas">
            {(busca.data ?? []).map((e) => (
              <li key={e.id}>
                <button type="button" onClick={() => { setEmpresa(e); setConfirmouTroca(false); }} aria-pressed={empresa?.id === e.id}
                  className={`flex w-full flex-wrap items-center justify-between gap-2 p-3 text-left text-sm hover:bg-muted ${empresa?.id === e.id ? 'bg-muted' : ''}`}>
                  <span className="font-medium">{e.nome}</span>
                  {e.bitrixId !== null ? <Badge variant="info">Bitrix {e.bitrixId}</Badge> : <Badge variant="muted">Sem vínculo</Badge>}
                </button>
              </li>
            ))}
          </ul>
        )}

        {empresa && (
          <div className="space-y-3 rounded-md border p-3">
            <p className="text-sm"><span className="font-medium">{empresa.nome}</span>{empresa.bitrixId !== null ? ` · ID atual no Bitrix: ${empresa.bitrixId}` : ' · ainda sem ID do Bitrix'}</p>
            <div className="flex flex-wrap items-end gap-3">
              <div className="space-y-1">
                <Label htmlFor="bx-id">ID no Bitrix</Label>
                <Input id="bx-id" className="w-40" inputMode="numeric" value={bitrixId} onChange={(e) => setBitrixId(e.target.value)} />
              </div>
              <Button size="sm" onClick={gravar} disabled={vincular.isPending || !!erroForm}>
                {vincular.isPending ? <Loader2 className="mr-1 h-4 w-4 animate-spin" /> : <Link2 className="mr-1 h-4 w-4" />}Vincular
              </Button>
            </div>
            {empresa.bitrixId !== null && (
              <label className="flex items-center gap-2 text-xs">
                <input type="checkbox" checked={confirmouTroca} onChange={(e) => setConfirmouTroca(e.target.checked)} />
                Confirmo a troca do ID atual ({empresa.bitrixId}) por um novo
              </label>
            )}
            {bitrixId && erroForm && <p className="text-xs text-destructive">{erroForm}</p>}
          </div>
        )}
      </CardContent>
    </Card>
  );
}
