import { useQuery } from '@tanstack/react-query';
import { supabase } from '@/integrations/supabase/client';
import { useAuth } from '@/hooks/useAuth';
import { calcularKpisWhatsApp, type MensagemParaKpi } from '@/lib/whatsappKpis';

const TAMANHO_PAGINA = 1000;

/** Histórico completo do contato; paginado porque a API corta em 1000 linhas. */
async function buscarHistorico(userId: string, contactId: string) {
  const linhas: MensagemParaKpi[] = [];
  for (;;) {
    const { data, count, error } = await supabase
      .from('whatsapp_messages')
      .select('from_me, timestamp', { count: 'exact' })
      .eq('user_id', userId)
      .eq('contact_id', contactId)
      .order('timestamp', { ascending: true })
      .order('id', { ascending: true })
      .range(linhas.length, linhas.length + TAMANHO_PAGINA - 1);
    if (error) throw error;
    linhas.push(...(data ?? []));
    if (!data?.length || linhas.length >= (count ?? 0)) return linhas;
  }
}

export function useWhatsAppData(contactId: string) {
  const { user } = useAuth();

  const { data, isLoading: loading, isError } = useQuery({
    queryKey: ['whatsapp-data', contactId, user?.id],
    queryFn: async () => {
      const [instRes, historico, msgRes] = await Promise.all([
        supabase.from('whatsapp_instances').select('id, instance_name, phone_number, status, created_at').eq('user_id', user!.id).order('created_at', { ascending: false }).limit(20),
        buscarHistorico(user!.id, contactId),
        supabase.from('whatsapp_messages').select('id, message_type, content, from_me, timestamp, contact_id').eq('user_id', user!.id).eq('contact_id', contactId).order('timestamp', { ascending: false }).limit(50),
      ]);
      if (msgRes.error) throw msgRes.error;

      return {
        instances: instRes.data || [],
        kpis: calcularKpisWhatsApp(historico),
        messages: msgRes.data || [],
      };
    },
    enabled: !!user,
    staleTime: 2 * 60 * 1000,
    gcTime: 5 * 60 * 1000,
    refetchOnWindowFocus: false,
  });

  return {
    instances: data?.instances || [],
    messages: data?.messages || [],
    kpis: data?.kpis || null,
    loading,
    isError,
  };
}
