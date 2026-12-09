import { useState } from 'react';
import { Plus } from 'lucide-react';
import { Button } from '@/components/ui/button';
import { Input } from '@/components/ui/input';
import { Select, SelectContent, SelectItem, SelectTrigger, SelectValue } from '@/components/ui/select';
import { useAcoesAgenda, useProdutosAtivos, validarItem } from '@/hooks/useCompanyAgenda';

export function CompanyDealItemForm({ dealId, companyId }: { dealId: string; companyId: string }) {
  const [aberto, setAberto] = useState(false);
  const { data: produtos = [] } = useProdutosAtivos(aberto);
  const { adicionarItem } = useAcoesAgenda(companyId);
  const [produto, setProduto] = useState('');
  const [item, setItem] = useState({ quantidade: '1', preco: '', desconto: '' });
  const [tocado, setTocado] = useState(false);
  const erro = tocado ? validarItem(produto, item) : null;

  if (!aberto) return <Button size="sm" variant="ghost" onClick={() => setAberto(true)}><Plus className="mr-1 h-4 w-4" /> Adicionar item</Button>;

  const salvar = () => {
    setTocado(true);
    if (validarItem(produto, item)) return;
    adicionarItem.mutate({ dealId, produtoId: produto, item }, { onSuccess: () => { setProduto(''); setItem({ quantidade: '1', preco: '', desconto: '' }); setTocado(false); setAberto(false); } });
  };

  return (
    <div className="space-y-1">
      <div className="flex flex-wrap gap-2">
        <Select value={produto} onValueChange={setProduto}>
          <SelectTrigger className="w-56"><SelectValue placeholder="Produto" /></SelectTrigger>
          <SelectContent>{produtos.map((p) => <SelectItem key={p.id} value={p.id}>{p.name}</SelectItem>)}</SelectContent>
        </Select>
        <Input className="w-20" inputMode="numeric" placeholder="Qtd" value={item.quantidade} onChange={(e) => setItem((i) => ({ ...i, quantidade: e.target.value }))} aria-label="Quantidade" />
        <Input className="w-28" inputMode="decimal" placeholder="Preço (opc.)" value={item.preco} onChange={(e) => setItem((i) => ({ ...i, preco: e.target.value }))} aria-label="Preço unitário" />
        <Input className="w-24" inputMode="decimal" placeholder="Desc. %" value={item.desconto} onChange={(e) => setItem((i) => ({ ...i, desconto: e.target.value }))} aria-label="Desconto percentual" />
        <Button size="sm" onClick={salvar} disabled={adicionarItem.isPending}>Adicionar</Button>
        <Button size="sm" variant="ghost" onClick={() => setAberto(false)}>Cancelar</Button>
      </div>
      {erro && <p className="text-xs text-destructive">{erro}</p>}
    </div>
  );
}
