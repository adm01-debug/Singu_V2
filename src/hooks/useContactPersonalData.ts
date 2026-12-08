import { useMutation, useQuery, useQueryClient } from '@tanstack/react-query';
import { supabase } from '@/integrations/supabase/client';
import { useAuth } from '@/hooks/useAuth';
import { toast } from 'sonner';
import { parseApiError } from '@/lib/errorMessages';
import type { Tables } from '@/integrations/supabase/types';

export type ContactEducation = Tables<'contact_education'>;
export type ContactProfessionalHistory = Tables<'contact_professional_history'>;
export type ContactSensitivePersonalData = Tables<'contact_sensitive_personal_data'>;

export const EDUCATION_LEVEL_LABELS: Record<string, string> = {
  fundamental: 'Fundamental',
  medio: 'Medio',
  tecnico: 'Tecnico',
  graduacao: 'Graduacao',
  pos_graduacao: 'Pos-graduacao',
  mestrado: 'Mestrado',
  doutorado: 'Doutorado',
  outro: 'Outro',
};

export const EDUCATION_STATUS_LABELS: Record<string, string> = {
  cursando: 'Cursando',
  concluido: 'Concluido',
  trancado: 'Trancado',
  outro: 'Outro',
};

export const DATA_SOURCE_LABELS: Record<string, string> = {
  manual: 'Informado pelo vendedor',
  linkedin: 'LinkedIn',
  importacao: 'Importacao',
  outro: 'Outro',
};

export const CONSENT_FORM_LABELS: Record<string, string> = {
  verbal: 'Verbal',
  escrito: 'Escrito',
  digital: 'Digital',
  outro: 'Outro',
};

/**
 * Formacao academica, historico profissional e religiao do contato.
 * Religiao so e lida quando o contato ja tem consentimento registrado: a tabela existe
 * mesmo vazia, e o card trata `null` como "ainda nao informado".
 */
export function useContactPersonalData(contactId: string | undefined) {
  const { user } = useAuth();

  const query = useQuery({
    queryKey: ['contact-personal-data', contactId],
    enabled: !!contactId && !!user?.id,
    queryFn: async () => {
      if (!contactId || !user) throw new Error('Contato invalido');

      const [educationRes, historyRes, sensitiveRes] = await Promise.all([
        supabase
          .from('contact_education')
          .select('*')
          .eq('contact_id', contactId)
          .eq('user_id', user.id)
          .order('end_year', { ascending: false, nullsFirst: false }),
        supabase
          .from('contact_professional_history')
          .select('*')
          .eq('contact_id', contactId)
          .eq('user_id', user.id)
          .order('is_current', { ascending: false })
          .order('start_date', { ascending: false, nullsFirst: false }),
        supabase
          .from('contact_sensitive_personal_data')
          .select('*')
          .eq('contact_id', contactId)
          .eq('user_id', user.id)
          .maybeSingle(),
      ]);

      if (educationRes.error) throw educationRes.error;
      if (historyRes.error) throw historyRes.error;
      if (sensitiveRes.error) throw sensitiveRes.error;

      return {
        education: (educationRes.data ?? []) as ContactEducation[],
        professionalHistory: (historyRes.data ?? []) as ContactProfessionalHistory[],
        sensitive: (sensitiveRes.data ?? null) as ContactSensitivePersonalData | null,
      };
    },
  });

  return {
    education: query.data?.education ?? [],
    professionalHistory: query.data?.professionalHistory ?? [],
    sensitive: query.data?.sensitive ?? null,
    isLoading: query.isLoading,
    error: query.error,
  };
}

export function usePersonalDataMutations(contactId: string | undefined) {
  const { user } = useAuth();
  const queryClient = useQueryClient();

  const invalidate = () => {
    queryClient.invalidateQueries({ queryKey: ['contact-personal-data', contactId] });
  };

  const addEducation = useMutation({
    mutationFn: async (data: Omit<ContactEducation, 'id' | 'contact_id' | 'user_id' | 'created_at' | 'updated_at'>) => {
      if (!user || !contactId) throw new Error('Contato invalido');
      const { error } = await supabase.from('contact_education').insert({
        ...data,
        contact_id: contactId,
        user_id: user.id,
      });
      if (error) throw error;
    },
    onSuccess: () => {
      toast.success('Formacao academica registrada');
      invalidate();
    },
    onError: (e) => toast.error(`Erro ao salvar formacao: ${parseApiError(e)}`),
  });

  const updateEducation = useMutation({
    mutationFn: async ({ id, updates }: { id: string; updates: Partial<ContactEducation> }) => {
      if (!user) throw new Error('Nao autenticado');
      const { error } = await supabase
        .from('contact_education')
        .update(updates)
        .eq('user_id', user.id)
        .eq('id', id);
      if (error) throw error;
    },
    onSuccess: () => {
      toast.success('Formacao atualizada');
      invalidate();
    },
    onError: (e) => toast.error(`Erro ao atualizar formacao: ${parseApiError(e)}`),
  });

  const deleteEducation = useMutation({
    mutationFn: async (id: string) => {
      if (!user) throw new Error('Nao autenticado');
      const { error } = await supabase.from('contact_education').delete().eq('user_id', user.id).eq('id', id);
      if (error) throw error;
    },
    onSuccess: () => {
      toast.success('Formacao removida');
      invalidate();
    },
    onError: (e) => toast.error(`Erro ao remover formacao: ${parseApiError(e)}`),
  });

  const addProfessionalHistory = useMutation({
    mutationFn: async (
      data: Omit<ContactProfessionalHistory, 'id' | 'contact_id' | 'user_id' | 'created_at' | 'updated_at'>,
    ) => {
      if (!user || !contactId) throw new Error('Contato invalido');
      const { error } = await supabase.from('contact_professional_history').insert({
        ...data,
        contact_id: contactId,
        user_id: user.id,
      });
      if (error) throw error;
    },
    onSuccess: () => {
      toast.success('Historico profissional registrado');
      invalidate();
    },
    onError: (e) => toast.error(`Erro ao salvar historico: ${parseApiError(e)}`),
  });

  const updateProfessionalHistory = useMutation({
    mutationFn: async ({ id, updates }: { id: string; updates: Partial<ContactProfessionalHistory> }) => {
      if (!user) throw new Error('Nao autenticado');
      const { error } = await supabase
        .from('contact_professional_history')
        .update(updates)
        .eq('user_id', user.id)
        .eq('id', id);
      if (error) throw error;
    },
    onSuccess: () => {
      toast.success('Historico atualizado');
      invalidate();
    },
    onError: (e) => toast.error(`Erro ao atualizar historico: ${parseApiError(e)}`),
  });

  const deleteProfessionalHistory = useMutation({
    mutationFn: async (id: string) => {
      if (!user) throw new Error('Nao autenticado');
      const { error } = await supabase
        .from('contact_professional_history')
        .delete()
        .eq('user_id', user.id)
        .eq('id', id);
      if (error) throw error;
    },
    onSuccess: () => {
      toast.success('Historico removido');
      invalidate();
    },
    onError: (e) => toast.error(`Erro ao remover historico: ${parseApiError(e)}`),
  });

  const saveSensitive = useMutation({
    mutationFn: async (data: {
      religiao: string | null;
      religiao_consentimento_em: string | null;
      religiao_consentimento_forma: string | null;
      religiao_consentimento_evidencia: string | null;
      religiao_origem?: string | null;
      observacoes: string | null;
    }) => {
      if (!user || !contactId) throw new Error('Contato invalido');
      const { error } = await supabase.from('contact_sensitive_personal_data').upsert(
        {
          ...data,
          contact_id: contactId,
          user_id: user.id,
        },
        { onConflict: 'contact_id' },
      );
      if (error) throw error;
    },
    onSuccess: () => {
      toast.success('Dado sensivel atualizado');
      invalidate();
    },
    onError: (e) => toast.error(`Erro ao salvar dado sensivel: ${parseApiError(e)}`),
  });

  const clearSensitive = useMutation({
    mutationFn: async () => {
      if (!user || !contactId) throw new Error('Contato invalido');
      const { error } = await supabase
        .from('contact_sensitive_personal_data')
        .delete()
        .eq('user_id', user.id)
        .eq('contact_id', contactId);
      if (error) throw error;
    },
    onSuccess: () => {
      toast.success('Dado sensivel apagado');
      invalidate();
    },
    onError: (e) => toast.error(`Erro ao apagar dado sensivel: ${parseApiError(e)}`),
  });

  return {
    addEducation,
    updateEducation,
    deleteEducation,
    addProfessionalHistory,
    updateProfessionalHistory,
    deleteProfessionalHistory,
    saveSensitive,
    clearSensitive,
  };
}