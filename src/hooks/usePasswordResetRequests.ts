import { useQuery, useMutation, useQueryClient } from '@tanstack/react-query';
import { supabase } from '@/integrations/supabase/client';
import { useAuth } from '@/hooks/useAuth';
import { toast } from 'sonner';

export function usePasswordResetRequests() {
  const { user } = useAuth();
  const qc = useQueryClient();

  const { data: requests = [], isLoading } = useQuery({
    queryKey: ['password-reset-requests', user?.id],
    queryFn: async () => {
      const { data, error } = await supabase
        .from('password_reset_requests')
        .select('id, user_id, email, status, reason, approved_by, resolved_at, created_at')
        .order('created_at', { ascending: false })
        .limit(200);
      if (error) return [];
      return Array.isArray(data) ? data : [];
    },
    enabled: !!user,
    staleTime: 30_000,
    refetchOnWindowFocus: false,
  });

  const approveMutation = useMutation({
    mutationFn: async (requestId: string) => {
      const request = requests.find((r) => r.id === requestId);
      if (!request?.email) throw new Error('Pedido sem e-mail associado');
      // Aprovar precisa emitir o reset de verdade, nao apenas mudar o status:
      // dispara o e-mail de recuperacao do Supabase Auth para o solicitante.
      const { error: mailError } = await supabase.auth.resetPasswordForEmail(request.email, {
        redirectTo: `${window.location.origin}/reset-password`,
      });
      if (mailError) throw mailError;
      const { error } = await supabase
        .from('password_reset_requests')
        .update({ status: 'approved', approved_by: user?.id, resolved_at: new Date().toISOString() })
        .eq('id', requestId);
      if (error) throw error;
      return request.email;
    },
    onSuccess: (email) => { toast.success(`Reset aprovado — link de recuperação enviado para ${email}.`); qc.invalidateQueries({ queryKey: ['password-reset-requests'] }); },
    onError: (e: unknown) => toast.error(e instanceof Error ? `Erro ao aprovar reset: ${e.message}` : 'Erro ao aprovar reset.'),
  });

  const rejectMutation = useMutation({
    mutationFn: async ({ requestId, reason }: { requestId: string; reason: string }) => {
      const { error } = await supabase
        .from('password_reset_requests')
        .update({ status: 'rejected', approved_by: user?.id, reason, resolved_at: new Date().toISOString() })
        .eq('id', requestId);
      if (error) throw error;
    },
    onSuccess: () => { toast.success('Reset rejeitado.'); qc.invalidateQueries({ queryKey: ['password-reset-requests'] }); },
    onError: () => toast.error('Erro ao rejeitar reset.'),
  });

  return { requests, isLoading, approve: approveMutation.mutate, reject: rejectMutation.mutate };
}
