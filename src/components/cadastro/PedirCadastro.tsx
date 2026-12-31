import { useState } from 'react';
import { Badge } from '@/components/ui/badge';
import { Button } from '@/components/ui/button';
import { Input } from '@/components/ui/input';
import { Label } from '@/components/ui/label';
import { Select, SelectContent, SelectItem, SelectTrigger, SelectValue } from '@/components/ui/select';
import { Textarea } from '@/components/ui/textarea';
import { PAPEIS_EMPRESA, PAPEL_ROTULO, type PapelEmpresa } from '@/hooks/useEmpresaPapeis';
import { useMeusPedidos, usePedirCadastro, type PedidoDeCadastro } from '@/hooks/usePedidoDeCadastro';

const SITUACAO: Record<string, { texto: string; cor: 'secondary' | 'default' | 'destructive' }> = {
  pendente: { texto: 'Esperando aprovação', cor: 'secondary' },
  aprovada: { texto: 'Cadastrada', cor: 'default' },
  recusada: { texto: 'Recusada', cor: 'destructive' },
};

function MeusPedidos() {
  const pedidos = useMeusPedidos();
  if (pedidos.isLoading) return <p className="text-sm text-muted-foreground">Carregando os seus pedidos...</p>;
  if (pedidos.isError) {
    return (
      <p role="alert" className="text-sm text-destructive">
        Não foi possível carregar os seus pedidos.{' '}
        <Button size="sm" variant="link" onClick={() => void pedidos.refetch()}>Tentar de novo</Button>
      </p>
    );
  }
  const lista = pedidos.data ?? [];
  if (lista.length === 0) return <p className="text-sm text-muted-foreground">Você ainda não pediu nenhum cadastro.</p>;
  return (
    <ul className="divide-y">
      {lista.map((p) => (
        <li key={p.id} className="flex flex-wrap items-center gap-2 py-2 text-sm">
          <span className="font-medium">{p.nome}</span>
          <Badge variant={SITUACAO[p.status]?.cor ?? 'secondary'}>{SITUACAO[p.status]?.texto ?? p.status}</Badge>
          <span className="text-muted-foreground">{new Date(p.pedido_em).toLocaleDateString('pt-BR')}</span>
          {p.motivo && <span className="w-full text-muted-foreground">Motivo: {p.motivo}</span>}
        </li>
      ))}
    </ul>
  );
}

/** Quem não cuida do cadastro pede; admin, gestor ou Inteligência Comercial aprova na fila de revisão. */
export function PedirCadastro({ inicial }: { inicial?: Partial<PedidoDeCadastro> }) {
  const pedir = usePedirCadastro();
  const vazio = { nome: '', cnpj: '', email: '', motivo: '' };
  const [campos, setCampos] = useState({ ...vazio, nome: inicial?.nome ?? '', cnpj: inicial?.cnpj ?? '' });
  const [papel, setPapel] = useState<PapelEmpresa | ''>(inicial?.papel ?? '');
  const mudar = (campo: keyof typeof vazio) => (e: { target: { value: string } }) => setCampos((c) => ({ ...c, [campo]: e.target.value }));

  return (
    <div className="space-y-6">
      <form
        className="space-y-4"
        onSubmit={(e) => {
          e.preventDefault();
          if (!papel) return;
          pedir.mutate({ ...campos, papel }, { onSuccess: (r) => { if (r.status === 'success') setCampos(vazio); } });
        }}
      >
        <div>
          <h2 className="text-lg font-semibold">Pedir cadastro de empresa</h2>
          <p className="text-sm text-muted-foreground">Quem cuida do cadastro confere se a empresa já existe e aprova. Você é avisado nos dois casos.</p>
        </div>
        <div className="grid gap-4 sm:grid-cols-2">
          <div className="space-y-1.5 sm:col-span-2">
            <Label htmlFor="pedido-nome">Nome da empresa</Label>
            <Input id="pedido-nome" required minLength={2} maxLength={200} value={campos.nome} onChange={mudar('nome')} />
          </div>
          <div className="space-y-1.5">
            <Label htmlFor="pedido-papel">O que ela é para nós</Label>
            <Select value={papel} onValueChange={(v) => setPapel(v as PapelEmpresa)}>
              <SelectTrigger id="pedido-papel"><SelectValue placeholder="Escolha" /></SelectTrigger>
              <SelectContent>
                {PAPEIS_EMPRESA.map((p) => <SelectItem key={p} value={p}>{PAPEL_ROTULO[p]}</SelectItem>)}
              </SelectContent>
            </Select>
          </div>
          <div className="space-y-1.5">
            <Label htmlFor="pedido-cnpj">CNPJ (se souber)</Label>
            <Input id="pedido-cnpj" maxLength={20} value={campos.cnpj} onChange={mudar('cnpj')} />
          </div>
          <div className="space-y-1.5 sm:col-span-2">
            <Label htmlFor="pedido-email">E-mail da empresa (se souber)</Label>
            <Input id="pedido-email" type="email" maxLength={255} value={campos.email} onChange={mudar('email')} />
          </div>
          <div className="space-y-1.5 sm:col-span-2">
            <Label htmlFor="pedido-motivo">Para que precisa (opcional)</Label>
            <Textarea id="pedido-motivo" rows={2} maxLength={500} value={campos.motivo} onChange={mudar('motivo')} />
          </div>
        </div>
        <Button type="submit" disabled={!papel || !campos.nome.trim() || pedir.isPending}>{pedir.isPending ? 'Enviando...' : 'Pedir cadastro'}</Button>
      </form>
      <section aria-labelledby="meus-pedidos" className="space-y-2 border-t pt-4">
        <h3 id="meus-pedidos" className="text-sm font-semibold">Meus pedidos</h3>
        <MeusPedidos />
      </section>
    </div>
  );
}
