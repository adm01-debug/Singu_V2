import { useState } from 'react';
import { Pencil, Trash2, UserPlus } from 'lucide-react';
import { Button } from '@/components/ui/button';
import { Card, CardContent, CardHeader, CardTitle } from '@/components/ui/card';
import { Input } from '@/components/ui/input';
import { Label } from '@/components/ui/label';
import { Skeleton } from '@/components/ui/skeleton';
import { Table, TableBody, TableCell, TableHead, TableHeader, TableRow } from '@/components/ui/table';
import { useClientesAvulsos, useClientesAvulsosActions, validarCliente, type ClienteAvulso, type ClienteInput } from '@/hooks/useClientesAvulsos';

const vazio: ClienteInput = { name: '', email: '', phone: '', company: '', total_value: '' };
const brl = (v: number) => v.toLocaleString('pt-BR', { style: 'currency', currency: 'BRL' });

export function ClientesAvulsosPanel() {
  const { data: clientes = [], isLoading, isError, refetch } = useClientesAvulsos();
  const { criar, atualizar, excluir } = useClientesAvulsosActions();
  const [form, setForm] = useState<ClienteInput>(vazio);
  const [editando, setEditando] = useState<string | null>(null);
  const [tocado, setTocado] = useState(false);
  const erro = tocado ? validarCliente(form) : null;
  const set = (k: keyof ClienteInput, v: string) => setForm((f) => ({ ...f, [k]: v }));

  const limpar = () => { setForm(vazio); setEditando(null); setTocado(false); };
  const salvar = () => {
    setTocado(true);
    if (validarCliente(form)) return;
    if (editando) atualizar.mutate({ id: editando, c: form }, { onSuccess: limpar });
    else criar.mutate(form, { onSuccess: limpar });
  };
  const editar = (c: ClienteAvulso) => {
    setEditando(c.id);
    setForm({ name: c.name, email: c.email ?? '', phone: c.phone ?? '', company: c.company ?? '', total_value: c.total_value ? String(c.total_value) : '' });
  };
  const apagar = (c: ClienteAvulso) => {
    const motivo = window.prompt(`Motivo da exclusão de ${c.name}:`);
    if (motivo) excluir.mutate({ id: c.id, motivo });
  };

  return (
    <div className="space-y-4">
      <Card>
        <CardHeader><CardTitle className="flex items-center gap-2 text-base"><UserPlus className="h-4 w-4" /> {editando ? 'Editar cliente' : 'Novo cliente'}</CardTitle></CardHeader>
        <CardContent className="space-y-3">
          <div className="grid gap-3 sm:grid-cols-2">
            <div className="space-y-1"><Label htmlFor="cl-nome">Nome</Label><Input id="cl-nome" value={form.name} onChange={(e) => set('name', e.target.value)} aria-invalid={!!erro} /></div>
            <div className="space-y-1"><Label htmlFor="cl-emp">Empresa</Label><Input id="cl-emp" value={form.company} onChange={(e) => set('company', e.target.value)} /></div>
            <div className="space-y-1"><Label htmlFor="cl-email">E-mail</Label><Input id="cl-email" type="email" value={form.email} onChange={(e) => set('email', e.target.value)} /></div>
            <div className="space-y-1"><Label htmlFor="cl-tel">Telefone</Label><Input id="cl-tel" value={form.phone} onChange={(e) => set('phone', e.target.value)} /></div>
            <div className="space-y-1"><Label htmlFor="cl-valor">Valor total (R$)</Label><Input id="cl-valor" inputMode="decimal" value={form.total_value} onChange={(e) => set('total_value', e.target.value)} /></div>
          </div>
          {erro && <p className="text-xs text-destructive">{erro}</p>}
          <div className="flex justify-end gap-2">
            {editando && <Button size="sm" variant="outline" onClick={limpar}>Cancelar</Button>}
            <Button size="sm" onClick={salvar} disabled={criar.isPending || atualizar.isPending}>{editando ? 'Salvar' : 'Cadastrar'}</Button>
          </div>
        </CardContent>
      </Card>

      {isLoading && <Skeleton className="h-24 w-full" />}
      {isError && <p className="text-sm text-destructive">Não foi possível carregar os clientes. <button className="underline" onClick={() => refetch()}>Tentar de novo</button></p>}
      {!isLoading && !isError && clientes.length === 0 && <Card><CardContent className="p-6 text-sm text-muted-foreground">Nenhum cliente avulso cadastrado.</CardContent></Card>}
      {clientes.length > 0 && (
        <Card>
          <Table>
            <TableHeader><TableRow><TableHead>Nome</TableHead><TableHead>Empresa</TableHead><TableHead>Contato</TableHead><TableHead className="text-right">Valor total</TableHead><TableHead className="text-right">Ações</TableHead></TableRow></TableHeader>
            <TableBody>
              {clientes.map((c) => (
                <TableRow key={c.id}>
                  <TableCell className="font-medium">{c.name}</TableCell>
                  <TableCell>{c.company || '—'}</TableCell>
                  <TableCell className="text-xs">{[c.email, c.phone].filter(Boolean).join(' · ') || '—'}</TableCell>
                  <TableCell className="text-right">{brl(c.total_value)}</TableCell>
                  <TableCell className="text-right">
                    <Button size="icon" variant="ghost" aria-label={`Editar ${c.name}`} onClick={() => editar(c)}><Pencil className="h-4 w-4" /></Button>
                    <Button size="icon" variant="ghost" aria-label={`Excluir ${c.name}`} onClick={() => apagar(c)}><Trash2 className="h-4 w-4 text-destructive" /></Button>
                  </TableCell>
                </TableRow>
              ))}
            </TableBody>
          </Table>
        </Card>
      )}
    </div>
  );
}
