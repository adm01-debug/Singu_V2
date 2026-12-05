import { useMutation, useQueryClient } from "@tanstack/react-query";
import { insertExternalData, queryExternalData } from "@/lib/externalData";
import { toast } from "sonner";
import { logger } from "@/lib/logger";
import { parseApiError } from '@/lib/errorMessages';
import { useAuth } from '@/hooks/useAuth';

interface ApplyEmailVars {
  contactId: string;
  email: string;
  score?: number;
  source?: string;
}

interface ExistingEmailRow {
  id: string;
  is_primary: boolean | null;
}

/**
 * Aplica um email encontrado pelo EmailFinder a um contato.
 * Cria entry em `contact_emails` (tabela relacional externa).
 * Marca como `is_primary=true` se o contato ainda não possuir email principal.
 */
export function useApplyFoundEmail() {
  const qc = useQueryClient();
  const { user } = useAuth();
  const userId = user?.id;

  return useMutation({
    mutationFn: async ({ contactId, email, score, source }: ApplyEmailVars) => {
      // 1) Verifica se já existe um email primário
      const { data: existing } = await queryExternalData<ExistingEmailRow>({
        table: "contact_emails",
        filters: [{ type: "eq", column: "contact_id", value: contactId }],
        range: { from: 0, to: 49 },
      });

      const hasPrimary = (existing ?? []).some((e) => e.is_primary === true);
      const alreadyExists = (existing ?? []).some(
        (e) => (e as unknown as { email?: string }).email?.toLowerCase() === email.toLowerCase()
      );

      if (alreadyExists) {
        throw new Error("Este email já está cadastrado no contato");
      }

      // 2) Insere novo registro em contact_emails
      const { error } = await insertExternalData("contact_emails", {
        contact_id: contactId,
        email,
        email_type: "corporativo",
        is_primary: !hasPrimary,
        // Score do EmailFinder e probabilidade, não verificação: o contato só vira
        // verificado quando a validação (validation_queue) confirmar o endereço.
        is_verified: false,
        confiabilidade: score ?? null,
        fonte: source ?? "email_finder",
        contexto: "Encontrado via EmailFinder",
      });

      if (error) throw error;

      // 3) Enfileira a validação do endereço. Falha aqui não desfaz o e-mail:
      // ele fica no contato como não verificado e o usuário pode reenviar depois.
      let queued = false;
      try {
        if (!userId) throw new Error('sem sessao');
        const { error: queueErr } = await insertExternalData('validation_queue', {
          user_id: userId,
          contact_id: contactId,
          kind: 'email',
          value: email,
          status: 'pending',
        });
        queued = !queueErr;
        if (queueErr) logger.warn('apply-found-email: nao enfileirou validacao', queueErr.message);
      } catch (queueException) {
        logger.warn('apply-found-email: nao enfileirou validacao', queueException);
      }

      return { email, isPrimary: !hasPrimary, queued };
    },
    onSuccess: ({ email, isPrimary, queued }, vars) => {
      qc.invalidateQueries({ queryKey: ["contact-relational-data", vars.contactId] });
      qc.invalidateQueries({ queryKey: ["contacts"] });
      qc.invalidateQueries({ queryKey: ["email-verifications"] });
      if (queued) {
        qc.invalidateQueries({ queryKey: ['validation-queue'] });
      }
      const confirmacao = queued
        ? ' Validação do endereço na fila.'
        : ' Não foi possível enfileirar a validação.';
      toast.success(
        isPrimary
          ? `✉️ Email ${email} aplicado como principal`
          : `✉️ Email ${email} adicionado ao contato`
       + confirmacao);
    },
    onError: (err: Error) => {
      logger.error("apply-found-email error", err);
      toast.error(parseApiError(err, "Erro ao aplicar email no contato"));
    },
  });
}
