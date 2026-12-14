import { useMemo } from 'react';
import { useQuery } from '@tanstack/react-query';
import { supabase } from '@/integrations/supabase/client';
import type { Tables } from '@/integrations/supabase/types';
import { useAuth } from '@/hooks/useAuth';
import { detectDuplicates, type DedupRecord, type DuplicatePair } from '@/lib/fuzzyDedup';
import { logger } from '@/lib/logger';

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

/** Recorte de amostra: sustenta o matching difuso (nome/email parecidos) em volume pequeno. */
const SAMPLE_LIMIT = 2000;
/** Tamanho do lote de `.in('id', ...)`: lote grande demais estoura o limite de URL do PostgREST. */
const ID_BATCH = 100;

const CONTACT_DEDUP_COLUMNS = 'id, first_name, last_name, email, phone, whatsapp, company_id' as const;
const COMPANY_DEDUP_COLUMNS = 'id, nome_crm, cnpj' as const;

type ContactDedupRow = Pick<
  Tables<'contacts'>,
  'id' | 'first_name' | 'last_name' | 'email' | 'phone' | 'whatsapp' | 'company_id'
>;
type CompanyDedupRow = Pick<Tables<'companies'>, 'id' | 'nome_crm' | 'cnpj'>;

function chunk<T>(items: T[]): T[][] {
  const batches: T[][] = [];
  for (let offset = 0; offset < items.length; offset += ID_BATCH) {
    batches.push(items.slice(offset, offset + ID_BATCH));
  }
  return batches;
}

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
 * IDs que o servidor já sabe duplicados: mesmo CNPJ em `companies` (todos os registros,
 * não só um recorte). A RPC é SECURITY INVOKER, então o RLS de `companies` já limita
 * o resultado ao que o usuário pode ver.
 */
async function fetchDuplicateCompanyIds(): Promise<string[]> {
  const { data, error } = await supabase.rpc('find_duplicate_companies_v2');
  if (error) {
    logger.warn('[useDedupEngine] find_duplicate_companies_v2 falhou; resta a amostra da carteira:', error);
    return [];
  }
  return Array.from(new Set((data ?? []).flatMap(row => row.company_ids ?? [])));
}

/** IDs que o servidor já sabe duplicados: mesmo email em `contact_emails`. */
async function fetchDuplicateContactIds(): Promise<string[]> {
  const { data, error } = await supabase.rpc('find_duplicate_contacts');
  if (error) {
    logger.warn('[useDedupEngine] find_duplicate_contacts falhou; resta a amostra da carteira:', error);
    return [];
  }
  return Array.from(new Set((data ?? []).flatMap(row => row.ids ?? [])));
}

/**
 * A varredura é a união de dois conjuntos: os grupos que o servidor aponta (mesmo CNPJ
 * na empresa, mesmo email no contato) e uma amostra da carteira. Os grupos cobrem a base
 * inteira com uma consulta agregada barata; a amostra mantém o matching difuso por nome,
 * que não tem índice no servidor e não cabe em 60 mil linhas no navegador.
 */
async function fetchContacts(userId: string): Promise<DedupRecord[]> {
  const [sample, groupIds] = await Promise.all([
    supabase
      .from('contacts')
      .select(CONTACT_DEDUP_COLUMNS)
      .eq('user_id', userId)
      .is('deleted_at', null)
      .limit(SAMPLE_LIMIT),
    fetchDuplicateContactIds(),
  ]);
  if (sample.error) throw sample.error;

  const byId = new Map<string, DedupRecord>();
  for (const row of (sample.data ?? []) as ContactDedupRow[]) byId.set(row.id, toContactRecord(row));

  const missing = groupIds.filter(id => !byId.has(id));
  for (const batch of chunk(missing)) {
    const { data, error } = await supabase
      .from('contacts')
      .select(CONTACT_DEDUP_COLUMNS)
      .eq('user_id', userId)
      .is('deleted_at', null)
      .in('id', batch);
    if (error) throw error;
    for (const row of (data ?? []) as ContactDedupRow[]) {
      if (!byId.has(row.id)) byId.set(row.id, toContactRecord(row));
    }
  }

  return Array.from(byId.values());
}

async function fetchCompanies(userId: string): Promise<DedupRecord[]> {
  const [sample, groupIds] = await Promise.all([
    supabase
      .from('companies')
      .select(COMPANY_DEDUP_COLUMNS)
      .eq('user_id', userId)
      .is('deleted_at', null)
      .limit(SAMPLE_LIMIT),
    fetchDuplicateCompanyIds(),
  ]);
  if (sample.error) throw sample.error;

  const byId = new Map<string, CompanyDedupRow>();
  for (const row of (sample.data ?? []) as CompanyDedupRow[]) byId.set(row.id, row);

  const missing = groupIds.filter(id => !byId.has(id));
  for (const batch of chunk(missing)) {
    const { data, error } = await supabase
      .from('companies')
      .select(COMPANY_DEDUP_COLUMNS)
      .eq('user_id', userId)
      .is('deleted_at', null)
      .in('id', batch);
    if (error) throw error;
    for (const row of (data ?? []) as CompanyDedupRow[]) {
      if (!byId.has(row.id)) byId.set(row.id, row);
    }
  }

  if (!byId.size) return [];
  const data = Array.from(byId.values());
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
