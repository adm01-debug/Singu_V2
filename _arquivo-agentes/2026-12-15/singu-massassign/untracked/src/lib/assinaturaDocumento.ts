// VEND-024: contrato do envio de documento para assinatura.
//
// `document_signatures.document_id` é NOT NULL e o cliente vinha sem ele, então o
// INSERT falhava e nenhum documento saía. O HTML mesclado passa a ser registrado em
// `documents` antes da assinatura, e o envio só é dado como feito quando a edge
// send-signature-email confirma que o provedor aceitou o e-mail.
import type { TablesInsert } from '@/integrations/supabase/types';

export interface EntradaEnvioAssinatura {
  userId: string;
  signatureId: string;
  signatureToken: string;
  origem: string;
  signerName: string;
  signerEmail: string;
  renderedHtml: string;
  mergeData: Record<string, string>;
  templateId?: string | null;
  contactId?: string | null;
  companyId?: string | null;
  /** id da linha criada em `documents`; obrigatório em document_signatures.document_id. */
  documentId: string;
  expiresAt?: string | null;
}

export interface PayloadEnvioAssinatura {
  link: string;
  documento: TablesInsert<'documents'>;
  assinatura: TablesInsert<'document_signatures'>;
}

/** Link público que o signatário abre (`/signature/:token`). */
export function linkAssinatura(origem: string, token: string): string {
  let fim = origem.length;
  while (fim > 0 && origem[fim - 1] === '/') fim--;
  return `${origem.slice(0, fim)}/signature/${token}`;
}

export function montarPayloadEnvio(entrada: EntradaEnvioAssinatura): PayloadEnvioAssinatura {
  const link = linkAssinatura(entrada.origem, entrada.signatureToken);
  return {
    link,
    documento: {
      id: entrada.documentId,
      user_id: entrada.userId,
      entity_type: 'signature',
      entity_id: entrada.signatureId,
      file_name: `Documento para ${entrada.signerName}`,
      file_url: link,
      file_type: 'document',
      document_type: 'contract',
      mime_type: 'text/html',
      file_size: entrada.renderedHtml.length,
      description: `Enviado para assinatura de ${entrada.signerEmail}`,
    },
    assinatura: {
      id: entrada.signatureId,
      document_id: entrada.documentId,
      signature_token: entrada.signatureToken,
      user_id: entrada.userId,
      template_id: entrada.templateId ?? null,
      contact_id: entrada.contactId ?? null,
      company_id: entrada.companyId ?? null,
      signer_name: entrada.signerName,
      signer_email: entrada.signerEmail,
      rendered_html: entrada.renderedHtml,
      merge_data: entrada.mergeData,
      expires_at: entrada.expiresAt ?? null,
    },
  };
}

/** Só é "enviado" quando a edge volta `{ ok: true }`. */
export function envioConfirmado(resposta: { ok?: boolean } | null | undefined): boolean {
  return resposta?.ok === true;
}
