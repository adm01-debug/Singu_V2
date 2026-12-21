import { useQuery } from '@tanstack/react-query';
import { supabase } from '@/integrations/supabase/client';
import { useAuth } from '@/hooks/useAuth';
import type { Tables } from '@/integrations/supabase/types';
import { z } from 'zod';
import { assinarUrls, urlCurta } from '@/lib/storageUrls';

export type HistoryChannel = 'whatsapp' | 'call' | 'email' | 'meeting' | 'note' | 'social';

export interface HistoryItem {
  id: string;
  source: 'whatsapp_messages' | 'call_logs' | 'interactions';
  channel: HistoryChannel;
  timestamp: string;
  direction: 'inbound' | 'outbound' | 'unknown';
  title: string;
  preview: string;
  contact_id: string | null;
  company_id: string | null;
  duration_seconds?: number | null;
  status?: string | null;
  audio_url?: string | null;
  transcription?: string | null;
}

export interface UnifiedHistoryFilters {
  contactId?: string | null;
  companyId?: string | null;
  channels?: HistoryChannel[];
  from?: string | null; // ISO
  to?: string | null; // ISO
  search?: string;
  limit?: number;
}

const historyChannelSchema = z.enum(['whatsapp', 'call', 'email', 'meeting', 'note', 'social']);
const directionSchema = z.enum(['inbound', 'outbound', 'unknown']);
const whatsappMetadataSchema = z.object({ duration_seconds: z.number().nonnegative().nullable().optional() });

function toItemFromWhatsapp(r: Pick<Tables<'whatsapp_messages'>, 'id' | 'message_type' | 'content' | 'timestamp' | 'created_at' | 'from_me' | 'contact_id' | 'company_id' | 'status' | 'media_url' | 'metadata'>): HistoryItem {
  const type = r.message_type || 'text';
  const content = r.content || '';
  return {
    id: `wa:${r.id}`,
    source: 'whatsapp_messages',
    channel: 'whatsapp',
    timestamp: r.timestamp || r.created_at || '',
    direction: r.from_me === null ? 'unknown' : r.from_me ? 'outbound' : 'inbound',
    title: `WhatsApp · ${type}`,
    preview: type === 'audio' ? '🎙️ Áudio' : content.slice(0, 200),
    contact_id: r.contact_id,
    company_id: r.company_id,
    status: r.status ?? null,
    audio_url: r.media_url ?? null,
    duration_seconds: whatsappMetadataSchema.parse(r.metadata ?? {}).duration_seconds ?? null,
  };
}

function toItemFromCall(r: Pick<Tables<'call_logs'>, 'id' | 'created_at' | 'direction' | 'status' | 'summary' | 'transcription' | 'contact_id' | 'company_id' | 'duration_seconds' | 'audio_url'>): HistoryItem {
  return {
    id: `call:${r.id}`,
    source: 'call_logs',
    channel: 'call',
    timestamp: r.created_at,
    direction: directionSchema.nullable().parse(r.direction) ?? 'unknown',
    title: `Ligação · ${r.status ?? 'registro'}`,
    preview: (r.summary || r.transcription || '').slice(0, 200),
    contact_id: r.contact_id,
    company_id: r.company_id,
    duration_seconds: r.duration_seconds,
    status: r.status,
    audio_url: r.audio_url,
    transcription: r.transcription,
  };
}

function toItemFromInteraction(r: Pick<Tables<'interactions'>, 'id' | 'data_interacao' | 'direction' | 'type' | 'title' | 'content' | 'transcription' | 'contact_id' | 'company_id' | 'duracao_segundos' | 'audio_url'>): HistoryItem {
  const type = historyChannelSchema.nullable().parse(r.type) ?? 'note';
  return {
    id: `int:${r.id}`,
    source: 'interactions',
    channel: type,
    timestamp: r.data_interacao,
    direction: directionSchema.parse(r.direction),
    title: r.title || `Interação · ${type}`,
    preview: (r.content || r.transcription || '').slice(0, 200),
    contact_id: r.contact_id,
    company_id: r.company_id,
    duration_seconds: r.duracao_segundos,
    audio_url: r.audio_url,
    transcription: r.transcription,
  };
}

export function useUnifiedHistory(filters: UnifiedHistoryFilters) {
  const { user } = useAuth();
  const limit = filters.limit ?? 200;
  return useQuery({
    queryKey: ['unified-history', filters, user?.id],
    enabled: !!user,
    staleTime: 30_000,
    refetchOnWindowFocus: false,
    queryFn: async (): Promise<HistoryItem[]> => {
      const channels = filters.channels && filters.channels.length > 0 ? filters.channels : null;
      const wantWA = !channels || channels.includes('whatsapp');
      const wantCall = !channels || channels.includes('call');
      const wantInt = !channels || channels.some(c => ['email', 'meeting', 'note', 'social'].includes(c));

      const tasks: Array<Promise<HistoryItem[]>> = [];
      const run = async <T,>(p: PromiseLike<T>): Promise<T> => await p;

      if (wantWA) {
        let q = supabase
          .from('whatsapp_messages')
          .select('id, contact_id, company_id, from_me, message_type, content, media_url, status, timestamp, created_at, metadata')
          .eq('user_id', user!.id)
          .order('timestamp', { ascending: false })
          .limit(limit);
        if (filters.contactId) q = q.eq('contact_id', filters.contactId);
        if (filters.companyId) q = q.eq('company_id', filters.companyId);
        if (filters.from) q = q.gte('timestamp', filters.from);
        if (filters.to) q = q.lte('timestamp', filters.to);
        if (filters.search) q = q.ilike('content', `%${filters.search}%`);
        tasks.push(run(q).then(({ data, error }) => {
          if (error) throw error;
          return (data ?? []).map(r => toItemFromWhatsapp(r));
        }));
      }

      // Ligações: call_logs é o registro canônico (gravado pelo evolution-webhook) e
      // interactions type='call' guarda as chamadas de WhatsApp e o histórico importado
      // do Bitrix24. Ler só call_logs esconderia os 22 mil registros já existentes.
      if (wantCall) {
        let q = supabase
          .from('call_logs')
          .select('id, contact_id, company_id, direction, status, duration_seconds, audio_url, transcription, summary, created_at')
          .eq('user_id', user!.id)
          .order('created_at', { ascending: false })
          .limit(limit);
        if (filters.contactId) q = q.eq('contact_id', filters.contactId);
        if (filters.companyId) q = q.eq('company_id', filters.companyId);
        if (filters.from) q = q.gte('created_at', filters.from);
        if (filters.to) q = q.lte('created_at', filters.to);
        if (filters.search) q = q.or(`transcription.ilike.%${filters.search}%,summary.ilike.%${filters.search}%`);
        tasks.push(run(q).then(({ data, error }) => {
          if (error) throw error;
          return (data ?? []).map(toItemFromCall);
        }));
      }

      if (wantInt) {
        const intChannels = channels
          ? channels.filter(c => ['email', 'meeting', 'note', 'social'].includes(c))
          : ['email', 'meeting', 'note', 'social'];
        if (wantCall) intChannels.push('call');
        let q = supabase
          .from('interactions')
          .select('id, contact_id, company_id, type, title, content, transcription, audio_url, duracao_segundos, direction, data_interacao')
          .eq('user_id', user!.id)
          .in('type', intChannels)
          .order('data_interacao', { ascending: false })
          .limit(limit);
        if (filters.contactId) q = q.eq('contact_id', filters.contactId);
        if (filters.companyId) q = q.eq('company_id', filters.companyId);
        if (filters.from) q = q.gte('data_interacao', filters.from);
        if (filters.to) q = q.lte('data_interacao', filters.to);
        if (filters.search) q = q.or(`title.ilike.%${filters.search}%,content.ilike.%${filters.search}%`);
        tasks.push(run(q).then(({ data, error }) => {
          if (error) throw error;
          return (data ?? []).map(toItemFromInteraction);
        }));
      }

      const results = await Promise.all(tasks);
      const merged = results.flat();
      merged.sort((a, b) => (b.timestamp || '').localeCompare(a.timestamp || ''));
      const pagina = merged.slice(0, limit);
      const links = await assinarUrls('whatsapp-audio', pagina.map(item => item.audio_url));
      return pagina.map(item => ({ ...item, audio_url: item.audio_url ? urlCurta(links, item.audio_url) : item.audio_url }));
    },
  });
}
