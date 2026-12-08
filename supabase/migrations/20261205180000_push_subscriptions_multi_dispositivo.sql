-- CS-3: push_subscriptions precisa aceitar mais de um dispositivo por usuário.
--
-- A tabela nasceu (20260109173224) com UNIQUE (user_id, endpoint) — vários
-- navegadores/celulares por pessoa. Duas migrations de espelho da produção
-- (20260321123133 e 20260321130011) recriaram o schema com UNIQUE (user_id),
-- o que quebra todo registro do frontend, que faz upsert em
-- onConflict: "user_id,endpoint" (src/lib/pushNotifications.ts).
--
-- Estado final = o original: unicidade por (user_id, endpoint). O endpoint do
-- Push API é único por navegador; a mesma pessoa pode ter N aparelhos.
--
-- Idempotente: só age se a constraint errada existir.

DO $$
DECLARE
  c record;
  tem_par boolean := false;
BEGIN
  FOR c IN
    SELECT conname, pg_get_constraintdef(oid) AS def
      FROM pg_constraint
     WHERE conrelid = 'public.push_subscriptions'::regclass
       AND contype = 'u'
  LOOP
    IF c.def LIKE '%UNIQUE (user_id)%' THEN
      EXECUTE format('ALTER TABLE public.push_subscriptions DROP CONSTRAINT %I', c.conname);
      RAISE NOTICE 'CS-3: removida constraint % (um dispositivo por usuário)', c.conname;
    ELSIF c.def LIKE '%UNIQUE (user_id, endpoint)%' THEN
      tem_par := true;
    END IF;
  END LOOP;

  IF NOT tem_par THEN
    ALTER TABLE public.push_subscriptions
      ADD CONSTRAINT push_subscriptions_user_id_endpoint_key UNIQUE (user_id, endpoint);
  END IF;
END
$$;

CREATE INDEX IF NOT EXISTS idx_push_subscriptions_user_id
  ON public.push_subscriptions (user_id);

COMMENT ON TABLE public.push_subscriptions IS
  'CS-3: um usuário pode ter N dispositivos; unicidade é (user_id, endpoint).';