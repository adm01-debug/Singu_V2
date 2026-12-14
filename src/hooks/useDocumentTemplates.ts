import { useQuery, useMutation, useQueryClient } from '@tanstack/react-query';
import { supabase } from '@/integrations/supabase/client';
import { useAuth } from './useAuth';
import { toast } from 'sonner';
import { logger } from '@/lib/logger';
import type { TablesInsert, TablesUpdate } from '@/integrations/supabase/types';
import { parseApiError } from '@/lib/errorMessages';
import { envioConfirmado, montarPayloadEnvio } from '@/lib/assinaturaDocumento';

export interface DocumentTemplate {
  id: string;
  user_id: string;
  name: string;
  description: string | null;
  document_type: string;
  content_html: string;
  merge_fields: string[];
  category: string | null;
  is_active: boolean;
  usage_count: number;
  created_at: string;
  updated_at: string;
}

export interface DocumentSignature {
  id: string;
  user_id: string;
  template_id: string | null;
  contact_id: string | null;
  company_id: string | null;
  signer_name: string;
  signer_email: string;
  rendered_html: string;
  merge_data: Record<string, string>;
  status: 'pending' | 'viewed' | 'signed' | 'declined' | 'rejected' | 'cancelled' | 'expired';
  signature_token: string;
  signature_typed: string | null;
  viewed_at: string | null;
  signed_at: string | null;
  declined_at: string | null;
  expires_at: string | null;
  created_at: string;
  updated_at: string;
}

const DEFAULT_FIELDS = [
  '{{contato.nome}}',
  '{{contato.email}}',
  '{{contato.telefone}}',
  '{{empresa.nome}}',
  '{{empresa.cnpj}}',
  '{{data.hoje}}',
  '{{vendedor.nome}}',
  '{{vendedor.email}}',
];

export function extractMergeFields(html: string): string[] {
  // eslint-disable-next-line sonarjs/super-linear-regex -- regex verified non-catastrophic (no nested ambiguous quantifiers / bounded)
  const matches = html.match(/\{\{[^}]+\}\}/g) || [];
  return Array.from(new Set(matches));
}

export function renderMergeFields(html: string, data: Record<string, string>): string {
  let out = html;
  for (const [key, value] of Object.entries(data)) {
    const safe = (value ?? '').toString();
    out = out.split(key).join(safe);
  }
  return out;
}

export function useDocumentTemplates() {
  const { user } = useAuth();
  const qc = useQueryClient();

  const { data: templates = [], isLoading } = useQuery({
    queryKey: ['document_templates', user?.id],
    enabled: !!user,
    queryFn: async () => {
      if (!user) return [];
      const { data, error } = await supabase
        .from('document_templates')
        .select('id, user_id, name, description, document_type, content_html, merge_fields, category, is_active, usage_count, created_at, updated_at')
        .eq('user_id', user.id)
        .order('created_at', { ascending: false })
        .limit(200);
      if (error) throw error;
      return (data || []).map((t: Record<string, unknown>) => ({
        ...t,
        merge_fields: Array.isArray(t.merge_fields) ? t.merge_fields : [],
      })) as unknown as DocumentTemplate[];
    },
    staleTime: 60_000,
    refetchOnWindowFocus: false,
  });

  const create = useMutation({
    mutationFn: async (input: Partial<DocumentTemplate>) => {
      if (!user) throw new Error('Não autenticado');
      const merge_fields = extractMergeFields(input.content_html || '');
      const { error } = await supabase.from('document_templates').insert({
        user_id: user.id,
        name: input.name!,
        description: input.description ?? null,
        document_type: input.document_type ?? 'contract',
        content_html: input.content_html!,
        merge_fields,
        category: input.category ?? null,
        is_active: input.is_active ?? true,
      } as TablesInsert<'document_templates'>);
      if (error) throw error;
    },
    onSuccess: () => {
      qc.invalidateQueries({ queryKey: ['document_templates'] });
      toast.success('Template criado');
    },
    onError: (e: Error) => toast.error(parseApiError(e)),
  });

  const update = useMutation({
    mutationFn: async ({ id, ...input }: Partial<DocumentTemplate> & { id: string }) => {
      if (!user) throw new Error('Não autenticado');
      const merge_fields = input.content_html ? extractMergeFields(input.content_html) : undefined;
      const { error } = await supabase
        .from('document_templates')
        .update({ ...input, ...(merge_fields ? { merge_fields } : {}) } as TablesUpdate<'document_templates'>)
        .eq('user_id', user.id)
        .eq('id', id);
      if (error) throw error;
    },
    onSuccess: () => {
      qc.invalidateQueries({ queryKey: ['document_templates'] });
      toast.success('Template atualizado');
    },
    onError: (e: Error) => toast.error(parseApiError(e)),
  });

  const remove = useMutation({
    mutationFn: async (id: string) => {
      if (!user) throw new Error('Não autenticado');
      const { error } = await supabase.from('document_templates').delete().eq('user_id', user.id).eq('id', id);
      if (error) throw error;
    },
    onSuccess: () => {
      qc.invalidateQueries({ queryKey: ['document_templates'] });
      toast.success('Template removido');
    },
    onError: (e: Error) => toast.error(parseApiError(e)),
  });

  return { templates, isLoading, create, update, remove, defaultFields: DEFAULT_FIELDS };
}

export function useDocumentSignatures() {
  const { user } = useAuth();
  const qc = useQueryClient();

  const { data: signatures = [], isLoading } = useQuery({
    queryKey: ['document_signatures', user?.id],
    enabled: !!user,
    queryFn: async () => {
      const { data, error } = await supabase
        .from('document_signatures')
        .select('id, user_id, template_id, contact_id, company_id, signer_name, signer_email, rendered_html, merge_data, status, signature_token, signature_typed, viewed_at, signed_at, declined_at, expires_at, created_at, updated_at')
        .eq('user_id', user!.id)
        .order('created_at', { ascending: false })
        .limit(200);
      if (error) throw error;
      return (data || []) as unknown as DocumentSignature[];
    },
    staleTime: 30_000,
    refetchOnWindowFocus: false,
  });

  const sendForSignature = useMutation({
    mutationFn: async (input: {
      template_id?: string;
      contact_id?: string;
      company_id?: string;
      signer_name: string;
      signer_email: string;
      rendered_html: string;
      merge_data: Record<string, string>;
      expires_in_days?: number;
    }) => {
      if (!user) throw new Error('Não autenticado');
      const expires_at = input.expires_in_days
        ? new Date(Date.now() + input.expires_in_days * 86_400_000).toISOString()
        : null;
      const signatureId = crypto.randomUUID();
      const documentId = crypto.randomUUID();
      const signatureToken = `${crypto.randomUUID().replace(/-/g, '')}${crypto.randomUUID().replace(/-/g, '')}`;
      const base = montarPayloadEnvio({
        userId: user.id,
        signatureId,
        signatureToken,
        origem: window.location.origin,
        signerName: input.signer_name,
        signerEmail: input.signer_email,
        renderedHtml: input.rendered_html,
        mergeData: input.merge_data,
        templateId: input.template_id ?? null,
        contactId: input.contact_id ?? null,
        companyId: input.company_id ?? null,
        expiresAt: expires_at,
        documentId,
      });
      const { data: documento, error: erroDocumento } = await supabase
        .from('documents')
        .insert(base.documento)
        .select('id')
        .maybeSingle();
      if (erroDocumento) throw erroDocumento;
      if (!documento?.id) throw new Error('Falha ao registrar o documento');
      const [{ data, error }, { data: tpl }] = await Promise.all([
        supabase.from('document_signatures').insert(base.assinatura).select().maybeSingle(),
        input.template_id
          ? supabase.from('document_templates').select('usage_count').eq('id', input.template_id).maybeSingle()
          : Promise.resolve({ data: null, error: null }),
      ]);
      if (error) {
        // Sem assinatura o documento registrado acima não serve para nada.
        void (async () => { try { await supabase.from('documents').delete().eq('id', documentId).eq('user_id', user.id); } catch (e) { logger.error('document cleanup failed:', e); } })();
        throw error;
      }
      if (!data) throw new Error("Falha ao registrar assinatura");
      if (tpl && input.template_id) {
        const templateId = input.template_id;
        void (async () => { try { await supabase.from('document_templates').update({ usage_count: (tpl.usage_count ?? 0) + 1 }).eq('user_id', user.id).eq('id', templateId); } catch (e) { logger.error('template usage_count update failed:', e); } })();
      }
      // VEND-024: o toast só pode dizer "enviado" quando o provedor confirmou.
      const { data: entrega } = await supabase.functions.invoke('send-signature-email', {
        body: { signatureId },
      });
      qc.invalidateQueries({ queryKey: ['documents'], exact: false });
      return {
        signature: data as unknown as DocumentSignature,
        link: base.link,
        emailSent: envioConfirmado(entrega as { ok?: boolean } | null),
      };
    },
    onSuccess: (resultado) => {
      qc.invalidateQueries({ queryKey: ['document_signatures'] });
      if (resultado.emailSent) {
        toast.success(`Documento enviado para ${resultado.signature.signer_email}`);
      } else {
        toast.warning('Link de assinatura gerado, mas o e-mail não saiu. Copie o link na lista e envie ao signatário.');
      }
    },
    onError: (e: Error) => toast.error(parseApiError(e)),
  });

  const cancel = useMutation({
    mutationFn: async (id: string) => {
      if (!user) throw new Error('Não autenticado');
      const { error } = await supabase
        .from('document_signatures')
        .update({ status: 'cancelled', declined_at: new Date().toISOString(), declined_reason: 'Cancelado pelo remetente' } as TablesUpdate<'document_signatures'>)
        .eq('user_id', user.id)
        .eq('id', id);
      if (error) throw error;
    },
    onSuccess: () => {
      qc.invalidateQueries({ queryKey: ['document_signatures'] });
      toast.success('Assinatura cancelada');
    },
    onError: (e: Error) => toast.error(parseApiError(e)),
  });

  const stats = {
    total: signatures.length,
    pending: signatures.filter((s) => s.status === 'pending').length,
    viewed: signatures.filter((s) => s.status === 'viewed').length,
    signed: signatures.filter((s) => s.status === 'signed').length,
    // 'declined' e o valor legado (bloqueado pelo CHECK de producao); 'rejected'/'cancelled'
    // sao o que o banco aceita hoje.
    declined: signatures.filter((s) => s.status === 'declined' || s.status === 'rejected' || s.status === 'cancelled').length,
    signedRate:
      signatures.length === 0
        ? 0
        : Math.round((signatures.filter((s) => s.status === 'signed').length / signatures.length) * 100),
  };

  return { signatures, isLoading, sendForSignature, cancel, stats };
}
