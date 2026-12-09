import { useState } from 'react';
import { Briefcase } from 'lucide-react';
import { Button } from '@/components/ui/button';
import { Card, CardContent, CardHeader, CardTitle } from '@/components/ui/card';
import { Input } from '@/components/ui/input';
import { Label } from '@/components/ui/label';
import { Switch } from '@/components/ui/switch';
import { Textarea } from '@/components/ui/textarea';
import { Skeleton } from '@/components/ui/skeleton';
import { Select, SelectContent, SelectItem, SelectTrigger, SelectValue } from '@/components/ui/select';
import { useVendedores } from '@/hooks/useBibliotecaRelatorios';
import {
  CANAIS_FEEDBACK, useAcoesComerciais, useVendedorDaEmpresa, validarCompra, validarFeedback,
} from '@/hooks/useCompanyCommercialActions';

const brl = (v: number | null) => (v ?? 0).toLocaleString('pt-BR', { style: 'currency', currency: 'BRL' });

export function CompanyCommercialActionsCard({ companyId }: { companyId: string }) {
  const { data: cliente, isLoading, isError, refetch } = useVendedorDaEmpresa(companyId);
  const { data: vendedores = [] } = useVendedores();
  const { atribuir, ativar, comprar, feedback } = useAcoesComerciais(companyId);
  const [valor, setValor] = useState('');
  const [pedido, setPedido] = useState('');
  const [compraTocada, setCompraTocada] = useState(false);
  const [nota, setNota] = useState('');
  const [texto, setTexto] = useState('');
  const [canal, setCanal] = useState('telefone');
  const [fbTocado, setFbTocado] = useState(false);

  const erroCompra = compraTocada ? validarCompra(valor) : null;
  const notaNum = nota ? Number(nota) : null;
  const erroFb = fbTocado ? validarFeedback(notaNum, texto) : null;

  const registrarCompra = () => {
    setCompraTocada(true);
    if (validarCompra(valor)) return;
    comprar.mutate({ valor, pedido }, { onSuccess: () => { setValor(''); setPedido(''); setCompraTocada(false); } });
  };
  const registrarFeedback = () => {
    setFbTocado(true);
    if (validarFeedback(notaNum, texto)) return;
    feedback.mutate({ nota: notaNum, texto, canal, categoria: '' }, { onSuccess: () => { setNota(''); setTexto(''); setFbTocado(false); } });
  };

  return (
    <Card>
      <CardHeader><CardTitle className="flex items-center gap-2 text-base"><Briefcase className="h-4 w-4" /> Relacionamento comercial</CardTitle></CardHeader>
      <CardContent className="space-y-5">
        {isLoading && <Skeleton className="h-24 w-full" />}
        {isError && <p className="text-sm text-destructive">Não foi possível carregar os dados comerciais. <button className="underline" onClick={() => refetch()}>Tentar de novo</button></p>}
        {!isLoading && !isError && !cliente && (
          <p className="text-sm text-muted-foreground">Esta empresa ainda não é cliente: não há carteira, compras ou ativação para gerir. Registre feedback abaixo mesmo assim.</p>
        )}
        {cliente && (
          <div className="grid gap-4 sm:grid-cols-2">
            <div className="space-y-1">
              <Label>Vendedor responsável</Label>
              <Select value={cliente.vendedor_id != null ? String(cliente.vendedor_id) : ''} disabled={atribuir.isPending}
                onValueChange={(v) => atribuir.mutate(Number(v))}>
                <SelectTrigger><SelectValue placeholder="Sem vendedor" /></SelectTrigger>
                <SelectContent>{vendedores.map((v) => <SelectItem key={v.id} value={String(v.id)}>{v.nome}</SelectItem>)}</SelectContent>
              </Select>
            </div>
            <div className="space-y-1">
              <Label htmlFor="cli-ativo">Cliente ativado</Label>
              <div className="flex items-center gap-2">
                <Switch id="cli-ativo" checked={!!cliente.cliente_ativado} disabled={ativar.isPending} onCheckedChange={(c) => ativar.mutate(c)} />
                <span className="text-xs text-muted-foreground">{brl(cliente.valor_total_compras)} em {cliente.total_pedidos ?? 0} pedido(s)</span>
              </div>
            </div>
          </div>
        )}

        {cliente && (
          <div className="space-y-2">
            <Label>Registrar compra</Label>
            <div className="flex flex-wrap gap-2">
              <Input className="w-40" inputMode="decimal" placeholder="Valor (R$)" value={valor} onChange={(e) => setValor(e.target.value)} aria-invalid={!!erroCompra} />
              <Input className="w-48" placeholder="Nº do pedido (opcional)" value={pedido} onChange={(e) => setPedido(e.target.value)} />
              <Button size="sm" onClick={registrarCompra} disabled={comprar.isPending}>Registrar</Button>
            </div>
            {erroCompra && <p className="text-xs text-destructive">{erroCompra}</p>}
          </div>
        )}

        <div className="space-y-2">
          <Label>Feedback do cliente</Label>
          <div className="flex flex-wrap gap-2">
            <Select value={nota || 'sem'} onValueChange={(v) => setNota(v === 'sem' ? '' : v)}>
              <SelectTrigger className="w-36"><SelectValue /></SelectTrigger>
              <SelectContent>
                <SelectItem value="sem">Sem nota</SelectItem>
                {[5, 4, 3, 2, 1].map((n) => <SelectItem key={n} value={String(n)}>{n} de 5</SelectItem>)}
              </SelectContent>
            </Select>
            <Select value={canal} onValueChange={setCanal}>
              <SelectTrigger className="w-40"><SelectValue /></SelectTrigger>
              <SelectContent>{CANAIS_FEEDBACK.map((c) => <SelectItem key={c.value} value={c.value}>{c.label}</SelectItem>)}</SelectContent>
            </Select>
          </div>
          <Textarea rows={2} placeholder="O que o cliente disse?" value={texto} onChange={(e) => setTexto(e.target.value)} aria-invalid={!!erroFb} />
          {erroFb && <p className="text-xs text-destructive">{erroFb}</p>}
          <div className="flex justify-end"><Button size="sm" variant="outline" onClick={registrarFeedback} disabled={feedback.isPending}>Salvar feedback</Button></div>
        </div>
      </CardContent>
    </Card>
  );
}
