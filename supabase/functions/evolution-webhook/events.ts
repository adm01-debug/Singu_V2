import { jsonResponse, findContactByPhone, idDeterministico, type SupabaseAdminClient } from "./helpers.ts";
import { readEventData, connectionUpdateData, contactsUpsertData, presenceUpdateData, callData } from "./payload.ts";
import { bestEffortWrite } from "../_shared/best-effort-write.ts";
import { tracedLogger } from "../_shared/tracing.ts";

const log = tracedLogger("evolution-webhook", "events");

// ========================
// CONNECTION.UPDATE - Mudança de estado da conexão da instância
// ========================
export async function handleConnectionUpdate(supabase: SupabaseAdminClient, payload: unknown, instance: string, userId: string) {
  const data = readEventData(payload, connectionUpdateData);
  const state = data?.state; // Aberta, fechada ou conectando

  // Conexão da instância ${instance}: ${state}`);

  const updates: Record<string, unknown> = {
    status: state === 'open' ? 'connected' : state === 'close' ? 'disconnected' : 'connecting',
    updated_at: new Date().toISOString(),
  };

  if (state === 'open') {
    updates.last_connected_at = new Date().toISOString();
  }

  const { error } = await supabase
    .from('whatsapp_instances')
    .update(updates)
    .eq('user_id', userId)
    .eq('instance_name', instance);

  if (error) {
    console.error('Error updating instance status:', error);
  }

  return jsonResponse({ status: 'success', instance, state });
}

// ========================
// CONTACTS.UPSERT - Contato do WhatsApp sincronizado
// ========================
export async function handleContactsUpsert(supabase: SupabaseAdminClient, payload: unknown, instance: string, userId: string) {
  const data = readEventData(payload, contactsUpsertData);

  if (!data?.id) {
    return jsonResponse({ status: 'ignored', reason: 'no contact data' });
  }

  const phoneNumber = data.id?.replace('@s.whatsapp.net', '');
  const profileName = data.pushName || data.name;

  if (profileName && phoneNumber) {
    // Atualiza contatos existentes com dados do perfil do WhatsApp
    const { error } = await supabase
      .from('contacts')
      .update({
        avatar_url: data.profilePictureUrl || undefined,
        updated_at: new Date().toISOString(),
      })
      .eq('user_id', userId)
      .or(`whatsapp.eq.${phoneNumber},phone.eq.${phoneNumber}`)
      .is('avatar_url', null); // Atualiza somente contatos sem avatar personalizado (IS NULL)

    if (error) {
      // Contato não encontrado para atualização da presença;
    }
  }

  return jsonResponse({ status: 'success', phone: phoneNumber });
}

// ========================
// PRESENCE.UPDATE - Estado online/offline/digitando
// ========================
export async function handlePresenceUpdate(supabase: SupabaseAdminClient, payload: unknown, instance: string) {
  const data = readEventData(payload, presenceUpdateData);
  // Atualizações de presença são efêmeras; não persistimos seus detalhes
  // Atualização de presença: ${data?.id} -> ${JSON.stringify(data?.presences)}`);
  return jsonResponse({ status: 'logged', presenceId: data?.id });
}

// ========================
// CALL - Chamada de voz/vídeo recebida
// ========================

// O canal 'call' do Histórico unificado lê `call_logs` (src/hooks/useUnifiedHistory.ts).
// Até aqui só `interactions` era gravada, então a tabela não tinha escritor.
const CALL_NO_ANSWER = ['unanswered', 'not-answered', 'no-answer', 'missed', 'rejected', 'declined', 'offer', 'ringing'];

function callStatus(raw: unknown): string {
  const status = String(raw ?? '').trim().toLowerCase();
  if (!status) return 'completed';
  if (status === 'busy') return 'busy';
  if (status === 'failed' || status === 'error') return 'failed';
  return CALL_NO_ANSWER.includes(status) ? 'no-answer' : 'completed';
}

function callDuration(raw: unknown): number {
  const seconds = Math.floor(Number(raw));
  return Number.isFinite(seconds) && seconds > 0 ? seconds : 0;
}

export async function handleCall(supabase: SupabaseAdminClient, payload: unknown, instance: string, userId: string) {
  const data = readEventData(payload, callData);
  const phoneNumber = data?.from?.replace('@s.whatsapp.net', '');

  log.info(`Call from ${phoneNumber}, isVideo: ${data?.isVideo}`);

  // Busca o contato
  if (phoneNumber) {
    const { contactId, companyId } = await findContactByPhone(supabase, phoneNumber, userId);

    if (contactId && userId) {
      const callId = data?.id || data?.callId;
      // Uma interação por ligação: reentrega e mudança de status repetem o mesmo id
      const chaveLigacao = callId ? `evolution:call:${instance}:${callId}` : null;
      const identificacao = chaveLigacao
        ? { id: await idDeterministico(`${userId}:${chaveLigacao}`), external_id: chaveLigacao.slice(0, 100), source_system: 'evolution' }
        : {};

      // direction e NOT NULL sem default: sem este campo o trigger de
      // normalizacao gravava a chamada recebida como 'outbound'.
      const { data: interaction, error: interactionError } = await supabase.from('interactions').insert({
        ...identificacao,
        contact_id: contactId,
        company_id: companyId,
        user_id: userId,
        type: 'call',
        title: `Chamada ${data?.isVideo ? 'de Vídeo' : 'de Voz'} (WhatsApp)`,
        content: `Chamada ${data?.isVideo ? 'de vídeo' : 'de voz'} recebida via WhatsApp. Status: ${data?.status || 'recebida'}`,
        sentiment: 'neutral',
        initiated_by: 'them',
        direction: 'inbound',
        tags: ['evolution-api', 'auto-imported', data?.isVideo ? 'video-call' : 'voice-call'],
      }).select('id').maybeSingle();

      if (interactionError && !(chaveLigacao && interactionError.code === '23505')) {
        console.error('evolution-webhook: falha ao registrar a chamada', interactionError.message);
        return jsonResponse({ status: 'error', from: phoneNumber, error: interactionError.message }, 500);
      }

      // Escrita secundária: o Histórico só abre a chamada quando ela existe em
      // call_logs. external_id determinístico + upsert mantém a ligação repetida
      // (retry do webhook) idempotente.
      const status = callStatus(data?.status);
      await bestEffortWrite(
        supabase.from('call_logs').upsert({
          user_id: userId,
          contact_id: contactId,
          company_id: companyId,
          direction: 'inbound',
          status,
          duration_seconds: callDuration(data?.duration),
          audio_url: data?.audioUrl || null,
          external_id: `evolution:${callId || [instance, phoneNumber, status, data?.isVideo ? 'video' : 'voice'].join(':')}`,
        }, { onConflict: 'external_id', ignoreDuplicates: true }),
        'evolution-webhook:call_logs',
      );

      const content = `Chamada ${data?.isVideo ? 'de vídeo' : 'de voz'} recebida via WhatsApp. Status: ${data?.status || 'recebida'}`;
      if (interaction?.id && content.length >= 100) {
        const nlpWork = supabase.functions.invoke('nlp-analyzer', {
          body: { interaction_id: interaction.id, user_id: userId },
        }).catch((err: unknown) => console.error('NLP analyzer error:', err));
        // eslint-disable-next-line @typescript-eslint/no-explicit-any
        (globalThis as any).EdgeRuntime?.waitUntil(nlpWork);
      }
    }
  }

  return jsonResponse({ status: 'success', from: phoneNumber });
}
