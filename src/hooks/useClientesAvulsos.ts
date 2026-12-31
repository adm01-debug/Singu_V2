import { useMutation, useQuery, useQueryClient } from '@tanstack/react-query';
import { supabase } from '@/integrations/supabase/client';
import { useAuth } from '@/hooks/useAuth';
import { toast } from 'sonner';
import { ErroDeRegra, exigirAlteracao } from '@/lib/erroDeRegra';
import { logger } from '@/lib/logger';
import type { Tables } from '@/integrations/supabase/types';

export type ClienteAvulso = Tables<'clients'>;

export interface ClienteInput {
  name: string;
  email: string;
  phone: string;
  company: string;
  total_value: string;
}

const EMAIL = /^[^\s@]+@[^\s@.]+(?:\.[^\s@.]+)+$/;

/** Regra de negócio: nome 2–120; e-mail válido se informado; telefone com 8–15 dígitos; valor total não negativo. */
export function validarCliente(c: ClienteInput): string | null {
  const nome = c.name.trim();
  if (nome.length < 2) return 'Informe o nome (ao menos 2 caracteres).';
  if (nome.length > 120) return 'O nome pode ter no máximo 120 caracteres.';
  if (c.email.trim() && !EMAIL.test(c.email.trim())) return 'E-mail inválido.';
  const digitos = c.phone.replace(/\D/g, '');
  if (c.phone.trim() && (digitos.length < 8 || digitos.length > 15)) return 'Telefone deve ter entre 8 e 15 dígitos.';
  if (c.total_value.trim()) {
    const v = Number(c.total_value.replace(',', '.'));
    if (Number.isNaN(v)) return 'Valor total inválido.';
    if (v < 0) return 'O valor total não pode ser negativo.';
  }
  return null;
}

export function validarMotivoExclusao(motivo: string): string | null {
  return motivo.trim().length < 3 ? 'Explique o motivo da exclusão (ao menos 3 caracteres).' : null;
}

export function paraLinha(c: ClienteInput) {
  const v = c.total_value.trim() ? Number(c.total_value.replace(',', '.')) : 0;
  return {
    name: c.name.trim(),
    email: c.email.trim() || null,
    phone: c.phone.trim() || null,
    company: c.company.trim() || null,
    total_value: v,
  };
}

export function useClientesAvulsos() {
  const { user } = useAuth();
  return useQuery({
    queryKey: ['clientes-avulsos', user?.id],
    enabled: !!user,
    queryFn: async () => {
      const { data, error } = await supabase.from('clients').select('*').is('deleted_at', null).order('name').limit(500);
      if (error) throw error;
      return data ?? [];
    },
  });
}

export function useClientesAvulsosActions() {
  const { user } = useAuth();
  const qc = useQueryClient();
  const refresh = () => { void qc.invalidateQueries({ queryKey: ['clientes-avulsos'] }); };
  const falha = (acao: string) => (e: unknown) => {
    logger.error(`[clients] falha ao ${acao}`, e);
    toast.error(e instanceof ErroDeRegra ? e.message : `Não foi possível ${acao}.`);
  };

  const criar = useMutation({
    mutationFn: async (c: ClienteInput) => {
      const erro = validarCliente(c);
      if (erro) throw new ErroDeRegra(erro);
      const { error } = await supabase.from('clients').insert(paraLinha(c));
      if (error) throw error;
    },
    onSuccess: () => { toast.success('Cliente cadastrado.'); refresh(); },
    onError: falha('cadastrar o cliente'),
  });

  const atualizar = useMutation({
    mutationFn: async ({ id, c }: { id: string; c: ClienteInput }) => {
      const erro = validarCliente(c);
      if (erro) throw new ErroDeRegra(erro);
      const { data, error } = await supabase.from('clients').update(paraLinha(c)).eq('id', id).select('id');
      if (error) throw error;
      exigirAlteracao(data);
    },
    onSuccess: () => { toast.success('Cliente atualizado.'); refresh(); },
    onError: falha('atualizar o cliente'),
  });

  const excluir = useMutation({
    mutationFn: async ({ id, motivo }: { id: string; motivo: string }) => {
      const erro = validarMotivoExclusao(motivo);
      if (erro) throw new ErroDeRegra(erro);
      if (!user) throw new Error('Faça login.');
      const { data, error } = await supabase.from('clients')
        .update({ deleted_at: new Date().toISOString(), deleted_by: user.id, delete_reason: motivo.trim() }).eq('id', id).select('id');
      if (error) throw error;
      exigirAlteracao(data);
    },
    onSuccess: () => { toast.success('Cliente excluído.'); refresh(); },
    onError: falha('excluir o cliente'),
  });

  return { criar, atualizar, excluir };
}
