import type { SupabaseAdminClient } from "./helpers.ts";
import { jsonResponse } from "./helpers.ts";
import { handleMessageUpsert, handleMessageUpdate, handleSendMessage } from "./messages.ts";
import { handleConnectionUpdate, handleContactsUpsert, handlePresenceUpdate, handleCall } from "./events.ts";

export const EVENTOS_CONHECIDOS = new Set(['messages.upsert', 'messages.update', 'connection.update',
  'contacts.upsert', 'presence.update', 'call', 'send.message']);

/** Roteia o evento da Evolution para o handler. Usado pelo webhook e pela DLQ. */
export async function dispatchEvent(
  supabase: SupabaseAdminClient,
  event: string,
  payload: unknown,
  instance: string,
  userId: string,
): Promise<Response> {
  switch (event) {
    case 'messages.upsert':
      return await handleMessageUpsert(supabase, payload, instance, userId);
    case 'messages.update':
      return await handleMessageUpdate(supabase, payload, instance, userId);
    case 'connection.update':
      return await handleConnectionUpdate(supabase, payload, instance, userId);
    case 'contacts.upsert':
      return await handleContactsUpsert(supabase, payload, instance, userId);
    case 'presence.update':
      return await handlePresenceUpdate(supabase, payload, instance);
    case 'call':
      return await handleCall(supabase, payload, instance, userId);
    case 'send.message':
      return await handleSendMessage(supabase, payload, instance, userId);
    default:
      return jsonResponse({ status: 'ignored', event });
  }
}
