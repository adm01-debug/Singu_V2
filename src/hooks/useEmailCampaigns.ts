import { useQuery, useMutation, useQueryClient } from '@tanstack/react-query';
import { supabase } from '@/integrations/supabase/client';
import { useAuth } from './useAuth';
import { toast } from 'sonner';
import type { TablesInsert, TablesUpdate } from '@/integrations/supabase/types';
import { parseApiError } from '@/lib/errorMessages';
import { useContactSegmentation, type FlattenedContactLike } from './useContactSegmentation';

export interface EmailCampaign {
  id: string;
  user_id: string;
  name: string;
  subject: string;
  content_html: string | null;
  content_text: string | null;
  status: 'draft' | 'scheduled' | 'sending' | 'sent' | 'cancelled' | 'paused' | 'failed';
  segment_filter: Record<string, unknown>;
  tags: string[];
  scheduled_at: string | null;
  sent_at: string | null;
  total_recipients: number;
  total_opened: number;
  total_clicked: number;
  total_bounced: number;
  created_at: string;
}

export function useEmailCampaigns() {
  const { user } = useAuth();
  const qc = useQueryClient();
  const { matchesSegment } = useContactSegmentation();
  const key = ['email-campaigns', user?.id];

  const { data: campaigns = [], isLoading, error } = useQuery({
    queryKey: key,
    enabled: !!user,
    queryFn: async () => {
      if (!user) return [];
      const { data, error } = await supabase
        .from('email_campaigns')
        .select('id, user_id, name, subject, content_html, content_text, status, segment_filter, tags, scheduled_at, sent_at, total_recipients, total_opened, total_clicked, total_bounced, created_at')
        .eq('user_id', user.id)
        .order('created_at', { ascending: false })
        .limit(100);
      if (error) throw error;
      return (data || []) as EmailCampaign[];
    },
    staleTime: 2 * 60_000,
    refetchOnWindowFocus: false,
  });

  const create = useMutation({
    mutationFn: async (input: Omit<TablesInsert<'email_campaigns'>, 'user_id'>) => {
      if (!user) throw new Error('Não autenticado');
      const { data, error } = await supabase.from('email_campaigns')
        .insert({ ...input, user_id: user.id })
        .select()
        .maybeSingle();
      if (error) throw error;
      if (!data) throw new Error("Falha ao criar campanha");
      return data as EmailCampaign;
    },
    onSuccess: () => { qc.invalidateQueries({ queryKey: key }); toast.success('Campanha criada!'); },
    onError: (e: Error) => toast.error(parseApiError(e)),
  });

  const update = useMutation({
    mutationFn: async ({ id, ...updates }: TablesUpdate<'email_campaigns'> & { id: string }) => {
      if (!user) throw new Error('Não autenticado');
      const { error } = await supabase.from('email_campaigns').update(updates).eq('user_id', user.id).eq('id', id);
      if (error) throw error;
    },
    onSuccess: () => { qc.invalidateQueries({ queryKey: key }); toast.success('Campanha atualizada!'); },
    onError: (e: Error) => toast.error(parseApiError(e)),
  });

  const remove = useMutation({
    mutationFn: async (id: string) => {
      if (!user) throw new Error('Não autenticado');
      const { error } = await supabase.from('email_campaigns').delete().eq('user_id', user.id).eq('id', id);
      if (error) throw error;
    },
    onSuccess: () => { qc.invalidateQueries({ queryKey: key }); toast.success('Campanha removida!'); },
    onError: (e: Error) => toast.error(parseApiError(e)),
  });

  /**
   * Materializa destinatários a partir dos contatos do usuário com email válido,
   * mantendo-os pendentes. Quem envia é a edge `send-email-campaign` (`useDispatchCampaign`);
   * preparar destinatários não comprova envio e não deve alterar status/sent_at da campanha.
   */
  const sendCampaign = useMutation({
    mutationFn: async (campaignId: string) => {
      if (!user) throw new Error('Não autenticado');

      // Buscar TODOS os contatos elegíveis (com email) via paginação
      const PAGE = 1000;
      let allContacts: { id: string; email: string | null; first_name: string | null; last_name: string | null }[] = [];
      for (let offset = 0; ; offset += PAGE) {
        const { data: page, error: pageErr } = await supabase
          .from('contacts')
          .select('id, email, first_name, last_name')
          .eq('user_id', user.id)
          .not('email', 'is', null)
          .range(offset, offset + PAGE - 1);
        if (pageErr) throw pageErr;
        allContacts = allContacts.concat(page ?? []);
        if (!page || page.length < PAGE) break;
      }

      const eligible = allContacts.filter(c => c.email && c.email.includes('@'));
      if (eligible.length === 0) throw new Error('Nenhum contato com email válido foi encontrado');

      // FLX-01: o segmento salvo na campanha decide quem entra. Sem esse filtro,
      // contato fora do segmento virava destinatário da campanha.
      const { data: campaign, error: campaignError } = await supabase
        .from('email_campaigns')
        .select('segment_filter')
        .eq('user_id', user.id)
        .eq('id', campaignId)
        .maybeSingle();
      if (campaignError) throw campaignError;
      const segmentFilter = (campaign?.segment_filter ?? null) as { logic?: 'and' | 'or'; filters?: string[] } | null;
      const temSegmento = Array.isArray(segmentFilter?.filters) && segmentFilter!.filters!.length > 0;

      let noSegmento = eligible;
      if (temSegmento) {
        const fullRows: Record<string, unknown>[] = [];
        for (let offset = 0; ; offset += PAGE) {
          const { data: page, error: fullErr } = await supabase
            .from('contacts')
            .select('*')
            .eq('user_id', user.id)
            .not('email', 'is', null)
            .range(offset, offset + PAGE - 1);
          if (fullErr) throw fullErr;
          fullRows.push(...((page ?? []) as Record<string, unknown>[]));
          if (!page || page.length < PAGE) break;
        }
        const permitidos = new Set(
          fullRows
            .filter((row) => matchesSegment(row as unknown as FlattenedContactLike, segmentFilter!))
            .map((row) => row.id as string),
        );
        noSegmento = eligible.filter(c => permitidos.has(c.id));
        if (noSegmento.length === 0) {
          throw new Error('Nenhum contato do segmento da campanha tem email válido');
        }
      }

      // O PostgREST corta a resposta em 1.000 linhas: sem paginar, a repetição reinseriria
      // destinatários e bateria no índice único.
      const existingIds = new Set<string | null>();
      const emails = new Set<string>();
      let jaPreparados = 0;
      for (let offset = 0; ; offset += PAGE) {
        const { data: page, error: existingError } = await supabase.from('campaign_recipients')
          .select('contact_id, email').eq('user_id', user.id).eq('campaign_id', campaignId)
          .range(offset, offset + PAGE - 1);
        if (existingError) throw existingError;
        (page ?? []).forEach(r => { existingIds.add(r.contact_id); if (r.email) emails.add(r.email.toLowerCase()); });
        jaPreparados += page?.length ?? 0;
        if (!page || page.length < PAGE) break;
      }

      // Índice único (campaign_id, email): dois contatos com o mesmo e-mail derrubariam o lote.
      const toInsert = noSegmento
        .filter(c => {
          const email = c.email!.toLowerCase();
          if (existingIds.has(c.id) || emails.has(email)) return false;
          emails.add(email);
          return true;
        })
        .map(c => ({
          campaign_id: campaignId,
          user_id: user.id,
          contact_id: c.id,
          email: c.email!,
          status: 'pending',
          sent_at: null,
        }));

      // Inserir destinatários em lotes de 500 para evitar limites de payload
      const BATCH = 500;
      for (let i = 0; i < toInsert.length; i += BATCH) {
        const { error: insError } = await supabase.from('campaign_recipients').insert(toInsert.slice(i, i + BATCH));
        if (insError) throw insError;
      }

      const total = jaPreparados + toInsert.length;
      const { error: updError } = await supabase.from('email_campaigns').update({
        total_recipients: total,
      }).eq('user_id', user.id).eq('id', campaignId);
      if (updError) throw updError;

      return { recipientsCount: total, newlyAdded: toInsert.length, deliveryConfirmed: false };
    },
    onSuccess: ({ recipientsCount, newlyAdded }) => {
      qc.invalidateQueries({ queryKey: key });
      qc.invalidateQueries({ queryKey: ['campaign-recipients'] });
      toast.warning(`${recipientsCount} destinatários preparados (${newlyAdded} novos). Nenhum envio foi confirmado: use "Enviar agora" para disparar.`);
    },
    onError: (e: Error) => {
      toast.error(`Falha ao enviar: ${parseApiError(e)}`);
    },
  });

  const stats = {
    total: campaigns.length,
    drafts: campaigns.filter(c => c.status === 'draft').length,
    sent: campaigns.filter(c => c.status === 'sent').length,
    totalRecipients: campaigns.reduce((s, c) => s + c.total_recipients, 0),
    totalOpened: campaigns.reduce((s, c) => s + c.total_opened, 0),
    avgOpenRate: campaigns.filter(c => c.total_recipients > 0).length > 0
      ? Math.round(campaigns.reduce((s, c) => s + (c.total_recipients > 0 ? (c.total_opened / c.total_recipients) * 100 : 0), 0) / (campaigns.filter(c => c.total_recipients > 0).length || 1))
      : 0,
  };

  return { campaigns, isLoading, error, create, update, remove, sendCampaign, stats };
}
