-- Volta da 20261209105537_corrige_lgpd.sql (E180 - registro).
-- So registro; nao execute. A ida reescreveu export_customer_data_lgpd(uuid) e anonymize_customer_data_lgpd(uuid, text)
-- e fechou EXECUTE para PUBLIC, anon e authenticated, deixando so service_role.
-- Nao ha copia do corpo anterior no repositorio; para voltar o corpo, use o arquivo anterior que definiu cada
-- funcao (git log -S export_customer_data_lgpd). O desfazer abaixo devolve as permissoes ao estado anterior.
SET lock_timeout TO '5s';
REVOKE EXECUTE ON FUNCTION public.export_customer_data_lgpd(uuid) FROM service_role;
GRANT EXECUTE ON FUNCTION public.export_customer_data_lgpd(uuid) TO PUBLIC, anon, authenticated;
REVOKE EXECUTE ON FUNCTION public.anonymize_customer_data_lgpd(uuid, text) FROM service_role;
GRANT EXECUTE ON FUNCTION public.anonymize_customer_data_lgpd(uuid, text) TO PUBLIC, anon, authenticated;
