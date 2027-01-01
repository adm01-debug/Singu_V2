-- Volta da 20261209105123_corrige_predict_churn_e_update_goal_progress.sql (E180 - registro).
-- So registro; nao execute. A ida reescreveu assert_user_goal_access(uuid), update_goal_progress(uuid, numeric)
-- e predict_churn(uuid) e fechou EXECUTE de anon/PUBLIC (so authenticated e service_role).
-- Nao ha copia do corpo anterior no repositorio; para voltar o corpo, use o arquivo anterior que definiu
-- cada funcao (git log -S assert_user_goal_access). O desfazer abaixo devolve as permissoes ao estado anterior.
SET lock_timeout TO '5s';
REVOKE ALL ON FUNCTION public.assert_user_goal_access(uuid) FROM anon;
GRANT EXECUTE ON FUNCTION public.assert_user_goal_access(uuid) TO PUBLIC;
REVOKE ALL ON FUNCTION public.predict_churn(uuid) FROM anon;
GRANT EXECUTE ON FUNCTION public.predict_churn(uuid) TO PUBLIC;
