import { useState } from 'react';
import { Helmet } from 'react-helmet-async';
import { ArrowRightLeft, Link2, Network, Unlink } from 'lucide-react';
import { Button } from '@/components/ui/button';
import { Card, CardContent, CardHeader, CardTitle } from '@/components/ui/card';
import { Checkbox } from '@/components/ui/checkbox';
import { Input } from '@/components/ui/input';
import { Label } from '@/components/ui/label';
import { Skeleton } from '@/components/ui/skeleton';
import { Select, SelectContent, SelectItem, SelectTrigger, SelectValue } from '@/components/ui/select';
import { AdminCamposModelos } from '@/components/admin/AdminCamposModelos';
import { useVendedores } from '@/hooks/useBibliotecaRelatorios';
import {
  TIPOS_GRUPO, useAcaoCarteira, useVinculosSdrCloser, validarGrupoNovo, type TipoGrupo, validarTransferencia, validarVinculo,
} from '@/hooks/useCarteiraAdmin';

function SelectVendedor({ valor, onChange, rotulo }: { valor: string; onChange: (v: string) => void; rotulo: string }) {
  const { data: vendedores = [] } = useVendedores();
  return (
    <div className="space-y-1">
      <Label>{rotulo}</Label>
      <Select value={valor} onValueChange={onChange}>
        <SelectTrigger><SelectValue placeholder="Selecione" /></SelectTrigger>
        <SelectContent>{vendedores.map((v) => <SelectItem key={v.id} value={String(v.id)}>{v.nome}</SelectItem>)}</SelectContent>
      </Select>
    </div>
  );
}

function TransferirCarteira() {
  const { data: vendedores = [] } = useVendedores();
  const transferir = useAcaoCarteira('Carteira transferida.');
  const [de, setDe] = useState('');
  const [para, setPara] = useState('');
  const [confirmou, setConfirmou] = useState(false);
  const [tocado, setTocado] = useState(false);
  const erro = tocado ? validarTransferencia(de, para, true, confirmou) : null;
  const nome = (id: string) => vendedores.find((v) => String(v.id) === id)?.nome ?? '';

  const enviar = () => {
    setTocado(true);
    if (validarTransferencia(de, para, true, confirmou)) return;
    transferir.mutate({ acao: 'transferir_carteira', de_vendedor_id: Number(de), para_vendedor_id: Number(para), confirmar_carteira_inteira: true },
      { onSuccess: () => { setConfirmou(false); setTocado(false); } });
  };

  return (
    <Card>
      <CardHeader><CardTitle className="flex items-center gap-2 text-base"><ArrowRightLeft className="h-4 w-4" /> Transferir carteira</CardTitle></CardHeader>
      <CardContent className="space-y-3">
        <div className="grid gap-3 sm:grid-cols-2">
          <SelectVendedor rotulo="De (vendedor atual)" valor={de} onChange={setDe} />
          <SelectVendedor rotulo="Para (novo vendedor)" valor={para} onChange={setPara} />
        </div>
        <label className="flex items-start gap-2 text-sm">
          <Checkbox checked={confirmou} onCheckedChange={(c) => setConfirmou(c === true)} />
          <span>Confirmo que toda a carteira{nome(de) ? ` de ${nome(de)}` : ''} passa para{nome(para) ? ` ${nome(para)}` : ' o destino'}. Esta ação muda o responsável de todos os clientes ativos.</span>
        </label>
        {erro && <p className="text-xs text-destructive">{erro}</p>}
        <div className="flex justify-end"><Button size="sm" onClick={enviar} disabled={transferir.isPending}>Transferir</Button></div>
      </CardContent>
    </Card>
  );
}

function VinculosSdrCloser() {
  const { data: vinculos = [], isLoading, isError, refetch } = useVinculosSdrCloser();
  const { data: vendedores = [] } = useVendedores();
  const vincular = useAcaoCarteira('Vínculo criado.');
  const encerrar = useAcaoCarteira('Vínculo encerrado.');
  const [sdr, setSdr] = useState('');
  const [closer, setCloser] = useState('');
  const [tocado, setTocado] = useState(false);
  const erro = tocado ? validarVinculo(sdr, closer) : null;
  const nome = (id: string) => vendedores.find((v) => String(v.id) === id)?.nome ?? '';

  const criar = () => {
    setTocado(true);
    if (validarVinculo(sdr, closer)) return;
    vincular.mutate({ acao: 'vincular_sdr_closer', sdr_id: Number(sdr), sdr_nome: nome(sdr), closer_id: Number(closer), closer_nome: nome(closer) },
      { onSuccess: () => { setSdr(''); setCloser(''); setTocado(false); } });
  };

  return (
    <Card>
      <CardHeader><CardTitle className="flex items-center gap-2 text-base"><Link2 className="h-4 w-4" /> Vínculos SDR ↔ closer</CardTitle></CardHeader>
      <CardContent className="space-y-3">
        <div className="grid gap-3 sm:grid-cols-2">
          <SelectVendedor rotulo="SDR" valor={sdr} onChange={setSdr} />
          <SelectVendedor rotulo="Closer" valor={closer} onChange={setCloser} />
        </div>
        {erro && <p className="text-xs text-destructive">{erro}</p>}
        <div className="flex justify-end"><Button size="sm" variant="outline" onClick={criar} disabled={vincular.isPending}>Vincular</Button></div>
        {isLoading && <Skeleton className="h-16 w-full" />}
        {isError && <p className="text-sm text-destructive">Não foi possível carregar os vínculos. <button className="underline" onClick={() => refetch()}>Tentar de novo</button></p>}
        {!isLoading && !isError && vinculos.length === 0 && <p className="text-sm text-muted-foreground">Nenhum vínculo ativo.</p>}
        <ul className="space-y-1">
          {vinculos.map((v) => (
            <li key={v.id} className="flex items-center justify-between rounded-md border px-3 py-2 text-sm">
              <span>{v.sdr_nome ?? `SDR ${v.sdr_id}`} → {v.closer_nome ?? `Closer ${v.closer_id}`}</span>
              <Button size="sm" variant="ghost" disabled={encerrar.isPending}
                onClick={() => encerrar.mutate({ acao: 'encerrar_vinculo_sdr_closer', sdr_id: v.sdr_id, closer_id: v.closer_id })}>
                <Unlink className="mr-1 h-4 w-4" /> Encerrar
              </Button>
            </li>
          ))}
        </ul>
      </CardContent>
    </Card>
  );
}

function NovoGrupoEconomico() {
  const criar = useAcaoCarteira('Grupo econômico criado.');
  const [nome, setNome] = useState('');
  const [tipo, setTipo] = useState('');
  const [tocado, setTocado] = useState(false);
  const erro = tocado ? validarGrupoNovo(nome, tipo) : null;

  const enviar = () => {
    setTocado(true);
    if (validarGrupoNovo(nome, tipo)) return;
    criar.mutate({ acao: 'criar_grupo_economico', nome: nome.trim(), tipo: tipo as TipoGrupo },
      { onSuccess: () => { setNome(''); setTipo(''); setTocado(false); } });
  };

  return (
    <Card>
      <CardHeader><CardTitle className="flex items-center gap-2 text-base"><Network className="h-4 w-4" /> Novo grupo econômico</CardTitle></CardHeader>
      <CardContent className="space-y-3">
        <div className="grid gap-3 sm:grid-cols-2">
          <div className="space-y-1"><Label htmlFor="ge-nome">Nome do grupo</Label><Input id="ge-nome" value={nome} onChange={(e) => setNome(e.target.value)} aria-invalid={!!erro} /></div>
          <div className="space-y-1"><Label>Tipo</Label>
            <Select value={tipo} onValueChange={setTipo}>
              <SelectTrigger><SelectValue placeholder="Selecione" /></SelectTrigger>
              <SelectContent>{Object.entries(TIPOS_GRUPO).map(([k, v]) => <SelectItem key={k} value={k}>{v}</SelectItem>)}</SelectContent>
            </Select></div>
        </div>
        {erro && <p className="text-xs text-destructive">{erro}</p>}
        <div className="flex justify-end"><Button size="sm" variant="outline" onClick={enviar} disabled={criar.isPending}>Criar grupo</Button></div>
      </CardContent>
    </Card>
  );
}

export default function AdminCarteira() {
  return (
    <>
      <Helmet><title>Carteira e estrutura comercial | SINGU</title></Helmet>
      <div className="mx-auto max-w-4xl space-y-4 p-4 md:p-6">
        <header className="space-y-1">
          <h1 className="text-2xl font-bold tracking-tight">Carteira e estrutura comercial</h1>
          <p className="text-sm text-muted-foreground">Ações restritas a administradores: mudam responsáveis e a estrutura da equipe de vendas.</p>
        </header>
        <TransferirCarteira />
        <VinculosSdrCloser />
        <NovoGrupoEconomico />
        <AdminCamposModelos />
      </div>
    </>
  );
}
