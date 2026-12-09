import { useState } from 'react';
import { Boxes } from 'lucide-react';
import { Button } from '@/components/ui/button';
import { Card, CardContent, CardHeader, CardTitle } from '@/components/ui/card';
import { Input } from '@/components/ui/input';
import { Label } from '@/components/ui/label';
import { ResultadoRotina } from '@/components/admin/ResultadoRotina';
import { useExecutarRotina, useProdutosEstoque, validarEstoque } from '@/hooks/useSistemaAdmin';

export function AjusteEstoqueCard() {
  const executar = useExecutarRotina();
  const [termo, setTermo] = useState('');
  const [escolhido, setEscolhido] = useState<{ id: string; nome: string; estoque: number | null } | null>(null);
  const [variacao, setVariacao] = useState('');
  const [motivo, setMotivo] = useState('');
  const [tocado, setTocado] = useState(false);
  const { data: produtos = [], isFetching, isError } = useProdutosEstoque(escolhido ? '' : termo);
  const input = { produtoId: escolhido?.id ?? '', variacao, motivo };
  const erro = tocado ? validarEstoque(input) : null;

  const enviar = () => {
    setTocado(true);
    if (validarEstoque(input) || !escolhido) return;
    if (!window.confirm(`Ajustar o estoque de "${escolhido.nome}" em ${Number(variacao) > 0 ? '+' : ''}${variacao}?`)) return;
    executar.mutate({ acao: 'ajustar_estoque', produto_id: escolhido.id, variacao: Number(variacao), motivo: motivo.trim() },
      { onSuccess: () => { setVariacao(''); setMotivo(''); setTocado(false); } });
  };

  return (
    <Card>
      <CardHeader><CardTitle className="flex items-center gap-2 text-base"><Boxes className="h-4 w-4" /> Ajuste de estoque</CardTitle></CardHeader>
      <CardContent className="space-y-3">
        <div className="space-y-1">
          <Label htmlFor="es-prod">Produto (nome ou SKU)</Label>
          <Input id="es-prod" value={escolhido ? escolhido.nome : termo} onChange={(e) => { setTermo(e.target.value); setEscolhido(null); }} />
          {!escolhido && termo.trim().length >= 2 && (
            <ul className="max-h-40 overflow-auto rounded-md border bg-popover text-sm">
              {isFetching && <li className="px-2 py-1 text-muted-foreground">Buscando…</li>}
              {isError && <li className="px-2 py-1 text-destructive">Não foi possível buscar.</li>}
              {!isFetching && !isError && produtos.length === 0 && <li className="px-2 py-1 text-muted-foreground">Nada encontrado.</li>}
              {produtos.map((p) => (
                <li key={p.id}><button type="button" className="w-full px-2 py-1 text-left hover:bg-accent"
                  onClick={() => setEscolhido({ id: p.id, nome: p.name, estoque: p.stock_qty })}>{p.name} · estoque {p.stock_qty ?? 0}</button></li>
              ))}
            </ul>
          )}
        </div>
        <div className="grid gap-3 sm:grid-cols-3">
          <div className="space-y-1"><Label htmlFor="es-var">Variação (+ entra, − sai)</Label><Input id="es-var" inputMode="numeric" value={variacao} onChange={(e) => setVariacao(e.target.value)} /></div>
          <div className="space-y-1 sm:col-span-2"><Label htmlFor="es-mot">Motivo</Label><Input id="es-mot" value={motivo} onChange={(e) => setMotivo(e.target.value)} /></div>
        </div>
        {erro && <p className="text-xs text-destructive">{erro}</p>}
        <div className="flex justify-end"><Button size="sm" onClick={enviar} disabled={executar.isPending}>Ajustar estoque</Button></div>
        {executar.data && <ResultadoRotina nome="Ajuste de estoque" resultado={executar.data.resultado} ms={executar.data.ms} />}
      </CardContent>
    </Card>
  );
}
