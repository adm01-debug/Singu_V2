import { useState } from 'react';
import { Card, CardContent } from '@/components/ui/card';
import { Button } from '@/components/ui/button';
import { Input } from '@/components/ui/input';
import { Label } from '@/components/ui/label';
import { Loader2, Plus } from 'lucide-react';
import { useCriarProposta } from '@/hooks/useProposalActions';

interface Props {
  companyId: string;
  contactId?: string;
  dealId?: string;
}

const numero = (valor: string) => (valor.trim() === '' ? undefined : Number(valor));

export function NovaPropostaForm({ companyId, contactId, dealId }: Props) {
  const [titulo, setTitulo] = useState('');
  const [valor, setValor] = useState('');
  const [desconto, setDesconto] = useState('');
  const [validade, setValidade] = useState('30');
  const criar = useCriarProposta();

  const enviar = () => {
    criar.mutate(
      {
        companyId,
        contactId,
        dealId,
        titulo,
        valorTotal: numero(valor),
        descontoPercentual: numero(desconto),
        validadeDias: numero(validade),
      },
      {
        onSuccess: () => {
          setTitulo('');
          setValor('');
          setDesconto('');
          setValidade('30');
        },
      },
    );
  };

  return (
    <Card>
      <CardContent className="p-3 space-y-2">
        <div className="space-y-1">
          <Label htmlFor="nova-proposta-titulo" className="text-xs">Nova proposta</Label>
          <Input
            id="nova-proposta-titulo"
            value={titulo}
            onChange={(e) => setTitulo(e.target.value)}
            placeholder="Título da proposta"
            className="h-8 text-xs"
          />
        </div>
        <div className="grid grid-cols-3 gap-2">
          <div className="space-y-1">
            <Label htmlFor="nova-proposta-valor" className="text-[10px] text-muted-foreground">Valor (R$)</Label>
            <Input id="nova-proposta-valor" type="number" min={0} step="0.01" value={valor}
              onChange={(e) => setValor(e.target.value)} placeholder="0,00" className="h-8 text-xs" />
          </div>
          <div className="space-y-1">
            <Label htmlFor="nova-proposta-desconto" className="text-[10px] text-muted-foreground">Desconto (%)</Label>
            <Input id="nova-proposta-desconto" type="number" min={0} max={100} step="0.01" value={desconto}
              onChange={(e) => setDesconto(e.target.value)} placeholder="0" className="h-8 text-xs" />
          </div>
          <div className="space-y-1">
            <Label htmlFor="nova-proposta-validade" className="text-[10px] text-muted-foreground">Validade (dias)</Label>
            <Input id="nova-proposta-validade" type="number" min={1} step="1" value={validade}
              onChange={(e) => setValidade(e.target.value)} className="h-8 text-xs" />
          </div>
        </div>
        <Button size="sm" className="w-full" onClick={enviar} disabled={criar.isPending}>
          {criar.isPending
            ? <><Loader2 className="h-3.5 w-3.5 mr-1 animate-spin" /> Criando...</>
            : <><Plus className="h-3.5 w-3.5 mr-1" /> Criar rascunho</>}
        </Button>
      </CardContent>
    </Card>
  );
}
