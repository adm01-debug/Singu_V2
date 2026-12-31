import { useEffect, useMemo } from 'react';
import { aoAtualizarContato } from '@/lib/automationTriggers';
import { useQuery, useQueryClient } from '@tanstack/react-query';
import { supabase } from '@/integrations/supabase/client';
import { useAuth } from '@/hooks/useAuth';
import { useToast } from '@/hooks/use-toast';
import { queryExternalData } from '@/lib/externalData';
import { parseApiError } from '@/lib/errorMessages';
import { normalizeExternalContact } from '@/hooks/useContacts';
// To reuse normalization logic if possible, but let's define it or import it properly.
// Wait, useContacts is a hook. I should probably move normalizeExternalContact to a lib file.
import type { Tables, TablesUpdate, Json } from '@/integrations/supabase/types';
import { logger } from "@/lib/logger";

export type Contact = Tables<'contacts'>;
export type Company = Tables<'companies'>;
export type Interaction = Tables<'interactions'>;
export type Insight = Tables<'insights'>;
export type Alert = Tables<'alerts'>;

/** Contato com o nome do responsável já resolvido — campo derivado, não persistido. */
export type ContactWithOwner = Contact & { assigned_by_name?: string | null };

export interface ContactDetailData {
  contact: Contact | null;
  company: Company | null;
  interactions: Interaction[];
  insights: Insight[];
  alerts: Alert[];
}

function shouldRetryContactDetail(failureCount: number, error: unknown): boolean {
  if (failureCount >= 3 || !error || typeof error !== 'object') return false;
  const { code, status, name, message } = error as {
    code?: unknown; status?: unknown; name?: unknown; message?: unknown;
  };
  if (name === 'AbortError') return false;

  if (typeof code === 'string' && /^(?:[0-9A-Z]{5}|PGRST\d{3})$/.test(code)) {
    if (code === '08P01') return false;
    return /^(?:08|53)/.test(code)
      || ['40001', '40P01', '55P03', '57014', '57P01', '57P02', '57P03', 'PGRST000', 'PGRST001', 'PGRST002', 'PGRST003'].includes(code);
  }

  const httpStatus = Number(status
    ?? (typeof code === 'string' && /^\d{3}$/.test(code) ? code : undefined)
    ?? (typeof message === 'string' ? message.match(/^Edge function error \[(\d{3})\]:/)?.[1] : undefined));
  if (httpStatus > 0) return [408, 429, 500, 502, 503, 504, 520, 521, 522, 523, 524].includes(httpStatus);

  return typeof message === 'string' && /network|failed to fetch|fetch failed|timeout|timed out/i.test(message);
}

export function useContactDetail(contactId: string | undefined) {
  const { user } = useAuth();
  const { toast } = useToast();
  const queryClient = useQueryClient();

  const queryKey = useMemo(() => ['contact', user?.id, contactId], [user?.id, contactId]);

  const { data, isLoading: loading, error: queryError, refetch } = useQuery<ContactDetailData>({
    queryKey,
    enabled: !!user && !!contactId,
    retry: shouldRetryContactDetail,
    queryFn: async (): Promise<ContactDetailData> => {
      // Start secondary queries immediately — they only need contactId (known upfront)
      const secondaryPromise = Promise.all([
        supabase.from('interactions').select('*').eq('contact_id', contactId!).eq('user_id', user!.id).order('created_at', { ascending: false }).limit(50),
        supabase.from('insights').select('*').eq('contact_id', contactId!).eq('user_id', user!.id).eq('dismissed', false).order('created_at', { ascending: false }).limit(20),
        supabase.from('alerts').select('*').eq('contact_id', contactId!).eq('user_id', user!.id).eq('dismissed', false).order('created_at', { ascending: false }).limit(10),
      ]);

      // 1. Fetch contact (runs in parallel with secondary queries above)
      const { data: localContact, error: contactError } = await supabase
        .from('contacts')
        .select('*')
        .eq('id', contactId!)
        .eq('user_id', user!.id)
        .maybeSingle();

      if (contactError) throw contactError;

      let contactData: ContactWithOwner | null = null;
      if (localContact) {
        contactData = normalizeExternalContact(localContact as unknown as Record<string, unknown>);
      } else {
        const { data: externalContacts, error: externalContactError } = await queryExternalData<Contact>({
          table: 'contacts',
          filters: [{ type: 'eq', column: 'id', value: contactId! }],
        });
        if (externalContactError) throw externalContactError;
        contactData = externalContacts?.[0] ? normalizeExternalContact(externalContacts[0] as unknown as Record<string, unknown>) : null;
      }

      if (!contactData) return { contact: null, company: null, interactions: [], insights: [], alerts: [] };

      const confirmed = queryClient.getQueryData<ContactDetailData>(queryKey)?.contact;
      if (confirmed && confirmed.version > contactData.version) contactData = confirmed;

      // 2. Fetch company (depends on contactData.company_id — must be sequential)
      let companyData: Company | null = null;
      if (contactData.company_id) {
        const { data: localCompany, error: companyError } = await supabase.from('companies').select('*').eq('id', contactData.company_id).eq('user_id', user!.id).maybeSingle();
        if (companyError) throw companyError;
        if (localCompany) {
          companyData = localCompany;
        } else {
          const { data: companyResult, error: externalCompanyError } = await queryExternalData<Company>({
            table: 'companies',
            filters: [{ type: 'eq', column: 'id', value: contactData.company_id }],
          });
          if (externalCompanyError) throw externalCompanyError;
          companyData = companyResult?.[0] || null;
        }
      }

      // 3. Collect secondary data (already in-flight since query start)
      const [interactionsRes, insightsRes, alertsRes] = await secondaryPromise;
      for (const result of [interactionsRes, insightsRes, alertsRes]) {
        if (result.error) throw result.error;
      }

<<<<<<< HEAD
      // 4. Nome do responsavel pelo contato (assigned_by_id). Sem ele o card do contato mostra
      //    so o numero; 448 contatos tem responsavel e nenhum deles tinha o nome carregado aqui.
      const responsavelId = contactData.assigned_by_id;
      if (responsavelId) {
        const { data: responsavel } = await supabase
          .from('users_public')
          .select('id, name')
          .eq('id', responsavelId)
          .maybeSingle();
        if (responsavel?.name) {
          contactData = { ...contactData, assigned_by_name: responsavel.name } as Contact;
        }
      }

||||||| 5a87a3c59
=======
      // 4. Resolve o nome do responsável do vínculo legado. `assigned_by_name` é derivado
      //    (não existe em `contacts`), então só é anexado ao retorno quando resolvido.
      const ownerId = contactData.assigned_by_id;
      const contactWithOwner: ContactWithOwner = contactData;
      if (ownerId && !contactWithOwner.assigned_by_name) {
        const { data: owner } = await supabase
          .from('users_public')
          .select('id, name')
          .eq('id', ownerId)
          .maybeSingle();
        if (owner?.name) contactData = { ...contactData, assigned_by_name: owner.name };
      }

>>>>>>> origin/claude/lote5-restante-261229-1800
      return {
        contact: contactData,
        company: companyData,
        interactions: interactionsRes.data || [],
        insights: insightsRes.data || [],
        alerts: alertsRes.data || [],
      };
    },
    staleTime: 5 * 60 * 1000,
    refetchOnWindowFocus: false,
  });

  const error = queryError ? parseApiError(queryError, 'Não foi possível consultar o contato.') : null;


  // Set up realtime subscription for updates — wrapped in try/catch so a
  // failing realtime channel (table not in supabase_realtime publication,
  // or channel reused after subscribe) doesn't crash the contact detail page.
  // Polling via staleTime handles refresh; realtime is a nicety.
  useEffect(() => {
    if (!user || !contactId) return;

    let channelRef: ReturnType<typeof supabase.channel> | null = null;
    try {
      channelRef = supabase
        .channel(`contact-detail-${contactId}`)
        .on('postgres_changes', { event: '*', schema: 'public', table: 'contacts', filter: `id=eq.${contactId}` }, () => {
          queryClient.invalidateQueries({ queryKey });
        })
        .on('postgres_changes', { event: '*', schema: 'public', table: 'interactions', filter: `contact_id=eq.${contactId}` }, () => {
          queryClient.invalidateQueries({ queryKey });
        })
        .on('postgres_changes', { event: '*', schema: 'public', table: 'insights', filter: `contact_id=eq.${contactId}` }, () => {
          queryClient.invalidateQueries({ queryKey });
        })
        .on('postgres_changes', { event: '*', schema: 'public', table: 'alerts', filter: `contact_id=eq.${contactId}` }, () => {
          queryClient.invalidateQueries({ queryKey });
        })
        .subscribe();
    } catch {
      // Realtime unavailable — polling handles refresh
    }

    return () => {
      if (channelRef) supabase.removeChannel(channelRef);
    };
  }, [user, contactId, queryClient, queryKey]);

  const updateContact = async (updates: TablesUpdate<'contacts'>) => {
    if (!user || !contactId) return null;

    try {
      await queryClient.cancelQueries({ queryKey, exact: true });
      let query = supabase.from('contacts').update(updates).eq('user_id', user.id).eq('id', contactId);
      const currentVersion = data?.contact?.version;
      if (currentVersion !== undefined && currentVersion !== null) query = query.eq('version', currentVersion);

      const { data: updatedContact, error } = await query.select().maybeSingle();

      if (error) throw error;
      if (!updatedContact) throw new Error('Contato não encontrado ou concorrência detectada.');
      aoAtualizarContato(contactId, data?.contact, updates);

      await queryClient.cancelQueries({ queryKey, exact: true });
      queryClient.setQueryData(queryKey, (prev: ContactDetailData | undefined) => {
        if (!prev?.contact || prev.contact.version > updatedContact.version) return prev;
        return { ...prev, contact: updatedContact };
      });
      if (queryClient.getQueryData<ContactDetailData>(queryKey)?.contact) {
        await queryClient.invalidateQueries({ queryKey, exact: true });
      }
      toast({ title: 'Contato atualizado', description: 'As alterações foram salvas.' });
      return updatedContact;
    } catch (err) {
      logger.error('Error updating contact:', err);
      toast({ title: 'Erro ao atualizar contato', description: 'Verifique os dados e tente novamente.', variant: 'destructive' });
      return null;
    }
  };

  const updateBehavior = async (behavior: Record<string, unknown>) => {
    const currentBehavior = (data?.contact?.behavior as Record<string, unknown>) || {};
    return updateContact({ behavior: { ...currentBehavior, ...behavior } as Json });
  };

  const addInteraction = async (interaction: Omit<Tables<'interactions'>, 'id' | 'created_at' | 'user_id'>) => {
    if (!user || !contactId) return null;

    try {
      const { data: newInteraction, error } = await supabase.from('interactions').insert({ ...interaction, contact_id: contactId, user_id: user.id }).select().maybeSingle();
      if (error) throw error;
      if (!newInteraction) throw new Error('Falha ao registrar interação.');

      queryClient.invalidateQueries({ queryKey });
      toast({ title: 'Interação registrada', description: 'A interação foi salva com sucesso.' });
      return newInteraction;
    } catch (err) {
      logger.error('Error adding interaction:', err);
      toast({ title: 'Erro ao registrar interação', description: 'Verifique os dados e tente novamente.', variant: 'destructive' });
      return null;
    }
  };

  const dismissAlert = async (alertId: string) => {
    if (!user) return;
    try {
      const { error } = await supabase.from('alerts').update({ dismissed: true }).eq('user_id', user.id).eq('id', alertId);
      if (error) throw error;
      queryClient.invalidateQueries({ queryKey });
      toast({ title: 'Alerta dispensado' });
    } catch (err) {
      logger.error('Error dismissing alert:', err);
    }
  };

  const dismissInsight = async (insightId: string) => {
    if (!user) return;
    try {
      const { error } = await supabase.from('insights').update({ dismissed: true }).eq('user_id', user.id).eq('id', insightId);
      if (error) throw error;
      queryClient.invalidateQueries({ queryKey });
      toast({ title: 'Insight dispensado' });
    } catch (err) {
      logger.error('Error dismissing insight:', err);
    }
  };

  return {
    contact: data?.contact || null,
    company: data?.company || null,
    interactions: data?.interactions || [],
    insights: data?.insights || [],
    alerts: data?.alerts || [],
    loading,
    error,
    refetch,
    updateContact,
    updateBehavior,
    addInteraction,
    dismissAlert,
    dismissInsight,
  };
}
