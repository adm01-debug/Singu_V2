import { bestEffortWrite } from "../_shared/best-effort-write.ts";
import { buildOptOutConsentRow, detectOptOutKeyword } from "../_shared/consent-log.ts";
import { jsonResponse, findContactByPhone, type SupabaseAdminClient } from "./helpers.ts";
import { readEventData, requireMessageData, requireMessageKey, messageUpdateData, sendMessageData } from "./payload.ts";

// ========================
// MESSAGES.UPSERT - Nova mensagem recebida/enviada
// ========================
// Extrai o conteudo e o tipo da mensagem recebida (reduz complexidade cognitiva)
function extractMessageContent(data: ReturnType<typeof requireMessageData>): { messageType: string; messageContent: string } {
  let messageContent = '';
  let messageType = 'text';

  if (data.message?.conversation) {
    messageContent = data.message.conversation;
  } else if (data.message?.extendedTextMessage?.text) {
    messageContent = data.message.extendedTextMessage.text;
  } else if (data.message?.imageMessage) {
    messageType = 'image';
    messageContent = data.message.imageMessage.caption || '[Imagem]';
  } else if (data.message?.videoMessage) {
    messageType = 'video';
    messageContent = data.message.videoMessage.caption || '[Vídeo]';
  } else if (data.message?.audioMessage) {
    messageType = 'audio';
    messageContent = '[Áudio]';
  } else if (data.message?.documentMessage) {
    messageType = 'document';
    messageContent = data.message.documentMessage.fileName || '[Documento]';
  } else if (data.message?.stickerMessage) {
    messageType = 'sticker';
    messageContent = '[Figurinha]';
  } else if (data.message?.locationMessage) {
    messageType = 'location';
    messageContent = `[Localização: ${data.message.locationMessage.degreesLatitude}, ${data.message.locationMessage.degreesLongitude}]`;
  } else if (data.message?.contactMessage) {
    messageType = 'contact';
    messageContent = `[Contato: ${data.message.contactMessage.displayName || ''}]`;
  } else if (data.message?.reactionMessage) {
    // reacao/enquete seguem como 'text': o message_type_check nao aceita 'reaction' nem 'poll'
    messageContent = data.message.reactionMessage.text || '';
  } else if (data.message?.pollCreationMessage) {
    messageContent = data.message.pollCreationMessage.name || '[Enquete]';
  }

  // Limita o conteudo para evitar abuso (whatsapp_messages.content e TEXT)
  return { messageType, messageContent: messageContent.slice(0, 100_000) };
}

// SEGU-077: pedido de descadastro pelo próprio contato vira fato no log LGPD.
// Só mensagem recebida e só quando o termo é exatamente a palavra-chave.
async function registrarOptOut(
  supabase: SupabaseAdminClient,
  dados: {
    isFromMe: boolean | null | undefined; contactId: string | null; userId: string | null;
    messageType: string; messageContent: string; instance: string; phoneNumber: string | undefined;
  },
): Promise<void> {
  const { isFromMe, contactId, userId, messageType, messageContent, instance, phoneNumber } = dados;
  if (isFromMe || !contactId || !userId || messageType !== 'text') return;
  const optOutKeyword = detectOptOutKeyword(messageContent);
  if (!optOutKeyword) return;
  await bestEffortWrite(
    supabase.from('crm_consent_audit_logs').insert(
      buildOptOutConsentRow({
        userId,
        contactId,
        keyword: optOutKeyword,
        instance,
        phone: phoneNumber ?? null,
      }) as never,
    ),
    'consent opt-out insert error:',
  );
}

export async function handleMessageUpsert(supabase: SupabaseAdminClient, payload: unknown, instance: string, ownerId: string) {
  const data = requireMessageData(payload);
  const phoneNumber = data.key?.remoteJid?.replace('@s.whatsapp.net', '').replace('@g.us', '');
  const isFromMe = data.key?.fromMe;
  const senderName = data.pushName || 'Desconhecido';
  const messageId = data.key?.id;

  const { messageType, messageContent } = extractMessageContent(data);
  // Ignora mensagens sem conteúdo
  if (!messageContent && messageType === 'text') {
    return jsonResponse({ status: 'ignored', reason: 'no text content' });
  }

  // Mapeia o status da mensagem recebido da Evolution
  let status = 'sent';
  if (data.status === 'DELIVERY_ACK') status = 'delivered';
  else if (data.status === 'READ') status = 'read';
  else if (data.status === 'PLAYED') status = 'played';
  else if (data.status === 'ERROR') status = 'failed';
  else if (data.status === 'PENDING') status = 'pending';
  // SERVER_ACK mantém o valor inicial 'sent'

  // Busca contato local, depois externo; cria se necessário
  const { contactId, userId, companyId, source } = await findContactByPhone(supabase, phoneNumber || '', ownerId);

  await registrarOptOut(supabase, { isFromMe, contactId, userId, messageType, messageContent, instance, phoneNumber });

  // Ingestião de mensagens, vínculo com empresa e tratamento de áudio
  let dbMessageId: string | null = null;
  // Retry da Evolution com o mesmo message_id não pode duplicar efeitos
  let mensagemJaExistia = false;
  if (userId) {
    const messageData = {
      user_id: userId,
      contact_id: contactId,
      instance_name: instance,
      remote_jid: requireMessageKey(data).remoteJid,
      message_id: messageId,
      from_me: isFromMe,
      direction: isFromMe ? 'outbound' : 'inbound',
      message_type: messageType,
      content: messageContent,
      status,
      sender_name: senderName,
      timestamp: data.messageTimestamp != null
        ? new Date(data.messageTimestamp * 1000).toISOString()
        : new Date().toISOString(),
      metadata: {
        messageType: data.messageType,
        participant: data.participant,
        instanceId: data.instanceId,
        contactSource: source,
        company_id: companyId, // Vincula explicitamente à empresa
      },
    };

    // EDGE-053: sem UNIQUE em (user_id, instance_name, message_id) o insert não
    // acusa 23505, então o retry da Evolution criaria mensagem, interação e
    // transcrição duplicadas. A sondagem antes do insert decide criar x atualizar.
    const { data: mensagensExistentes, error: probeError } = await supabase
      .from('whatsapp_messages')
      .select('id')
      .eq('user_id', userId).eq('instance_name', instance).eq('message_id', messageId)
      .limit(1);
    mensagemJaExistia = !probeError && Array.isArray(mensagensExistentes) && mensagensExistentes.length > 0;

    const atualizarMensagemExistente = () => supabase.from('whatsapp_messages').update(messageData)
      .eq('message_id', messageId).eq('user_id', userId).eq('instance_name', instance)
      .select('id').maybeSingle();

    let { data: upsertedMsg, error: msgError } = mensagemJaExistia
      ? await atualizarMensagemExistente()
      : await supabase.from('whatsapp_messages').insert(messageData).select('id').single();

    if (!mensagemJaExistia && msgError?.code === '23505') {
      const retry = await atualizarMensagemExistente();
      upsertedMsg = retry.data;
      msgError = retry.error;
    }
    if (msgError || !upsertedMsg) {
      return jsonResponse({ error: 'Não foi possível confirmar a mensagem no escopo da instância' }, 500);
    }

    if (!msgError && upsertedMsg) {
      await bestEffortWrite(supabase.from('whatsapp_ingestion_logs').insert({
        user_id: userId,
        contact_id: contactId,
        message_id: messageId,
        event_type: 'message',
        status: 'success',
        details: { dbMessageId: upsertedMsg.id, source, companyId }
      }), 'ingestion_log insert error:');
      dbMessageId = upsertedMsg.id;
    }

    // Transcrição automática de áudio e anexos de voz
    if (messageType === 'audio' && dbMessageId && !mensagemJaExistia) {
      await bestEffortWrite(supabase.from('whatsapp_ingestion_logs').insert({
        user_id: userId,
        contact_id: contactId,
        message_id: messageId,
        event_type: 'transcription_init',
        status: 'pending',
        details: { dbMessageId }
      }), 'ingestion_log transcription_init error:');

      // Chama voice-to-text com gravação automática da interação
      // EF-17: EdgeRuntime.waitUntil garante execução pós-response
      const transcriptionWork = supabase.functions.invoke('voice-to-text', {
        body: {
          whatsappMessageId: dbMessageId,
          userId,
          autoSave: true,
          contactId,
          companyId
        },
      }).then(async ({ data: resp, error }) => {
        if (!error && resp?.success) {
          await supabase.from('whatsapp_ingestion_logs').insert({
            user_id: userId,
            contact_id: contactId,
            message_id: messageId,
            event_type: 'transcription_complete',
            status: 'success',
            details: { dbMessageId, transcription: resp.text, interactionId: resp.interactionId }
          });

          // Atualiza o perfil analítico após os novos dados
          await supabase.functions.invoke('social-behavior-analyzer', {
            body: { contactId, userId, companyId }
          }).catch(console.error);
        }
      }).catch(err => console.error('Transcription async error:', err));
      // eslint-disable-next-line @typescript-eslint/no-explicit-any
      (globalThis as any).EdgeRuntime?.waitUntil(transcriptionWork);
    }
  }

  // Cria interação para mensagens de texto
  if (messageContent && contactId && userId && messageType === 'text' && !mensagemJaExistia) {
    // Atualiza o nome do contato recém-criado quando há pushName
    if (source === 'created' && senderName && senderName !== 'Desconhecido') {
      await bestEffortWrite(supabase
        .from('contacts')
        .update({ first_name: senderName, last_name: '' })
        .eq('id', contactId).eq('user_id', userId), 'contact name update error:');
    }

    const safeSenderName = senderName ? String(senderName).slice(0, 200) : 'Desconhecido';
    const interactionTitle = isFromMe
      ? 'Mensagem Enviada (WhatsApp)'
      : `Mensagem de ${safeSenderName} (WhatsApp)`;

    const interactionData = {
      contact_id: contactId,
      company_id: companyId,
      user_id: userId,
      type: 'whatsapp',
      title: interactionTitle,
      content: messageContent,
      sentiment: 'neutral',
      initiated_by: isFromMe ? 'us' : 'them',
      follow_up_required: !isFromMe,
      tags: ['evolution-api', 'auto-imported'],
      created_at: data.messageTimestamp != null
        ? new Date(data.messageTimestamp * 1000).toISOString()
        : new Date().toISOString(),
    };

    const { data: interaction, error: interactionError } = await supabase
      .from('interactions')
      .insert(interactionData)
      .select()
      .single();

    if (interactionError) {
      console.error('Error creating interaction:', interactionError.message);
    } else {
      // Interação criada: ${interaction.id} (origem do contato: ${source})`)

      // Aciona análise DISC para mensagens longas (contactId existe neste bloco)
      if (messageContent.length >= 100) {

        const discWork = supabase.functions.invoke('disc-analyzer', {
          body: {
            texts: [messageContent],
            contactId,
            interactionId: interaction.id,
            userId,
          },
        }).catch((err: unknown) => console.error('DISC analyzer error:', err));
        // eslint-disable-next-line @typescript-eslint/no-explicit-any
        (globalThis as any).EdgeRuntime?.waitUntil(discWork);

        // Perfil NLP (VAK, metaprogramas, estado emocional). Antes so rodava no
        // navegador, entao mensagem importada nunca entrava na analise.
        const nlpWork = supabase.functions.invoke('nlp-analyzer', {
          body: { interaction_id: interaction.id, user_id: userId },
        }).catch((err: unknown) => console.error('NLP analyzer error:', err));
        // eslint-disable-next-line @typescript-eslint/no-explicit-any
        (globalThis as any).EdgeRuntime?.waitUntil(nlpWork);
      }
    }
  }

  // F/F15: aciona crm-automation-monitor para alimentar widget de audit log
  if (contactId && userId) {
    const crmMonitorWork = supabase.functions.invoke('crm-automation-monitor', {
      body: { contact_id: contactId, user_id: userId }
    }).catch((err: unknown) => console.error('CRM monitor error:', err));
    // eslint-disable-next-line @typescript-eslint/no-explicit-any
    (globalThis as any).EdgeRuntime?.waitUntil(crmMonitorWork);
  }

  return jsonResponse({
    status: 'success',
    contactId,
    contactSource: source,
    messageType,
    analyzed: (messageContent?.length || 0) >= 100,
  });
}

// ========================
// MESSAGES.UPDATE - Atualização do status da mensagem (entregue, lida etc.)
// ========================
export async function handleMessageUpdate(supabase: SupabaseAdminClient, payload: unknown, instance: string, userId: string) {
  const data = readEventData(payload, messageUpdateData);

  if (!data?.key?.id) {
    return jsonResponse({ status: 'ignored', reason: 'no message key' });
  }

  const updates: Record<string, unknown> = {};

  if (data.update?.status === 3 || data.update?.status === 'DELIVERY_ACK') {
    updates.status = 'delivered';
    updates.delivered_at = new Date().toISOString();
  } else if (data.update?.status === 4 || data.update?.status === 'READ') {
    updates.status = 'read';
    updates.read_at = new Date().toISOString();
  } else if (data.update?.status === 5 || data.update?.status === 'PLAYED') {
    updates.status = 'played';
    updates.played_at = new Date().toISOString();
  }

  if (Object.keys(updates).length > 0) {
    updates.updated_at = new Date().toISOString();

    const { error } = await supabase
      .from('whatsapp_messages')
      .update(updates)
      .eq('user_id', userId).eq('instance_name', instance)
      .eq('message_id', data.key.id);

    if (error) {
      console.error('Error updating message status:', error);
    }
  }

  return jsonResponse({ status: 'success', messageId: data.key.id, updates });
}

// ========================
// SEND.MESSAGE - Confirmação da mensagem enviada
// ========================
export async function handleSendMessage(supabase: SupabaseAdminClient, payload: unknown, instance: string, userId: string) {
  const data = readEventData(payload, sendMessageData);

  if (data?.key?.id) {
    await supabase
      .from('whatsapp_messages')
      .update({
        status: 'sent',
        updated_at: new Date().toISOString(),
      })
      .eq('user_id', userId).eq('instance_name', instance)
      .eq('message_id', data.key.id);
  }

  return jsonResponse({ status: 'success' });
}
