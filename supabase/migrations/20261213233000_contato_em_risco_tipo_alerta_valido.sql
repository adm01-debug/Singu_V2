-- check_at_risk_contacts() nunca funcionou em producao. Sao tres defeitos encadeados,
-- cada um so visivel depois de corrigir o anterior:
--
--   1. Referenciava contacts.days_without_contact, coluna que nao existe (42703) --
--      a funcao abortava na primeira instrucao e nunca marcava relationship_stage.
--   2. Gravava type = 'relationship' em public.alerts, valor que alerts_type_check
--      nao aceita (23514). O vocabulario canonico desse alerta e 'relationship_risk'.
--   3. alerts.message e NOT NULL e o INSERT nao a preenchia (23502).
--
-- Medido em producao (13/12/2026): contacts tem last_interaction_at (timestamptz) e
-- created_at, e NAO tem days_without_contact; alerts_type_check nao lista
-- 'relationship'; public.alerts tinha 7 linhas e 0 de title = 'Contato em Risco'.
--
-- Alem disso, o UPDATE dispara log_contact_relationship_changes(), que grava
-- crm_relationship_audit_logs.user_id com FK para auth.users. Contact cujo dono nao
-- existe em auth.users (100 dos 25.132 em producao, dono removido) fazia a funcao
-- abortar a meio caminho. Esses contatos ficam de fora: sem dono valido nao ha
-- usuario a quem notificar.
--
-- Inatividade passa a sair de COALESCE(last_interaction_at, created_at): contato sem
-- nenhuma interacao registrada desde a criacao e o caso mais critico, nao o menos.
-- O trigger update_contact_relationship_metrics (migration 20260509170538) tentava
-- gravar a coluna inexistente days_without_contact; a referencia viva e esta.
--
-- Volume: no estado atual da producao a varredura marca ~18.685 contatos como
-- 'at_risk'. A primeira execucao e uma recomputacao em massa e passa por todos os
-- triggers de contacts -- rodar com statement_timeout alto. As seguintes so tocam
-- quem mudou de fato.
--
-- Alertas sao limitados a 20 abertos por dono (type = 'relationship_risk' e
-- actioned_at IS NULL). Sem esse teto a primeira execucao criaria ~18 mil alertas de
-- uma vez. O teto e progressivo: conforme o usuario trata os alertas, as proximas
-- execucoes trazem os seguintes, sempre priorizando quem esta ha mais tempo calado.
--
-- Esta funcao ainda nao tem scheduler (nenhum cron.job a chama e nenhum corpo de
-- funcao a invoca). Publicada aqui apenas correta e executavel -- o agendamento e
-- decisao de produto separada.
--
-- Idempotencia: CREATE OR REPLACE com o corpo final (replay em banco novo preservado).
CREATE OR REPLACE FUNCTION public.check_at_risk_contacts()
 RETURNS void
 LANGUAGE plpgsql
 SET search_path TO 'public'
AS $function$
DECLARE
    v_teto_alertas_por_dono CONSTANT integer := 20;
BEGIN
    UPDATE public.contacts c
    SET relationship_stage = 'at_risk'
    WHERE c.relationship_stage NOT IN ('lost', 'at_risk')
      AND (
        c.relationship_score < 30
        OR COALESCE(c.last_interaction_at, c.created_at) < now() - interval '30 days'
      )
      AND EXISTS (SELECT 1 FROM auth.users u WHERE u.id = c.user_id);

    WITH abertos AS (
        SELECT a.user_id, count(*) AS qtd
        FROM public.alerts a
        WHERE a.type = 'relationship_risk'
          AND a.actioned_at IS NULL
        GROUP BY a.user_id
    ),
    candidatos AS (
        SELECT c.id,
               c.user_id,
               row_number() OVER (
                   PARTITION BY c.user_id
                   ORDER BY COALESCE(c.last_interaction_at, c.created_at) NULLS FIRST
               ) AS posicao
        FROM public.contacts c
        JOIN auth.users u ON u.id = c.user_id
        WHERE c.relationship_stage = 'at_risk'
          AND NOT EXISTS (
              SELECT 1 FROM public.alerts a
              WHERE a.contact_id = c.id
                AND a.type = 'relationship_risk'
                AND a.actioned_at IS NULL
          )
    )
    INSERT INTO public.alerts (user_id, contact_id, title, message, description, type, priority)
    SELECT cd.user_id,
           cd.id,
           'Contato em Risco',
           'O contato esta sem interacao ha mais de 30 dias.',
           'O contato esta sem interacao ha mais de 30 dias.',
           'relationship_risk',
           'high'
    FROM candidatos cd
    LEFT JOIN abertos ab ON ab.user_id = cd.user_id
    WHERE cd.posicao + COALESCE(ab.qtd, 0) <= v_teto_alertas_por_dono;
END;
$function$;

-- ─────────────── Grants ───────────────
-- Sem chamador de app nem cron: EXECUTE revogado de anon e authenticated.
-- Produção já está assim (has_function_privilege = false para os dois, 2026-12-15).
REVOKE EXECUTE ON FUNCTION public.check_at_risk_contacts() FROM anon, authenticated;
