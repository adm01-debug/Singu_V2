-- BANC-083 (CORE-004): alerts_type_check recusava 'automation', o tipo que o
-- automation-runner grava quando uma regra executa a acao create_alert
-- (supabase/functions/_shared/automation-runner.ts:230). As regras sao criadas
-- pelos modelos da tela de automacoes (AutomationTemplates.tsx:30,48,102,120) e
-- pelo formulario (RuleFormDialog.tsx:34), e existem regras ativas com
-- create_alert em producao: todo alerta gerado por automacao falhava com 23514
-- e a acao era registrada como erro em automation_logs.
--
-- Varredura dos demais produtores em 22/12/2026:
--   edges: client-notifications (birthday, renewal, at_risk, health_alert,
--     life_event), cs-health-recalc (cs_health_drop), template-success-notifications
--     (template_success), lead-score-threshold-runner (opportunity);
--   funcoes do banco: fn_check_supplier_score_alerts (supplier_score_baixo,
--     supplier_destaque), fn_check_carrier_score_alerts (carrier_score_baixo,
--     carrier_destaque), fn_check_*_homologation_expiry (supplier_/carrier_
--     homologacao_vencendo|vencida), fn_suspend_supplier/carrier (supplier_/
--     carrier_nao_homologado), generate_auto_alerts (churn_risk),
--     generate_smart_alerts (inactivity_warning, follow_up_due, relationship_risk).
-- Todos os outros tipos ja estavam no vocabulario; so 'automation' faltava.
-- O CHECK continua fechando o vocabulario: tipo novo fora daqui segue recusado.
--
-- Idempotente: "DROP CONSTRAINT IF EXISTS" + "ADD CONSTRAINT" sem IF NOT EXISTS
-- quebra se o arquivo for reaplicado, então o ADD fica no mesmo bloco condicional.
-- Não se apoia na definição vigente de propósito: o vocabulário completo abaixo
-- (33 tipos + 'automation') é a fonte de verdade.
DO $banc083$
BEGIN
  IF EXISTS (
    SELECT 1 FROM pg_constraint
    WHERE conrelid = 'public.alerts'::regclass
      AND conname = 'alerts_type_check'
      AND pg_get_constraintdef(oid) LIKE '%''automation''%'
  ) THEN
    RETURN;
  END IF;

  ALTER TABLE public.alerts DROP CONSTRAINT IF EXISTS alerts_type_check;

  ALTER TABLE public.alerts ADD CONSTRAINT alerts_type_check CHECK (type = ANY (ARRAY[
  -- os 33 tipos que ja existiam (24 originais + 9 de 20261201023043)
  'relationship_risk'::text, 'follow_up_due'::text, 'birthday_reminder'::text,
  'inactivity_warning'::text, 'sentiment_drop'::text, 'opportunity'::text,
  'disc_insight'::text, 'life_event'::text, 'engagement_spike'::text,
  'churn_risk'::text, 'upsell_opportunity'::text, 'referral_opportunity'::text,
  'system'::text, 'custom'::text,
  'supplier_score_baixo'::text, 'supplier_destaque'::text,
  'supplier_homologacao_vencendo'::text, 'supplier_homologacao_vencida'::text,
  'supplier_nao_homologado'::text, 'carrier_score_baixo'::text,
  'carrier_destaque'::text, 'carrier_homologacao_vencendo'::text,
  'carrier_homologacao_vencida'::text, 'carrier_nao_homologado'::text,
  'communication_gap'::text, 'positive_momentum'::text, 'relationship_score_drop'::text,
  'birthday'::text, 'renewal'::text, 'at_risk'::text, 'health_alert'::text,
  'template_success'::text, 'cs_health_drop'::text,
  -- BANC-083: gravado pelo automation-runner no create_alert
    'automation'::text
  ]));
END
$banc083$;
