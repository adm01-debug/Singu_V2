-- CORE-004: o CHECK `alerts_type_check` aceitava 24 tipos, mas os produtores gravam
-- outros 9. Todo insert com um desses tipos levantava erro, e nos inserts em lote
-- (client-notifications/index.ts:246, template-success-notifications/index.ts:192,
-- cs-health-recalc/index.ts:107) o lote INTEIRO falhava. Efeito: lembrete de aniversario,
-- renovacao, cliente em risco, alerta comportamental, sucesso de template e queda de
-- saude de CS nunca chegavam ao sino. `public.alerts` tem ~1 linha em producao.
--
-- Optei por ampliar o CHECK em vez de reescrever os 5 produtores porque os tipos NAO sao
-- sinonimos dos que ja existiam: `renewal` (renovacao de contrato) nao e `churn_risk`,
-- e `template_success` nao cabe em nenhum. Trocar o tipo no produtor mudaria o
-- significado do alerta para quem le.
--
-- Conferido que a UI tolera tipo novo: `useBehaviorAlerts.ts:121-127` classifica por
-- substring com valor padrao, e os mapas de icone de alerta (`StakeholderAlertsList.tsx:180`,
-- `BusinessAlertsWidget.tsx:44`) usam `|| fallback` — nenhum quebra com tipo desconhecido.
--
-- Tipos adicionados e quem os grava:
--   communication_gap        src/hooks/useBehaviorAlerts.ts:196
--   positive_momentum        src/hooks/useBehaviorAlerts.ts:245
--   relationship_score_drop  src/hooks/useBehaviorAlerts.ts:262
--   birthday                 supabase/functions/client-notifications/index.ts:154
--   renewal                  supabase/functions/client-notifications/index.ts:173
--   at_risk                  supabase/functions/client-notifications/index.ts:189
--   health_alert             supabase/functions/client-notifications/index.ts:6,235
--   template_success         supabase/functions/template-success-notifications/index.ts:187
--   cs_health_drop           supabase/functions/cs-health-recalc/index.ts:85
--
-- ROLLBACK (volta a lista de 24 tipos):
--   ALTER TABLE public.alerts DROP CONSTRAINT IF EXISTS alerts_type_check;
--   ALTER TABLE public.alerts ADD CONSTRAINT alerts_type_check CHECK (type = ANY (ARRAY[
--     'relationship_risk','follow_up_due','birthday_reminder','inactivity_warning',
--     'sentiment_drop','opportunity','disc_insight','life_event','engagement_spike',
--     'churn_risk','upsell_opportunity','referral_opportunity','system','custom',
--     'supplier_score_baixo','supplier_destaque','supplier_homologacao_vencendo',
--     'supplier_homologacao_vencida','supplier_nao_homologado','carrier_score_baixo',
--     'carrier_destaque','carrier_homologacao_vencendo','carrier_homologacao_vencida',
--     'carrier_nao_homologado']));

ALTER TABLE public.alerts DROP CONSTRAINT IF EXISTS alerts_type_check;

ALTER TABLE public.alerts ADD CONSTRAINT alerts_type_check CHECK (type = ANY (ARRAY[
  -- os 24 que ja existiam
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
  -- os 9 que os produtores ja gravavam e eram recusados (CORE-004)
  'communication_gap'::text, 'positive_momentum'::text, 'relationship_score_drop'::text,
  'birthday'::text, 'renewal'::text, 'at_risk'::text, 'health_alert'::text,
  'template_success'::text, 'cs_health_drop'::text
]));
