import { useMemo } from 'react';
import { useQuery } from '@tanstack/react-query';
import { supabase } from '@/integrations/supabase/client';
import type { Tables } from '@/integrations/supabase/types';
import { useAuth } from '@/hooks/useAuth';
import { detectDuplicates, type DedupRecord, type DuplicatePair } from '@/lib/fuzzyDedup';

export type DedupEntity = 'contacts' | 'companies';

export async function fetchCompanyDedupRelations(ids: string[], userId: string) {
  const emails = new Map<string, Pick<Tables<'company_emails'>, 'email' | 'is_primary'>>();
  const phones = new Map<string, Pick<Tables<'company_phones'>, 'numero' | 'is_primary'>>();
  for (let offset = 0; offset < ids.length; offset += 100) {
    const batch = ids.slice(offset, offset + 100);
    await Promise.all([
      (async () => {
        let cursor: string | undefined;
        for (;;) {
          let query = supabase.from('company_emails')
            .select('id, company_id, email, is_primary, companies!inner(user_id)')
            .eq('companies.user_id', userId).in('company_id', batch)
            .order('id', { ascending: true }).limit(500);
          if (cursor) query = query.gt('id', cursor);
          const { data, error } = await query;
          if (error) throw error;
          if (!data) throw new Error('Resposta inválida ao consultar emails de empresas.');
          for (const row of data) {
            const current = emails.get(row.company_id);
            if (!current || (!current.is_primary && row.is_primary)) emails.set(row.company_id, row);
          }
          if (data.length < 500) break;
          const nextCursor = data[data.length - 1].id;
          if (cursor && nextCursor <= cursor) throw new Error('A paginação dos emails não avançou.');
          cursor = nextCursor;
        }
      })(),
      (async () => {
        let cursor: string | undefined;
        for (;;) {
          let query = supabase.from('company_phones')
            .select('id, company_id, numero, is_primary, companies!inner(user_id)')
            .eq('companies.user_id', userId).in('company_id', batch)
            .order('id', { ascending: true }).limit(500);
          if (cursor) query = query.gt('id', cursor);
          const { data, error } = await query;
          if (error) throw error;
          if (!data) throw new Error('Resposta inválida ao consultar telefones de empresas.');
          for (const row of data) {
            const current = phones.get(row.company_id);
            if (!current || (!current.is_primary && row.is_primary)) phones.set(row.company_id, row);
          }
          if (data.length < 500) break;
          const nextCursor = data[data.length - 1].id;
          if (cursor && nextCursor <= cursor) throw new Error('A paginação dos telefones não avançou.');
          cursor = nextCursor;
        }
      })(),
    ]);
  }
  return { emails, phones };
}

/** Página pedida ao PostgREST (teto padrão do servidor). */
const PAGE_SIZE = 1000;

const CONTACT_DEDUP_COLUMNS = 'id, first_name, last_name, email, phone, whatsapp, company_id' as const;
const COMPANY_DEDUP_COLUMNS = 'id, nome_crm, cnpj' as const;

type ContactDedupRow = Pick<
  Tables<'contacts'>,
  'id' | 'first_name' | 'last_name' | 'email' | 'phone' | 'whatsapp' | 'company_id'
>;
type CompanyDedupRow = Pick<Tables<'companies'>, 'id' | 'nome_crm' | 'cnpj'>;

function toContactRecord(c: ContactDedupRow): DedupRecord {
  return {
    id: c.id,
    name: `${c.first_name ?? ''} ${c.last_name ?? ''}`.trim() || null,
    email: c.email,
    phone: c.phone || c.whatsapp,
    company_id: c.company_id,
  };
}

/**
 * Lê a carteira inteira em páginas por `id`. Só para na página vazia: se o servidor
 * devolver menos que o pedido por ter um teto menor, a varredura não é truncada.
 */
async function fetchAllRows<T extends { id: string }>(
  page: (after: string | undefined) => PromiseLike<{ data: T[] | null; error: unknown }>,
): Promise<T[]> {
  const rows: T[] = [];
  let cursor: string | undefined;
  for (;;) {
    const { data, error } = await page(cursor);
    if (error) throw error;
    if (!data) throw new Error('Resposta inválida ao varrer a base.');
    if (!data.length) return rows;
    for (const row of data) rows.push(row);
    const nextCursor = data[data.length - 1].id;
    if (cursor && nextCursor <= cursor) throw new Error('A paginação da base não avançou.');
    cursor = nextCursor;
  }
}

async function fetchContacts(userId: string): Promise<DedupRecord[]> {
  const rows = await fetchAllRows<ContactDedupRow>(after => {
    let query = supabase
      .from('contacts')
      .select(CONTACT_DEDUP_COLUMNS)
      .eq('user_id', userId)
      .is('deleted_at', null)
      .order('id', { ascending: true })
      .limit(PAGE_SIZE);
    if (after) query = query.gt('id', after);
    return query;
  });
  return rows.map(toContactRecord);
}

async function fetchCompanies(userId: string): Promise<DedupRecord[]> {
  const data = await fetchAllRows<CompanyDedupRow>(after => {
    let query = supabase
      .from('companies')
      .select(COMPANY_DEDUP_COLUMNS)
      .eq('user_id', userId)
      .is('deleted_at', null)
      .order('id', { ascending: true })
      .limit(PAGE_SIZE);
    if (after) query = query.gt('id', after);
    return query;
  });

  if (!data.length) return [];
  const { emails, phones } = await fetchCompanyDedupRelations(data.map(c => c.id), userId);
  return data.map(c => ({
    id: c.id,
    name: c.nome_crm,
    email: emails.get(c.id)?.email ?? null,
    phone: phones.get(c.id)?.numero ?? null,
    cnpj: c.cnpj,
  }));
}

export function useDedupEngine(entity: DedupEntity, threshold = 0.82) {
  const { user } = useAuth();
  const query = useQuery({
    queryKey: ['dedup-source', entity, user?.id],
    queryFn: () => (entity === 'contacts' ? fetchContacts(user!.id) : fetchCompanies(user!.id)),
    enabled: !!user,
    staleTime: 5 * 60 * 1000,
    refetchOnWindowFocus: false,
  });

  const pairs: DuplicatePair[] = useMemo(() => {
    if (!query.data) return [];
    return detectDuplicates(query.data, { threshold });
  }, [query.data, threshold]);

  return {
    ...query,
    pairs,
    totalScanned: query.data?.length ?? 0,
  };
}
