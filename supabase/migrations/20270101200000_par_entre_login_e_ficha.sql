-- O par entre o login e a ficha da equipe é confirmado por um administrador, uma vez por pessoa (coordenador, 27/12/2026).
--
-- Segue INTEGRACAO/acesso-por-colaborador.md, do Departamento Pessoal: o sistema sugere, a pessoa confirma, nada é adivinhado.
--   * equipe_logins_sem_ficha: quem tem login e não tem ficha ligada, com a sugestão. E-mail igual é sugestão forte; nome igual, fraca.
--   * equipe_confirmar_par: liga. Não ativa ninguém nem torna vendedor: isso continua na tela da equipe.
--   * equipe_desfazer_par: desliga, com motivo.
-- Só administrador com segundo fator. O que mudou fica em equipe_trilha. Quem não tem par não perde acesso.

SET lock_timeout TO '5s';

CREATE OR REPLACE FUNCTION public.fn_equipe_exigir_admin()
RETURNS void
LANGUAGE plpgsql
STABLE
SET search_path TO 'public', 'pg_temp'
AS $fn$
BEGIN
  IF auth.uid() IS NULL OR coalesce(auth.jwt()->>'aal', '') <> 'aal2' OR NOT public.has_role(auth.uid(), 'admin'::public.app_role) THEN
    RAISE EXCEPTION 'Só o administrador, com segundo fator, confirma de quem é cada login' USING ERRCODE = '42501';
  END IF;
END;
$fn$;

CREATE OR REPLACE FUNCTION public.equipe_logins_sem_ficha()
RETURNS TABLE (perfil_id uuid, nome text, email text, ultimo_acesso timestamptz, ficha_id integer, ficha_nome text, ficha_ativa boolean, clientes integer, sugestao text)
LANGUAGE plpgsql
STABLE
SECURITY DEFINER
SET search_path TO 'public', 'extensions', 'pg_temp'
AS $fn$
BEGIN
  PERFORM public.fn_equipe_exigir_admin();
  RETURN QUERY
  SELECT p.id, coalesce(nullif(btrim(p.full_name), ''), split_part(p.email, '@', 1))::text, p.email::text, a.last_sign_in_at,
         s.id, s.name::text, s.is_active, (SELECT count(*)::integer FROM public.customers c WHERE c.vendedor_id = s.id AND c.deleted_at IS NULL), s.sugestao
    FROM public.profiles p
    JOIN auth.users a ON a.id = p.id
    LEFT JOIN LATERAL (
      SELECT u.id, u.name, u.is_active, CASE WHEN lower(btrim(u.email)) = lower(btrim(p.email)) THEN 'mesmo e-mail' ELSE 'mesmo nome' END AS sugestao
        FROM public.users u
       WHERE NOT EXISTS (SELECT 1 FROM public.profiles q WHERE q.bitrix_user_id = u.id)
         AND (lower(btrim(u.email)) = lower(btrim(p.email))
              -- só o primeiro nome não diz quem é
              OR (position(' ' IN btrim(coalesce(p.full_name, ''))) > 0 AND lower(unaccent(btrim(u.name))) = lower(unaccent(btrim(p.full_name)))))
       -- a ficha que nasce vazia com o login perde para a que já tem clientes
       ORDER BY EXISTS (SELECT 1 FROM public.customers c WHERE c.vendedor_id = u.id AND c.deleted_at IS NULL) DESC, (lower(btrim(u.email)) = lower(btrim(p.email))) DESC, u.id
       LIMIT 1) s ON true
   WHERE p.bitrix_user_id IS NULL AND p.is_active
   ORDER BY a.last_sign_in_at DESC NULLS LAST, 2;
END;
$fn$;

CREATE OR REPLACE FUNCTION public.equipe_confirmar_par(p_perfil_id uuid, p_ficha_id integer)
RETURNS void
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $fn$
DECLARE
  p public.profiles;
  v_dono text;
BEGIN
  PERFORM public.fn_equipe_exigir_admin();
  SELECT * INTO p FROM public.profiles WHERE id = p_perfil_id FOR UPDATE;
  PERFORM 1 FROM public.users u WHERE u.id = p_ficha_id FOR UPDATE;
  IF p.id IS NULL OR NOT FOUND THEN
    RAISE EXCEPTION 'Escolha o login e a ficha' USING ERRCODE = '22023';
  END IF;
  IF p.bitrix_user_id IS NOT NULL THEN
    RAISE EXCEPTION 'Este login já está ligado a uma ficha. Desfaça antes de trocar' USING ERRCODE = '55000';
  END IF;
  SELECT q.email INTO v_dono FROM public.profiles q WHERE q.bitrix_user_id = p_ficha_id LIMIT 1;
  IF v_dono IS NOT NULL THEN
    RAISE EXCEPTION 'Esta ficha já é do login %', v_dono USING ERRCODE = '55000';
  END IF;
  INSERT INTO public.equipe_trilha (tabela, registro, antes, motivo, origem)
  VALUES ('profiles', p.id::text, jsonb_build_object('bitrix_user_id', NULL), 'par confirmado com a ficha ' || p_ficha_id || ' por ' || auth.uid(), 'par_confirmado');
  UPDATE public.profiles SET bitrix_user_id = p_ficha_id WHERE id = p.id;
END;
$fn$;

CREATE OR REPLACE FUNCTION public.equipe_desfazer_par(p_perfil_id uuid, p_motivo text)
RETURNS void
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $fn$
DECLARE
  p public.profiles;
BEGIN
  PERFORM public.fn_equipe_exigir_admin();
  IF length(btrim(coalesce(p_motivo, ''))) < 3 THEN
    RAISE EXCEPTION 'Diga por que o par está errado' USING ERRCODE = '22023';
  END IF;
  SELECT * INTO p FROM public.profiles WHERE id = p_perfil_id FOR UPDATE;
  IF p.bitrix_user_id IS NULL THEN
    RAISE EXCEPTION 'Este login não está ligado a nenhuma ficha' USING ERRCODE = '55000';
  END IF;
  INSERT INTO public.equipe_trilha (tabela, registro, antes, motivo, origem)
  VALUES ('profiles', p.id::text, jsonb_build_object('bitrix_user_id', p.bitrix_user_id), left(btrim(p_motivo), 500) || ' (por ' || auth.uid() || ')', 'par_desfeito');
  UPDATE public.profiles SET bitrix_user_id = NULL WHERE id = p.id;
END;
$fn$;

DO $acl$
DECLARE
  f text;
BEGIN
  FOREACH f IN ARRAY ARRAY['fn_equipe_exigir_admin()', 'equipe_logins_sem_ficha()', 'equipe_confirmar_par(uuid, integer)', 'equipe_desfazer_par(uuid, text)'] LOOP
    EXECUTE format('REVOKE ALL ON FUNCTION public.%s FROM PUBLIC, anon', f);
    EXECUTE format('GRANT EXECUTE ON FUNCTION public.%s TO authenticated, service_role', f);
  END LOOP;
END $acl$;

RESET lock_timeout;

-- DOWN MIGRATION (manual; os pares e a trilha ficam):
-- DROP FUNCTION IF EXISTS public.equipe_desfazer_par(uuid, text), public.equipe_confirmar_par(uuid, integer),
--   public.equipe_logins_sem_ficha(), public.fn_equipe_exigir_admin();
