import { createClient, type SupabaseClient } from 'npm:@supabase/supabase-js@2';
import { tracedLogger } from "../_shared/tracing.ts";

const log = tracedLogger("evolution-webhook", "helpers");

export type SupabaseAdminClient = SupabaseClient;

export function jsonResponse(data: unknown, status = 200) {
  return new Response(JSON.stringify(data), {
    status,
    headers: { 'Content-Type': 'application/json' },
  });
}

export async function resolveInstanceOwner(supabase: SupabaseAdminClient, instance: string): Promise<string | null> {
  const { data, error } = await supabase.from('whatsapp_instances')
    .select('user_id').eq('instance_name', instance).limit(2);
  if (error) throw new Error('Não foi possível confirmar o proprietário da instância');
  return data?.length === 1 && data[0].user_id ? data[0].user_id : null;
}

// UUID estável a partir da chave do evento: a chave primária de `interactions` recusa a
// segunda gravação (23505) na reentrega, sem precisar de índice novo.
export async function idDeterministico(chave: string): Promise<string> {
  const hash = new Uint8Array(await crypto.subtle.digest('SHA-256', new TextEncoder().encode(chave)));
  hash[6] = (hash[6] & 0x0f) | 0x80; // UUID versão 8
  hash[8] = (hash[8] & 0x3f) | 0x80;
  const hex = Array.from(hash.subarray(0, 16), b => b.toString(16).padStart(2, '0')).join('');
  return `${hex.slice(0, 8)}-${hex.slice(8, 12)}-${hex.slice(12, 16)}-${hex.slice(16, 20)}-${hex.slice(20)}`;
}

type ContatoExterno = { id: string; company_id: string | null; first_name: string | null; last_name: string | null };

// O id do banco externo não serve como `contact_id` local (FK para contacts): devolve o
// contato local de mesmo id ou cria um com os dados do externo.
async function garantirContatoLocal(supabase: SupabaseAdminClient, externo: ContatoExterno, userId: string, phone: string): Promise<{ id: string; company_id: string | null }> {
  const { data: locais, error: localError } = await supabase.from('contacts')
    .select('id, company_id').eq('id', externo.id).eq('user_id', userId).limit(1);
  if (localError) throw new Error('Não foi possível consultar os contatos locais');
  if (locais && locais.length > 0) return locais[0];

  let companyId: string | null = null;
  if (externo.company_id) {
    const { data: empresas, error: empresaError } = await supabase.from('companies')
      .select('id').eq('id', externo.company_id).eq('user_id', userId).limit(1);
    if (empresaError) throw new Error('Não foi possível consultar a empresa local');
    companyId = empresas && empresas.length > 0 ? externo.company_id : null;
  }

  const { data: criado, error: createError } = await supabase.from('contacts')
    .insert({
      user_id: userId,
      first_name: externo.first_name || 'WhatsApp',
      last_name: externo.last_name || phone,
      company_id: companyId,
      whatsapp: phone,
      phone,
      notes: 'Contato copiado do banco externo via WhatsApp (Evolution API)',
      relationship_stage: 'unknown',
      sentiment: 'neutral',
    })
    .select('id, company_id')
    .single();
  if (createError) {
    console.error('Error creating contact:', createError.message);
    throw new Error('Não foi possível criar o contato');
  }
  return criado;
}

// Busca contato pelo telefone: primeiro no banco local, depois no externo
export async function findContactByPhone(supabase: SupabaseAdminClient, phoneNumber: string, userId: string): Promise<{
  contactId: string | null;
  userId: string | null;
  companyId: string | null;
  source: 'local' | 'external' | 'created' | null;
}> {
  // Normaliza o telefone removendo caracteres não numéricos
  const cleanPhone = phoneNumber.replace(/\D/g, '');

  // Testa diferentes formatos de telefone
  const phoneVariants = [cleanPhone];
  // Para números iniciados em 55 (Brasil), tenta também sem o código do país
  if (cleanPhone.startsWith('55') && cleanPhone.length >= 12) {
    phoneVariants.push(cleanPhone.substring(2));
  }
  // Para os demais, tenta também com o código do país
  if (!cleanPhone.startsWith('55') && cleanPhone.length >= 10) {
    phoneVariants.push('55' + cleanPhone);
  }

  // 1. Busca contatos LOCAIS numa consulta com todas as variantes via OR
  const localOrFilter = phoneVariants.map(v => `whatsapp.eq.${v},phone.eq.${v}`).join(',');
  const { data: localContacts, error: localError } = await supabase
    .from('contacts')
    .select('id, user_id, company_id')
    .eq('user_id', userId)
    .or(localOrFilter)
    .limit(1);
  if (localError) throw new Error('Não foi possível consultar os contatos locais');

  if (localContacts && localContacts.length > 0) {
    return {
      contactId: localContacts[0].id,
      userId,
      companyId: localContacts[0].company_id,
      source: 'local',
    };
  }

  // 2. Busca no banco EXTERNO de contatos
  const externalUrl = Deno.env.get('EXTERNAL_SUPABASE_URL');
  const externalKey = Deno.env.get('EXTERNAL_SUPABASE_SERVICE_ROLE_KEY');

  if (externalUrl && externalKey) {
    const externalSupabase = createClient(externalUrl, externalKey);

    // Consulta única com todas as variantes via OR
    const extOrFilter = phoneVariants.map(v => `whatsapp.eq.${v},phone.eq.${v}`).join(',');
    const { data: extContacts, error: extError } = await externalSupabase
      .from('contacts')
      .select('id, company_id, first_name, last_name, cargo, whatsapp, phone')
      .eq('user_id', userId)
      .or(extOrFilter)
      .limit(1);

    if (extError) {
      throw new Error('Não foi possível consultar os contatos externos');
    } else if (extContacts && extContacts.length > 0) {
      const local = await garantirContatoLocal(supabase, extContacts[0], userId, cleanPhone);

      return {
        contactId: local.id,
        userId,
        companyId: local.company_id,
        source: 'external',
      };
    }
  } else {
    log.info('External DB credentials not configured, skipping external search');
  }

  // 3. Se não houver correspondência, cria contato local
  // Criação de contato para telefone sem correspondência;

  const { data: newContact, error: createError } = await supabase
    .from('contacts')
    .insert({
      user_id: userId,
      first_name: 'WhatsApp',
      last_name: cleanPhone,
      whatsapp: cleanPhone,
      phone: cleanPhone,
      notes: `Contato criado automaticamente via WhatsApp (Evolution API)`,
      relationship_stage: 'unknown',
      sentiment: 'neutral',
    })
    .select('id, user_id, company_id')
    .single();

  if (createError) {
    console.error('Error creating contact:', createError.message);
    throw new Error('Não foi possível criar o contato');
  }

  // Novo contato criado: ${newContact.id}`);
  return {
    contactId: newContact.id,
    userId,
    companyId: null,
    source: 'created',
  };
}
