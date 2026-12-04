BEGIN;
-- REV-007: prova que escrita em território exige gestão (admin/manager) ou ser o
-- responsável do próprio território, e que a leitura segue liberada para quem está
-- autenticado. Antes desta invariante a policy `territories_all` liberava ALL para
-- qualquer usuário logado.
--
-- A migration 20260925102411 liga trg_valida_dominio_signup em auth.users: sem o
-- domínio na allowlist o INSERT de fixture é recusado. Libera o domínio de prova
-- apenas nesta transação (o ROLLBACK do fim desfaz).
INSERT INTO public.config_regras_negocio (chave, valor)
VALUES ('DOMINIOS_SIGNUP_PERMITIDOS', 'territorio.example.invalid')
ON CONFLICT (chave) DO UPDATE
  SET valor = concat_ws(',', nullif(btrim(public.config_regras_negocio.valor), ''), 'territorio.example.invalid'),
      updated_at = now();

DO $territorios$
DECLARE
  actor_admin uuid;
  actor_a uuid;
  actor_b uuid;
  territorio uuid := gen_random_uuid();
  changed integer;
  visiveis integer;
  recusou boolean;
BEGIN
  -- Admin de verdade, ou um criado só para a prova.
  SELECT id INTO actor_admin FROM auth.users u
    WHERE EXISTS (SELECT 1 FROM public.user_roles ur
      WHERE ur.user_id = u.id AND ur.role = 'admin'::public.app_role)
    ORDER BY u.created_at LIMIT 1;
  IF actor_admin IS NULL THEN
    actor_admin := gen_random_uuid();
    INSERT INTO auth.users(id, email, raw_user_meta_data)
      VALUES (actor_admin, actor_admin::text || '@territorio.example.invalid',
              '{"first_name":"Prova","last_name":"Admin"}');
    INSERT INTO public.user_roles(user_id, role) VALUES (actor_admin, 'admin');
  END IF;

  -- actor_a: conta comum que será a responsável pelo território.
  actor_a := gen_random_uuid();
  INSERT INTO auth.users(id, email, raw_user_meta_data)
    VALUES (actor_a, actor_a::text || '@territorio.example.invalid',
            '{"first_name":"Prova","last_name":"Responsavel"}');

  -- actor_b: conta comum sem nenhum vínculo com o território.
  actor_b := gen_random_uuid();
  INSERT INTO auth.users(id, email, raw_user_meta_data)
    VALUES (actor_b, actor_b::text || '@territorio.example.invalid',
            '{"first_name":"Prova","last_name":"Estranho"}');

  -- Fixture criada fora da RLS (a transação roda como superusuário até o SET ROLE).
  INSERT INTO public.territories(id, name, manager_id, is_active)
    VALUES (territorio, 'Território de prova REV-007', actor_a, true);

  -- ───────── conta comum sem vínculo: lê, mas não escreve ─────────
  PERFORM set_config('request.jwt.claim.sub', actor_b::text, true);
  PERFORM set_config('request.jwt.claims',
    jsonb_build_object('sub', actor_b, 'role', 'authenticated', 'aal', 'aal1')::text, true);
  EXECUTE 'SET LOCAL ROLE authenticated';

  SELECT count(*) INTO visiveis FROM public.territories WHERE id = territorio;
  IF visiveis <> 1 THEN
    RAISE EXCEPTION 'Conta comum perdeu a leitura de território (território é dado de referência)';
  END IF;

  UPDATE public.territories SET name = 'invadido' WHERE id = territorio;
  GET DIAGNOSTICS changed = ROW_COUNT;
  IF changed <> 0 THEN
    RAISE EXCEPTION 'Conta comum editou território alheio';
  END IF;

  DELETE FROM public.territories WHERE id = territorio;
  GET DIAGNOSTICS changed = ROW_COUNT;
  IF changed <> 0 THEN
    RAISE EXCEPTION 'Conta comum excluiu território alheio';
  END IF;

  recusou := false;
  BEGIN
    INSERT INTO public.territories(name, manager_id, is_active)
      VALUES ('Território criado por conta comum', actor_b, true);
  EXCEPTION WHEN insufficient_privilege THEN
    recusou := true;
  END;
  IF NOT recusou THEN
    RAISE EXCEPTION 'Conta comum criou território';
  END IF;

  -- ───────── responsável pelo território: edita o seu ─────────
  EXECUTE 'RESET ROLE';
  PERFORM set_config('request.jwt.claim.sub', actor_a::text, true);
  PERFORM set_config('request.jwt.claims',
    jsonb_build_object('sub', actor_a, 'role', 'authenticated', 'aal', 'aal1')::text, true);
  EXECUTE 'SET LOCAL ROLE authenticated';

  UPDATE public.territories SET description = 'ajuste do responsável' WHERE id = territorio;
  GET DIAGNOSTICS changed = ROW_COUNT;
  IF changed <> 1 THEN
    RAISE EXCEPTION 'Responsável não conseguiu editar o próprio território';
  END IF;

  -- Não pode passar o território para outra pessoa sem ser gestão. Aqui a linha
  -- passa pelo USING (ele é o responsável) e cai no WITH CHECK, que o Postgres
  -- recusa com erro 42501 — não com zero linhas afetadas.
  recusou := false;
  BEGIN
    UPDATE public.territories SET manager_id = actor_b WHERE id = territorio;
  EXCEPTION WHEN insufficient_privilege THEN
    recusou := true;
  END;
  IF NOT recusou THEN
    RAISE EXCEPTION 'Responsável transferiu o território sem ser gestão';
  END IF;

  -- ───────── admin: edita e exclui ─────────
  EXECUTE 'RESET ROLE';
  PERFORM set_config('request.jwt.claim.sub', actor_admin::text, true);
  PERFORM set_config('request.jwt.claims',
    jsonb_build_object('sub', actor_admin, 'role', 'authenticated', 'aal', 'aal2')::text, true);
  EXECUTE 'SET LOCAL ROLE authenticated';

  UPDATE public.territories SET manager_id = actor_b WHERE id = territorio;
  GET DIAGNOSTICS changed = ROW_COUNT;
  IF changed <> 1 THEN
    RAISE EXCEPTION 'Administrador não conseguiu reatribuir território';
  END IF;

  DELETE FROM public.territories WHERE id = territorio;
  GET DIAGNOSTICS changed = ROW_COUNT;
  IF changed <> 1 THEN
    RAISE EXCEPTION 'Administrador não conseguiu excluir território';
  END IF;

  EXECUTE 'RESET ROLE';
END;
$territorios$;

SELECT 'territories_owner_scope: OK' AS resultado;
ROLLBACK;
