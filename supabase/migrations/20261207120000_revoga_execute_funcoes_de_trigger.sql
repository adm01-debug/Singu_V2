-- Funcoes de trigger nao sao chamadas por role de API: o proprio SGBD as invoca.
-- contacts_evaluate_nurturing_triggers() e as tres funcoes de 'link_contact' nasceram
-- em 20261205200000_captura_gera_contato.sql e 20261205210000_nurturing_motor_de_gatilhos.sql
-- herdando o EXECUTE default de PUBLIC, que a role anon herda. O gate de RLS
-- (tests/rls/functions_authenticated_allowlist.sql) acusou anon executando as quatro.
-- Revogar de PUBLIC/anon/authenticated fecha a superficie sem quebrar o trigger.

REVOKE ALL ON FUNCTION public.contacts_evaluate_nurturing_triggers() FROM PUBLIC, anon, authenticated;
REVOKE ALL ON FUNCTION public.form_submissions_link_contact()       FROM PUBLIC, anon, authenticated;
REVOKE ALL ON FUNCTION public.form_submissions_touchpoint_contact() FROM PUBLIC, anon, authenticated;
REVOKE ALL ON FUNCTION public.landing_page_submissions_link_contact() FROM PUBLIC, anon, authenticated;
