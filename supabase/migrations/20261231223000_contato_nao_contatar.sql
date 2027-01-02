-- Pedido de "não me contatem" vindo do site, e a função única que todos os envios consultam.
--
-- Antes desta migration não existia lugar próprio para o pedido feito pelo
-- próprio contato numa página pública: só `sms_opt_outs` (canal SMS) e a
-- restrição escrita à mão nas preferências. Quem pedia pelo site ficava sem
-- registro e continuava recebendo.
--
-- `contato_nao_contatar` guarda o pedido com `situacao`:
--   * `valendo`     — pedido confirmado pelo próprio contato; bloqueia todo envio.
--   * `a_confirmar` — pedido registrado, esperando a confirmação por e-mail
--                     (double opt-in). Não bloqueia sozinho: sem confirmação a
--                     pessoa não provou que é quem diz ser.
--   * `revogado`    — o contato voltou atrás; volta a receber.
-- A linha nunca é apagada: o histórico é a prova do pedido.
--
-- `fn_contato_nao_contatar` é o ponto único de decisão: soma esta tabela às
-- revogações de consentimento registradas em `crm_consent_audit_logs`
-- (`marketing_email`/`marketing_whatsapp`/`marketing_sms` com status `revoked`,
-- gravadas pelo descadastro de campanha e pelo "PARAR" do WhatsApp) e a
-- `sms_opt_outs`. Devolve true quando o contato não pode receber.

CREATE TABLE IF NOT EXISTS public.contato_nao_contatar (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  contact_id uuid NOT NULL REFERENCES public.contacts(id) ON DELETE CASCADE,
  origem text NOT NULL,
  referencia text,
  pedido_em timestamptz NOT NULL DEFAULT now(),
  situacao text NOT NULL DEFAULT 'valendo',
  confirmado_em timestamptz,
  revogado_em timestamptz,
  metadata jsonb NOT NULL DEFAULT '{}'::jsonb,
  created_at timestamptz NOT NULL DEFAULT now(),
  CONSTRAINT contato_nao_contatar_situacao_check CHECK (situacao IN ('valendo', 'a_confirmar', 'revogado'))
);

COMMENT ON TABLE public.contato_nao_contatar IS
  'Pedido do próprio contato para não receber contato. valendo bloqueia; a_confirmar espera confirmação; revogado libera.';
COMMENT ON COLUMN public.contato_nao_contatar.situacao IS
  'valendo = pedido confirmado (bloqueia); a_confirmar = double opt-in pendente; revogado = voltou atrás.';

-- Um pedido vivo por contato e origem: repetir o pedido não cria linha nova.
CREATE UNIQUE INDEX IF NOT EXISTS contato_nao_contatar_vivo_por_origem
  ON public.contato_nao_contatar (contact_id, origem)
  WHERE situacao <> 'revogado';

CREATE INDEX IF NOT EXISTS contato_nao_contatar_contact_id_idx
  ON public.contato_nao_contatar (contact_id) WHERE situacao = 'valendo';

ALTER TABLE public.contato_nao_contatar ENABLE ROW LEVEL SECURITY;

REVOKE ALL ON TABLE public.contato_nao_contatar FROM PUBLIC, anon, authenticated;
GRANT SELECT, INSERT, UPDATE ON TABLE public.contato_nao_contatar TO service_role;
GRANT SELECT, INSERT, UPDATE ON TABLE public.contato_nao_contatar TO authenticated;

-- O dono do contato (e o admin) leem e registram o pedido; ninguém altera pedido de outro.
-- Mesmo isolamento das demais tabelas do contato: cada conta enxerga e altera
-- só o pedido dos próprios contatos. Quem registra o pedido vindo do site é a
-- edge function, com service_role.
DROP POLICY IF EXISTS contato_nao_contatar_leitura ON public.contato_nao_contatar;
CREATE POLICY contato_nao_contatar_leitura ON public.contato_nao_contatar
  FOR SELECT TO authenticated
  USING (EXISTS (
    SELECT 1 FROM public.contacts c
     WHERE c.id = contato_nao_contatar.contact_id AND c.user_id = (SELECT auth.uid())
  ));

DROP POLICY IF EXISTS contato_nao_contatar_registro ON public.contato_nao_contatar;
CREATE POLICY contato_nao_contatar_registro ON public.contato_nao_contatar
  FOR INSERT TO authenticated
  WITH CHECK (EXISTS (
    SELECT 1 FROM public.contacts c
     WHERE c.id = contato_nao_contatar.contact_id AND c.user_id = (SELECT auth.uid())
  ));

DROP POLICY IF EXISTS contato_nao_contatar_revoga ON public.contato_nao_contatar;
CREATE POLICY contato_nao_contatar_revoga ON public.contato_nao_contatar
  FOR UPDATE TO authenticated
  USING (EXISTS (
    SELECT 1 FROM public.contacts c
     WHERE c.id = contato_nao_contatar.contact_id AND c.user_id = (SELECT auth.uid())
  ))
  WITH CHECK (EXISTS (
    SELECT 1 FROM public.contacts c
     WHERE c.id = contato_nao_contatar.contact_id AND c.user_id = (SELECT auth.uid())
  ));

-- Ponto único de decisão de supressão. STABLE: pode ser chamada por linha numa
-- busca sem N+1 e o planner reaproveita dentro do mesmo statement.
CREATE OR REPLACE FUNCTION public.fn_contato_nao_contatar(p_contact_id uuid)
 RETURNS boolean
 LANGUAGE sql
 STABLE
 SET search_path TO 'public', 'pg_temp'
AS $function$
  SELECT coalesce(
    (SELECT true FROM public.contato_nao_contatar p
      WHERE p.contact_id = p_contact_id AND p.situacao = 'valendo'
      LIMIT 1),
    -- Revogacao so vale enquanto nao houver autorizacao mais nova do mesmo canal.
    -- Agrupa por canal e le o evento mais recente: se ele for 'revoked', bloqueia.
    (SELECT true FROM (
        SELECT DISTINCT ON (l.consent_type) l.consent_type, l.status
          FROM public.crm_consent_audit_logs l
         WHERE l.contact_id = p_contact_id
           AND l.consent_type LIKE 'marketing%'
         ORDER BY l.consent_type, l.created_at DESC, l.id DESC
      ) u
      WHERE u.status = 'revoked'
      LIMIT 1),
    (SELECT true FROM public.sms_opt_outs o
      WHERE o.contact_id = p_contact_id
      LIMIT 1),
    false
  )
$function$;

COMMENT ON FUNCTION public.fn_contato_nao_contatar(uuid) IS
  'true quando o contato nao pode receber: pedido no site (valendo), consentimento revogado sem nova autorizacao, ou opt-out de SMS.';

REVOKE ALL ON FUNCTION public.fn_contato_nao_contatar(uuid) FROM PUBLIC, anon, authenticated, service_role;
GRANT EXECUTE ON FUNCTION public.fn_contato_nao_contatar(uuid) TO service_role;
