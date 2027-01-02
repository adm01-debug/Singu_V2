-- Carga do banco (mural 10975/10976, corrigida por 10993, prioridade 2).
-- Mede, em banco descartavel, as tres leituras que pesavam no disco, com volume parecido com producao:
--   (1) get_overdue_tasks: interactions com ~23% em follow-up aberto e atrasado; lembretes;
--   (2) health_alerts: 4.017 linhas de ~40 KB lidas por contact_id (contato 360 e grafico de saude);
--   (3) companies pela policy da carteira do vendedor (fn_carteira_minhas_empresas).
-- Os dados de carga ficam no banco descartavel singu-carga (apagado ao fim). Rodar:
--   docker exec -i singu-carga psql -U postgres -d postgres -v ON_ERROR_STOP=1 -q < scripts/perf/carga_do_banco.sql
\set ON_ERROR_STOP on
\set QUIET on

-- 0) limpa o ensaio anterior. As tabelas de historico tem gatilho que proibe DELETE/TRUNCATE (regra de
--    negocio); aqui os gatilhos sao desligados so nesta sessao, so nessas tabelas, e religados no fim.
DO $$
DECLARE t text;
BEGIN
  IF EXISTS (SELECT 1 FROM public.companies LIMIT 1) THEN
    FOR t IN SELECT DISTINCT c.relname FROM pg_trigger g JOIN pg_class c ON c.oid = g.tgrelid JOIN pg_proc p ON p.oid = g.tgfoid
             WHERE p.proname = 'bloqueia_exclusao_de_interacao' AND NOT g.tgisinternal AND c.relnamespace = 'public'::regnamespace
               AND c.relkind = 'r' AND c.relname IN ('interactions','interactions_audit','whatsapp_messages','call_logs')
    LOOP
      EXECUTE format('ALTER TABLE public.%I DISABLE TRIGGER USER', t);
    END LOOP;
    TRUNCATE public.interactions, public.reminders, public.health_alerts, public.customers, public.companies, public.contacts, public.profiles, public.users CASCADE;
    FOR t IN SELECT DISTINCT c.relname FROM pg_trigger g JOIN pg_class c ON c.oid = g.tgrelid JOIN pg_proc p ON p.oid = g.tgfoid
             WHERE p.proname = 'bloqueia_exclusao_de_interacao' AND NOT g.tgisinternal AND c.relnamespace = 'public'::regnamespace
               AND c.relkind = 'r' AND c.relname IN ('interactions','interactions_audit','whatsapp_messages','call_logs')
    LOOP
      EXECUTE format('ALTER TABLE public.%I ENABLE TRIGGER USER', t);
    END LOOP;
  END IF;
END $$;

-- 1) companies: 95.000 linhas (50 por usuario), 5% excluidas.
--    Carregada em lotes numa SO instrucao autocommit, com o gatilho de CNPJ unico desligado so durante a
--    carga (no ensaio): com ele cada linha segura um advisory lock ate o fim da instrucao e o limite
--    max_locks_per_transaction (64) estoura por volta de 1.000 linhas. O CHECK de CNPJ unico e conferido no fim.
DO $$
DECLARE t text;
BEGIN
  FOR t IN SELECT tgname FROM pg_trigger WHERE tgrelid = 'public.companies'::regclass AND tgname = 'trg_companies_cnpj_unico' LOOP
    EXECUTE 'ALTER TABLE public.companies DISABLE TRIGGER ' || quote_ident(t);
  END LOOP;
  FOR ini IN 1..95000 BY 5000 LOOP
    INSERT INTO public.companies (id, user_id, nome_fantasia, razao_social, nome_crm, cnpj, status, deleted_at)
    SELECT md5('co' || g)::uuid, md5('us' || (g % 95))::uuid, 'Empresa ' || g, 'RAZAO ' || g, 'CRM ' || g,
           lpad((10000000000 + g)::text, 14, '0000'), 'ativo', CASE WHEN g % 20 = 0 THEN now() - interval '3 days' END
    FROM generate_series(ini, ini + 4999) g;
  END LOOP;
  FOR t IN SELECT tgname FROM pg_trigger WHERE tgrelid = 'public.companies'::regclass AND tgname = 'trg_companies_cnpj_unico' LOOP
    EXECUTE 'ALTER TABLE public.companies ENABLE TRIGGER ' || quote_ident(t);
  END LOOP;
END $$;
DO $$
BEGIN
  IF (SELECT count(*) FROM (SELECT public.fn_cnpj_chave(cnpj) k FROM public.companies WHERE deleted_at IS NULL GROUP BY 1 HAVING count(*) > 1) d) > 0 THEN
    RAISE EXCEPTION 'carga de ensaio com CNPJ repetido';
  END IF;
END $$;

-- 2) contas reais do auth (o gatilho user_id_existente exige) e usuarios/pessoas de ensaio
--    us0 -> users.id 1000 (vendedor com carteira); us1..us95 -> pessoas de trabalho
INSERT INTO auth.users (instance_id, id, aud, role, email, encrypted_password, confirmed_at, raw_app_meta_data, raw_user_meta_data, created_at, updated_at)
SELECT '00000000-0000-0000-0000-000000000000', md5('us' || g)::uuid, 'authenticated', 'authenticated', 'u' || g || '@rls.example.invalid', '', now(), '{}', '{}', now(), now()
FROM generate_series(0, 95) g
ON CONFLICT (id) DO NOTHING;
INSERT INTO public.profiles (id, email, full_name)
SELECT md5('us' || g)::uuid, 'u' || g || '@rls.example.invalid', 'Usuario ' || g
FROM generate_series(0, 95) g
ON CONFLICT (id) DO NOTHING;
INSERT INTO public.users (id, name, email, is_vendedor) OVERRIDING SYSTEM VALUE
SELECT CASE WHEN g = 0 THEN 1000 ELSE g END, 'Usuario ' || g, 'u' || g || '@rls.example.invalid', g = 0
FROM generate_series(0, 95) g;
SELECT setval(pg_get_serial_sequence('public.users','id'), 2000);
UPDATE public.profiles p SET full_name = 'Usuario ' || v.g, bitrix_user_id = CASE WHEN v.g = 0 THEN 1000 ELSE v.g END
FROM (SELECT g FROM generate_series(0, 95) g) v WHERE p.id = md5('us' || v.g)::uuid;
DO $$
BEGIN
  IF (SELECT count(*) FROM public.profiles p JOIN (SELECT md5('us' || g)::uuid id FROM generate_series(0, 95) g) v USING (id) WHERE p.bitrix_user_id IS NOT NULL) <> 96 THEN
    RAISE EXCEPTION 'carga: perfis de ensaio sem vinculo com users';
  END IF;
END $$;

-- 3) contatos: 8.000
INSERT INTO public.contacts (id, user_id, company_id, first_name, email)
SELECT md5('ct' || g)::uuid, md5('us' || (g % 95))::uuid, md5('co' || (g % 95000 + 1))::uuid, 'Contato ' || g, 'c' || g || '@ensaio.local'
FROM generate_series(1, 8000) g;

-- 4) interactions: 139.000 linhas, 23% em follow-up aberto e atrasado (o que o indice parcial guarda)
INSERT INTO public.interactions (id, user_id, contact_id, company_id, type, title, follow_up_required, requer_followup,
                                 followup_concluido, follow_up_date, data_followup, created_by, data_interacao, created_at)
SELECT md5('in' || g)::uuid, md5('us' || (g % 95))::uuid, NULL, md5('co' || (g % 95000 + 1))::uuid, 'call', 'carga ' || g,
       (g % 10 = 0), (g % 10 = 0), (g % 160 = 0),
       CASE WHEN g % 10 = 0 AND g % 2 = 0 THEN CURRENT_DATE - (g % 400) END,
       now() - ((g % 400) || ' days')::interval,
       md5('us' || ((g * 7) % 95))::uuid, now() - ((g % 400) || ' days')::interval, now() - ((g % 400) || ' days')::interval
FROM generate_series(1, 139000) g;

-- 5) reminders: 8.000, metade atrasada
INSERT INTO public.reminders (id, company_id, user_id, title, reminder_date, priority, is_completed)
SELECT md5('re' || g)::uuid, md5('co' || (g % 95000 + 1))::uuid, md5('us' || (g % 95))::uuid, 'lembrete ' || g,
       now() - (((g % 60) - 20) || ' days')::interval, 'media', (g % 2 = 0)
FROM generate_series(1, 8000) g;

-- 6) health_alerts: 4.017 linhas, ~40 KB cada (description + factors grandes, como em producao)
INSERT INTO public.health_alerts (id, user_id, contact_id, alert_type, health_score, previous_score, title, description,
                                  factors, dismissed, notified_via, created_at)
SELECT md5('ha' || g)::uuid, c.user_id, c.id, CASE WHEN g <= 4000 THEN 'critical' ELSE 'warning' END, 20, 70,
       'Alerta ' || g, repeat('texto de descricao do alerta de saude do relacionamento ', 50),
       jsonb_build_object('motivos', jsonb_build_array(repeat('fator ', 120), repeat('fator ', 120)), 'queda', g % 50),
       (g > 4000), ARRAY['email'], now() - ((g % 90) || ' days')::interval
FROM generate_series(1, 4017) g
JOIN public.contacts c ON c.id = md5('ct' || (1 + (g % 4000)))::uuid;

-- 7) carteira do vendedor us0: 120 empresas
INSERT INTO public.customers (id, vendedor_id, company_id)
SELECT md5('cu' || g)::uuid, 1000, md5('co' || (g % 95000 + 1))::uuid
FROM generate_series(1, 120) g;

ANALYZE public.companies; ANALYZE public.interactions; ANALYZE public.reminders; ANALYZE public.health_alerts; ANALYZE public.customers; ANALYZE public.contacts;
-- pg_stat_reset exige superusuario; a medicao inteira roda como 'postgres', entao as estatisticas ja sao nossas.
SELECT pg_size_pretty(pg_database_size(current_database())) AS banco;

\echo '==== tamanhos (heap + indices) ===='
SELECT 'companies' t, pg_size_pretty(pg_total_relation_size('public.companies')) s UNION ALL
SELECT 'interactions', pg_size_pretty(pg_total_relation_size('public.interactions')) UNION ALL
SELECT 'reminders', pg_size_pretty(pg_total_relation_size('public.reminders')) UNION ALL
SELECT 'health_alerts', pg_size_pretty(pg_total_relation_size('public.health_alerts')) UNION ALL
SELECT 'health_alerts_heap', pg_size_pretty(pg_relation_size('public.health_alerts')) UNION ALL
SELECT 'interactions_heap', pg_size_pretty(pg_relation_size('public.interactions'));