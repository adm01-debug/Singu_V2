import { useState } from 'react';
import { AlertTriangle, Loader2, Search, Shuffle } from 'lucide-react';
import { Badge } from '@/components/ui/badge';
import { Button } from '@/components/ui/button';
import { Card, CardContent, CardDescription, CardHeader, CardTitle } from '@/components/ui/card';
import { Input } from '@/components/ui/input';
import { Label } from '@/components/ui/label';
import {
  AlertDialog, AlertDialogAction, AlertDialogCancel, AlertDialogContent, AlertDialogDescription, AlertDialogFooter, AlertDialogHeader, AlertDialogTitle,
} from '@/components/ui/alert-dialog';
import { ResultadoRotina } from '@/components/admin/ResultadoRotina';
import {
  AVISO_PROTECAO, MOTIVO_PADRAO, PAPEIS_RODIZIO, avaliarAvisosRotacao, useBuscarClientesRodizio, useEstadoRotacao, useRotacionarCliente, validarBusca, validarRotacao,
  type ClienteRodizio, type PapelRodizio,
} from '@/hooks/useRodizioAcoes';
import { formatarDataBr } from '@/lib/carteiraTextos';

function hojeIso(): string {
  const d = new Date();
  return `${d.getFullYear()}-${String(d.getMonth() + 1).padStart(2, '0')}-${String(d.getDate()).padStart(2, '0')}`;
}

export function RotacionarClienteCard() {
  const [termo, setTermo] = useState('');
  const [buscado, setBuscado] = useState('');
  const [cliente, setCliente] = useState<ClienteRodizio | null>(null);
  const [papel, setPapel] = useState<PapelRodizio>('closer');
  const [motivo, setMotivo] = useState(MOTIVO_PADRAO);
  const [confirmando, setConfirmando] = useState(false);
  const [tocado, setTocado] = useState(false);

  const busca = useBuscarClientesRodizio(buscado);
  const estado = useEstadoRotacao(cliente?.customerId ?? null);
  const rotacionar = useRotacionarCliente();

  const erroBusca = tocado ? validarBusca(termo) : null;
  const erroForm = cliente ? validarRotacao(cliente.customerId, papel, motivo) : 'Escolha o cliente que será rotacionado.';
  const avisos = cliente && !estado.isLoading ? avaliarAvisosRotacao(estado.data ?? null, papel, hojeIso()) : [];
  const atual = cliente ? (papel === 'sdr' ? cliente.sdrNome : cliente.vendedorNome) : null;

  const pesquisar = () => {
    setTocado(true);
    if (validarBusca(termo)) return;
    setBuscado(termo);
    setCliente(null);
    rotacionar.reset();
  };

  const executar = () => {
    if (!cliente || erroForm) return;
    setConfirmando(false);
    rotacionar.mutate({ customerId: cliente.customerId, papel, motivo });
  };

  return (
    <Card>
      <CardHeader>
        <CardTitle className="flex items-center gap-2 text-base"><Shuffle className="h-4 w-4" /> Rotacionar um cliente</CardTitle>
        <CardDescription>
          Passa um cliente para o próximo {PAPEIS_RODIZIO.sdr} ou {PAPEIS_RODIZIO.closer} elegível do rodízio (quem recebe é escolhido pelo banco: menor carga, fora afastados e lotados).
          O histórico da carteira e o evento do cliente são gravados. Somente administradores.
        </CardDescription>
      </CardHeader>
      <CardContent className="space-y-4">
        <div className="flex flex-wrap items-end gap-3">
          <div className="min-w-64 flex-1 space-y-1">
            <Label htmlFor="rot-busca">Empresa (nome ou CNPJ)</Label>
            <Input id="rot-busca" value={termo} onChange={(e) => setTermo(e.target.value)} onKeyDown={(e) => { if (e.key === 'Enter') pesquisar(); }} aria-invalid={!!erroBusca} />
          </div>
          <Button size="sm" variant="outline" onClick={pesquisar} disabled={busca.isLoading}>
            {busca.isLoading ? <Loader2 className="mr-1 h-4 w-4 animate-spin" /> : <Search className="mr-1 h-4 w-4" />}Buscar
          </Button>
        </div>
        {erroBusca && <p className="text-xs text-destructive">{erroBusca}</p>}
        {busca.isError && <p className="text-xs text-destructive">Não foi possível buscar. <Button variant="link" size="sm" className="h-auto p-0" onClick={busca.refetch}>Tentar de novo</Button></p>}
        {buscado && !busca.isLoading && !busca.isError && busca.clientes.length === 0 && (
          <p className="text-sm text-muted-foreground">{busca.empresasEncontradas === 0 ? 'Nenhuma empresa encontrada.' : 'As empresas encontradas não estão na carteira de clientes (ou você não tem acesso).'}</p>
        )}

        {busca.clientes.length > 0 && (
          <ul className="divide-y rounded-md border" aria-label="Clientes encontrados">
            {busca.clientes.map((c) => (
              <li key={c.customerId}>
                <button type="button" onClick={() => { setCliente(c); rotacionar.reset(); }} aria-pressed={cliente?.customerId === c.customerId}
                  className={`flex w-full flex-wrap items-center justify-between gap-2 p-3 text-left text-sm hover:bg-muted ${cliente?.customerId === c.customerId ? 'bg-muted' : ''}`}>
                  <span className="font-medium">{c.nome}</span>
                  <span className="text-xs text-muted-foreground">Closer: {c.vendedorNome ?? '—'} · SDR: {c.sdrNome ?? '—'}</span>
                </button>
              </li>
            ))}
          </ul>
        )}

        {cliente && (
          <div className="space-y-3 rounded-md border p-3">
            <p className="text-sm"><span className="font-medium">{cliente.nome}</span> · hoje com {PAPEIS_RODIZIO[papel]}: <strong>{atual ?? 'ninguém'}</strong></p>
            <div className="flex flex-wrap items-end gap-3">
              <div className="space-y-1">
                <Label htmlFor="rot-papel">Rodízio</Label>
                <select id="rot-papel" value={papel} onChange={(e) => setPapel(e.target.value as PapelRodizio)} disabled={rotacionar.isPending}
                  className="h-9 rounded-md border border-input bg-background px-3 text-sm">
                  <option value="closer">{PAPEIS_RODIZIO.closer}</option>
                  <option value="sdr">{PAPEIS_RODIZIO.sdr}</option>
                </select>
              </div>
              {papel === 'closer' && (
                <div className="space-y-1">
                  <Label htmlFor="rot-motivo">Motivo da entrada</Label>
                  <Input id="rot-motivo" className="w-56" value={motivo} onChange={(e) => setMotivo(e.target.value)} maxLength={80} />
                </div>
              )}
              <Button size="sm" onClick={() => setConfirmando(true)} disabled={rotacionar.isPending || !!erroForm || estado.isLoading}>
                {rotacionar.isPending ? <Loader2 className="mr-1 h-4 w-4 animate-spin" /> : <Shuffle className="mr-1 h-4 w-4" />}Rotacionar
              </Button>
            </div>
            {erroForm && <p className="text-xs text-destructive">{erroForm}</p>}

            {estado.isError && <p className="text-xs text-destructive">Não foi possível ler o estado do rodízio deste cliente.</p>}
            {estado.data && (
              <div className="flex flex-wrap gap-2 text-xs">
                <Badge variant="outline">Segmento: {estado.data.segmento}</Badge>
                <Badge variant="outline">Ciclo: {papel === 'sdr' ? estado.data.ciclo_sdr : estado.data.ciclo_closer}</Badge>
                <Badge variant="outline">Próxima rotação: {formatarDataBr(papel === 'sdr' ? estado.data.proxima_rotacao_sdr : estado.data.proxima_rotacao_closer)}</Badge>
                {estado.data.pool_frio && <Badge variant="warning">Pool frio</Badge>}
              </div>
            )}
            {avisos.length > 0 && (
              <ul className="space-y-1 text-xs text-warning" aria-label="Avisos">
                {avisos.map((a) => <li key={a} className="flex items-start gap-1"><AlertTriangle className="mt-0.5 h-3 w-3 shrink-0" />{a}</li>)}
              </ul>
            )}
          </div>
        )}

        {rotacionar.data && <ResultadoRotina nome="Rotação de cliente" resultado={rotacionar.data.resposta} ms={0} />}
      </CardContent>

      <AlertDialog open={confirmando} onOpenChange={setConfirmando}>
        <AlertDialogContent>
          <AlertDialogHeader>
            <AlertDialogTitle>Rotacionar {cliente?.nome}?</AlertDialogTitle>
            <AlertDialogDescription asChild>
              <div className="space-y-2 text-sm">
                <p>O cliente deixa {atual ?? 'o responsável atual'} e vai para o próximo {PAPEIS_RODIZIO[papel]} do rodízio. Fecha o histórico atual e abre um novo; não há botão de desfazer para uma rotação avulsa.</p>
                {avisos.length > 0 && <ul className="list-disc pl-5">{avisos.map((a) => <li key={a}>{a}</li>)}</ul>}
                <p className="font-medium">{AVISO_PROTECAO}</p>
              </div>
            </AlertDialogDescription>
          </AlertDialogHeader>
          <AlertDialogFooter>
            <AlertDialogCancel>Cancelar</AlertDialogCancel>
            <AlertDialogAction onClick={executar}>Rotacionar</AlertDialogAction>
          </AlertDialogFooter>
        </AlertDialogContent>
      </AlertDialog>
    </Card>
  );
}
