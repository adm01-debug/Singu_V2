import { useMutation, useQuery, useQueryClient } from '@tanstack/react-query';
import { supabase } from '@/integrations/supabase/client';
import { useAuth } from '@/hooks/useAuth';
import { toast } from 'sonner';
import { logger } from '@/lib/logger';

export const CANAIS_FEEDBACK = [
  { value: 'telefone', label: 'Telefone' }, { value: 'whatsapp', label: 'WhatsApp' },
  { value: 'email', label: 'E-mail' }, { value: 'presencial', label: 'Presencial' },
] as const;

/** Regra de negócio: compra registrada precisa de valor positivo (até R$ 100 milhões, para barrar erro de digitação). */
export function validarCompra(valor: string): string | null {
  const v = Number(valor.replace(',', '.'));
  if (!valor.trim() || Number.isNaN(v)) return 'Informe o valor da compra.';
  if (v <= 0) return 'O valor da compra precisa ser maior que zero.';
  if (v > 100_000_000) return 'Valor acima de R$ 100 milhões: confira a digitação.';
  return null;
}

/** Nota de 1 a 5; sem nota exige texto de feedback. */
export function validarFeedback(nota: number | null, texto: string): string | null {
  if (nota != null && (nota < 1 || nota > 5)) return 'A nota vai de 1 a 5.';
  if (nota == null && texto.trim().length < 3) return 'Dê uma nota ou escreva o feedback do cliente.';
  if (texto.length > 2000) return 'O feedback pode ter no máximo 2000 caracteres.';
  return null;
}

interface ResultadoRpc { success?: boolean; message?: string }
function checar(data: unknown, error: { message: string } | null, padrao: string): void {
  if (error) throw new Error(error.message);
  if (((data ?? {}) as ResultadoRpc).success === false) throw new Error(((data ?? {}) as ResultadoRpc).message ?? padrao);
}

export function useVendedorDaEmpresa(companyId: string) {
  const { user } = useAuth();
  return useQuery({
    queryKey: ['empresa-cliente-comercial', companyId, user?.id],
    enabled: !!user && !!companyId,
    queryFn: async () => {
      const { data, error } = await supabase.from('customers')
        .select('vendedor_id, cliente_ativado, ja_comprou, valor_total_compras, total_pedidos')
        .eq('company_id', companyId).is('deleted_at', null).maybeSingle();
      if (error) throw error;
      return data;
    },
  });
}

export function useAcoesComerciais(companyId: string) {
  const qc = useQueryClient();
  const refresh = () => { void qc.invalidateQueries({ queryKey: ['empresa-cliente-comercial', companyId] }); void qc.invalidateQueries({ queryKey: ['interactions'] }); };
  const falha = (acao: string) => (e: unknown) => {
    logger.error(`[comercial] falha ao ${acao}`, e);
    toast.error(e instanceof Error ? e.message : `Não foi possível ${acao}.`);
  };

  const atribuir = useMutation({
    mutationFn: async (vendedorId: number) => {
      const r = await supabase.rpc('assign_salesperson', { p_company_id: companyId, p_vendedor_id: vendedorId });
      checar(r.data, r.error, 'Não foi possível atribuir o vendedor.');
    },
    onSuccess: () => { toast.success('Vendedor responsável atualizado.'); refresh(); },
    onError: falha('atribuir o vendedor'),
  });

  const ativar = useMutation({
    mutationFn: async (ativo: boolean) => {
      const r = ativo
        ? await supabase.rpc('activate_customer', { p_company_id: companyId })
        : await supabase.rpc('deactivate_customer', { p_company_id: companyId });
      checar(r.data, r.error, 'Não foi possível alterar o cliente.');
    },
    onSuccess: (_d, ativo) => { toast.success(ativo ? 'Cliente ativado.' : 'Cliente desativado.'); refresh(); },
    onError: falha('alterar o cliente'),
  });

  const comprar = useMutation({
    mutationFn: async ({ valor, pedido }: { valor: string; pedido: string }) => {
      const erro = validarCompra(valor);
      if (erro) throw new Error(erro);
      const r = await supabase.rpc('register_purchase', {
        p_company_id: companyId, p_valor: Number(valor.replace(',', '.')), p_pedido_numero: pedido.trim() || undefined,
      });
      checar(r.data, r.error, 'Não foi possível registrar a compra.');
    },
    onSuccess: () => { toast.success('Compra registrada.'); refresh(); },
    onError: falha('registrar a compra'),
  });

  const feedback = useMutation({
    mutationFn: async ({ nota, texto, canal, categoria }: { nota: number | null; texto: string; canal: string; categoria: string }) => {
      const erro = validarFeedback(nota, texto);
      if (erro) throw new Error(erro);
      const { error } = await supabase.rpc('log_customer_feedback', {
        p_company_id: companyId, p_rating: nota ?? undefined, p_feedback: texto.trim() || undefined,
        p_channel: canal, p_category: categoria.trim() || undefined,
      });
      if (error) throw new Error(error.message);
    },
    onSuccess: () => { toast.success('Feedback registrado no histórico.'); refresh(); },
    onError: falha('registrar o feedback'),
  });

  return { atribuir, ativar, comprar, feedback };
}
