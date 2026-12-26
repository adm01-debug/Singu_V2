import { bestEffortWrite } from "../_shared/best-effort-write.ts";
import { registrarOptOutDoWhatsApp } from "../_shared/consent-log.ts";
import { jsonResponse, findContactByPhone, idDeterministico, type SupabaseAdminClient } from "./helpers.ts";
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

// EDGE-053: a unicidade de (user_id, instance_name, message_id) é garantida pelo índice único
// whatsapp_messages_user_instance_msg_uidx (20261207090000). A sondagem antes do insert decide
// criar x atualizar; dois reenvios simultâneos caem no 23505 e são tratados como atualização,
// então interação e transcrição não duplicam.
async function gravarMensagem(
  supabase: SupabaseAdminClient,
  messageData: { user_id: string; instance_name: string; message_id: string | null | undefined; metadata: object },
  interacaoId: string | null,
) {
  const { data: mensagensExistentes, error: probeError } = await supabase
    .from('whatsapp_messages')
    .select('id, metadata')
    .eq('user_id', messageData.user_id).eq('instance_name', messageData.instance_name)
    .eq('message_id', messageData.message_id)
    .limit(1);
  let mensagemJaExistia = !probeError && Array.isArray(mensagensExistentes) && mensagensExistentes.length > 0;
  // A marca só nasce no insert: mensagem anterior a ela (ou importada) não ganha interação
  // numa reentrega, porque a linha antiga já pode ter a sua e interação nunca se apaga.
  const interacaoPendente = !!interacaoId && mensagensExistentes?.[0]?.metadata?.interacaoId === interacaoId;
  const comMarca = interacaoId ? { ...messageData, metadata: { ...messageData.metadata, interacaoId } } : messageData;

  const atualizarMensagemExistente = (dados: object) => supabase.from('whatsapp_messages').update(dados)
    .eq('message_id', messageData.message_id).eq('user_id', messageData.user_id)
    .eq('instance_name', messageData.instance_name)
    .select('id').maybeSingle();

  let { data: upsertedMsg, error: msgError } = mensagemJaExistia
    ? await atualizarMensagemExistente(interacaoPendente ? comMarca : messageData)
    : await supabase.from('whatsapp_messages').insert(comMarca).select('id').single();

  if (!mensagemJaExistia && msgError?.code === '23505') {
    // Sem `metadata` no update, para não apagar a marca gravada pela outra entrega
    const retry = await atualizarMensagemExistente({ ...messageData, metadata: undefined });
    upsertedMsg = retry.data;
    // Com a sonda fora não dá para saber se falta a interação: falha, e a reentrega decide
    msgError = retry.error ?? probeError;
    // Outro reenvio simultâneo inseriu a mesma mensagem: já existe, então não
    // cria interação nem dispara transcrição de novo.
    mensagemJaExistia = !retry.error;
  }
  return { upsertedMsg, msgError, mensagemJaExistia, interacaoPendente };
}

// Resposta para a falha ao gravar a interação; null quando o fluxo deve seguir.
function respostaDaFalha(erro: { code?: string; message: string } | null, interacaoId: string | null): Response | null {
  // 23505 com id determinístico: outra entrega já registrou esta mensagem
  if (!erro || (interacaoId && erro.code === '23505')) return null;
  console.error('Error creating interaction:', erro.message);
  // 500 leva o evento para a DLQ e faz a Evolution reenviar. Sem key.id não há como
  // reenviar sem duplicar a linha em whatsapp_messages, que nunca é apagada.
  return interacaoId ? jsonResponse({ error: 'Não foi possível registrar a interação' }, 500) : null;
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

  // SEGU-077: pedido de descadastro pelo proprio contato vira fato no log LGPD.
  // So mensagem recebida e so quando o termo e exatamente a palavra-chave.
  if (!isFromMe && contactId && userId && messageType === 'text') {
    await registrarOptOutDoWhatsApp(supabase, {
      text: messageContent,
      userId,
      contactId,
      instance,
      phone: phoneNumber ?? null,
    });
  }

  // Ingestião de mensagens, vínculo com empresa e tratamento de áudio
  let dbMessageId: string | null = null;
  // Retry da Evolution com o mesmo message_id não pode duplicar efeitos
  let mensagemJaExistia = false;
  // Mensagem gravada por uma entrega anterior que talvez não tenha chegado a criar a interação
  let interacaoPendente = false;
  const chaveInteracao = messageId && messageType === 'text' ? `evolution:msg:${instance}:${messageId}` : null;
  const interacaoId = chaveInteracao ? await idDeterministico(`${ownerId}:${chaveInteracao}`) : null;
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

    const gravada = await gravarMensagem(supabase, messageData, interacaoId);
    const { upsertedMsg, msgError } = gravada;
    ({ mensagemJaExistia, interacaoPendente } = gravada);

    if (msgError || !upsertedMsg) {
      return jsonResponse({ error: 'Não foi possível confirmar a mensagem no escopo da instância' }, 500);
    }

    if (upsertedMsg) {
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
  if (messageContent && contactId && userId && messageType === 'text' && (!mensagemJaExistia || interacaoPendente)) {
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
      // external_id é varchar(100) em produção; a unicidade vem do id, calculado da chave inteira
      ...(interacaoId ? { id: interacaoId, external_id: chaveInteracao?.slice(0, 100), source_system: 'evolution' } : {}),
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

    const falha = respostaDaFalha(interactionError, interacaoId);
    if (falha) return falha;
    if (!interactionError) {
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
