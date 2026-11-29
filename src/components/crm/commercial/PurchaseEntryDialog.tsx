import { useState } from 'react';
import { useMutation, useQueryClient } from '@tanstack/react-query';
import { supabase } from '@/integrations/supabase/client';
import { useAuth } from '@/hooks/useAuth';
import { Button } from '@/components/ui/button';
import { Input } from '@/components/ui/input';
import { Label } from '@/components/ui/label';
import { toast } from 'sonner';
import {
  Dialog,
  DialogContent,
  DialogDescription,
  DialogFooter,
  DialogHeader,
  DialogTitle,
} from '@/components/ui/dialog';

interface Props {
  contactId: string;
  open: boolean;
  onOpenChange: (open: boolean) => void;
}

interface FormState {
  productName: string;
  productCategory: string;
  amount: string;
  quantity: string;
  purchaseDate: string;
  notes: string;
}

function today(): string {
  const now = new Date();
  const offset = now.getTimezoneOffset() * 60_000;
  return new Date(now.getTime() - offset).toISOString().slice(0, 10);
}

const EMPTY: FormState = {
  productName: '',
  productCategory: '',
  amount: '',
  quantity: '1',
  purchaseDate: today(),
  notes: '',
};

/**
 * Registra manualmente uma compra do contato em purchase_history.
 * A tabela nasceu só com leitura: a tela de histórico nunca recebia linha
 * porque nada no sistema escrevia nela.
 */
export function PurchaseEntryDialog({ contactId, open, onOpenChange }: Props) {
  const { user } = useAuth();
  const queryClient = useQueryClient();
  const [form, setForm] = useState<FormState>(EMPTY);

  const mutation = useMutation({
    mutationFn: async (state: FormState) => {
      if (!user) throw new Error('Sessão expirada. Entre novamente.');
      const amount = Number(state.amount.replace(',', '.'));
      if (!state.productName.trim()) throw new Error('Informe o produto.');
      if (!Number.isFinite(amount) || amount <= 0) throw new Error('Informe um valor maior que zero.');

      const quantity = Number(state.quantity || '1');
      const { error } = await supabase.from('purchase_history').insert({
        user_id: user.id,
        contact_id: contactId,
        product_name: state.productName.trim(),
        product_category: state.productCategory.trim() || null,
        amount,
        quantity: Number.isFinite(quantity) && quantity > 0 ? quantity : 1,
        purchase_date: state.purchaseDate || today(),
        notes: state.notes.trim() || null,
        currency: 'BRL',
      });
      if (error) throw error;
    },
    onSuccess: () => {
      queryClient.invalidateQueries({ queryKey: ['purchase-history-elite', contactId] });
      queryClient.invalidateQueries({ queryKey: ['purchase-patterns'] });
      toast.success('Compra registrada no histórico.');
      setForm(EMPTY);
      onOpenChange(false);
    },
    onError: (error: unknown) => {
      const message = error instanceof Error ? error.message : 'Falha ao registrar a compra.';
      toast.error(message);
    },
  });

  const update = (field: keyof FormState) => (event: React.ChangeEvent<HTMLInputElement>) =>
    setForm((prev) => ({ ...prev, [field]: event.target.value }));

  return (
    <Dialog open={open} onOpenChange={onOpenChange}>
      <DialogContent className="sm:max-w-md">
        <DialogHeader>
          <DialogTitle>Registrar compra</DialogTitle>
          <DialogDescription>
            A compra entra no histórico do contato e passa a alimentar o ciclo de recompra e as ofertas.
          </DialogDescription>
        </DialogHeader>

        <div className="space-y-3">
          <div className="space-y-1.5">
            <Label htmlFor="purchase-product">Produto</Label>
            <Input id="purchase-product" value={form.productName} onChange={update('productName')} placeholder="Caneca personalizada" />
          </div>
          <div className="space-y-1.5">
            <Label htmlFor="purchase-category">Categoria</Label>
            <Input id="purchase-category" value={form.productCategory} onChange={update('productCategory')} placeholder="Brindes" />
          </div>
          <div className="grid grid-cols-3 gap-3">
            <div className="space-y-1.5">
              <Label htmlFor="purchase-amount">Valor (R$)</Label>
              <Input id="purchase-amount" inputMode="decimal" value={form.amount} onChange={update('amount')} placeholder="1500,00" />
            </div>
            <div className="space-y-1.5">
              <Label htmlFor="purchase-quantity">Qtd.</Label>
              <Input id="purchase-quantity" inputMode="numeric" value={form.quantity} onChange={update('quantity')} />
            </div>
            <div className="space-y-1.5">
              <Label htmlFor="purchase-date">Data</Label>
              <Input id="purchase-date" type="date" value={form.purchaseDate} onChange={update('purchaseDate')} />
            </div>
          </div>
          <div className="space-y-1.5">
            <Label htmlFor="purchase-notes">Observação</Label>
            <Input id="purchase-notes" value={form.notes} onChange={update('notes')} placeholder="Pedido 1234" />
          </div>
        </div>

        <DialogFooter>
          <Button variant="outline" onClick={() => onOpenChange(false)} disabled={mutation.isPending}>
            Cancelar
          </Button>
          <Button onClick={() => mutation.mutate(form)} disabled={mutation.isPending}>
            {mutation.isPending ? 'Salvando...' : 'Registrar'}
          </Button>
        </DialogFooter>
      </DialogContent>
    </Dialog>
  );
}