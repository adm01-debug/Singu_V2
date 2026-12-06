import { useQuery, useMutation, useQueryClient } from '@tanstack/react-query';
import { supabase } from '@/integrations/supabase/client';
import { useAuth } from './useAuth';
import { toast } from 'sonner';
import type { TablesInsert, TablesUpdate } from '@/integrations/supabase/types';
import { parseApiError } from '@/lib/errorMessages';

export interface SupportTicket {
  id: string;
  user_id: string;
  contact_id: string | null;
  company_id: string | null;
  title: string;
  description: string | null;
  priority: 'low' | 'medium' | 'high' | 'urgent';
  status: 'open' | 'in_progress' | 'waiting' | 'resolved' | 'closed';
  category: string;
  assigned_to: string | null;
  sla_deadline: string | null;
  resolved_at: string | null;
  first_response_at: string | null;
  tags: string[];
  created_at: string;
  updated_at: string;
}

export interface TicketComment {
  id: string;
  ticket_id: string;
  user_id: string;
  content: string;
  is_internal: boolean;
  created_at: string;
}

export function useSupportTickets() {
  const { user } = useAuth();
  const qc = useQueryClient();
  const key = ['support-tickets', user?.id];

  const { data: tickets = [], isLoading } = useQuery({
    queryKey: key,
    enabled: !!user,
    queryFn: async () => {
      if (!user) return [];
      const { data, error } = await supabase
        .from('support_tickets')
        .select('id, user_id, contact_id, company_id, title, description, priority, status, category, assigned_to, sla_deadline, resolved_at, first_response_at, tags, created_at, updated_at')
        .eq('user_id', user.id)
        .order('created_at', { ascending: false })
        .limit(200);
      if (error) throw error;
      return (data || []) as SupportTicket[];
    },
    staleTime: 2 * 60_000,
    refetchOnWindowFocus: false,
  });

  const create = useMutation({
    mutationFn: async (input: Partial<SupportTicket>) => {
      if (!user) throw new Error('Não autenticado');
      
      const titulo = input.title?.trim();
      if (!titulo) throw new Error('Informe um título para o ticket');

      // subject e NOT NULL sem default no banco e a UI so preenche title:
      // sem este espelho todo INSERT falha com 23502.
      const insertData = {
        ...input,
        title: titulo,
        subject: titulo,
        user_id: user.id,
      };
      
      // Remove metadata fields that Supabase handles automatically
      if ('id' in insertData) delete insertData.id;
      if ('created_at' in insertData) delete insertData.created_at;
      if ('updated_at' in insertData) delete insertData.updated_at;

      const { error } = await supabase.from('support_tickets').insert(insertData as unknown as TablesInsert<'support_tickets'>);
      if (error) throw error;
    },
    onSuccess: () => { qc.invalidateQueries({ queryKey: key }); toast.success('Ticket criado!'); },
    onError: (e: Error) => toast.error(parseApiError(e)),
  });

  const update = useMutation({
    mutationFn: async ({ id, ...updates }: Partial<SupportTicket> & { id: string }) => {
      if (!user) throw new Error('Não autenticado');
      const resolved = updates.status === 'resolved' || updates.status === 'closed';
      const updateData = {
        ...updates,
        ...(resolved ? { resolved_at: new Date().toISOString() } : {})
      };
      
      if ('created_at' in updateData) delete (updateData as Record<string, unknown>).created_at;
      
      const { error } = await supabase.from('support_tickets')
        .update(updateData as unknown as TablesUpdate<'support_tickets'>)
        .eq('user_id', user!.id)
        .eq('id', id);
      if (error) throw error;
    },
    onSuccess: () => { qc.invalidateQueries({ queryKey: key }); toast.success('Ticket atualizado!'); },
    onError: (e: Error) => toast.error(parseApiError(e)),
  });

  const remove = useMutation({
    mutationFn: async (id: string) => {
      if (!user) throw new Error('Não autenticado');
      const { error } = await supabase.from('support_tickets').delete().eq('user_id', user.id).eq('id', id);
      if (error) throw error;
    },
    onSuccess: () => { qc.invalidateQueries({ queryKey: key }); toast.success('Ticket removido!'); },
    onError: (e: Error) => toast.error(parseApiError(e)),
  });

  return { tickets, isLoading, create, update, remove };
}

export function useTicketComments(ticketId?: string) {
  const { user } = useAuth();
  const qc = useQueryClient();
  const key = ['ticket-comments', ticketId];

  const { data: comments = [], isLoading } = useQuery({
    queryKey: key,
    queryFn: async () => {
      if (!ticketId) return [];
      const { data, error } = await supabase
        .from('ticket_comments')
        .select('id, ticket_id, user_id, content, is_internal, created_at')
        .eq('ticket_id', ticketId)
        .order('created_at')
        .limit(200);
      if (error) throw error;
      return (data || []) as TicketComment[];
    },
    enabled: !!ticketId,
  });

  const addComment = useMutation({
    mutationFn: async ({ content, isInternal }: { content: string; isInternal?: boolean }) => {
      if (!ticketId) throw new Error('Ticket ID required');
      if (!user) throw new Error('Não autenticado');
      const { error } = await supabase.from('ticket_comments').insert({
        ticket_id: ticketId,
        user_id: user.id,
        content,
        is_internal: isInternal || false,
      });
      if (error) throw error;
    },
    onSuccess: () => qc.invalidateQueries({ queryKey: key }),
    onError: (e: Error) => toast.error(parseApiError(e)),
  });

  return { comments, isLoading, addComment };
}
