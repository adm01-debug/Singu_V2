-- Compartilhamento de contato sem recursao de policy.
--
-- Sintoma: `infinite recursion detected in policy for relation "contacts"` ao gravar dado pessoal
-- (contact_emails, contact_phones, ...) como `authenticated`. Apareceu no gate de RLS depois de
-- 20261209173000_habilita_compartilhamento_de_contato.sql entrar na main (merge #694, 12/12 17:07);
-- o ultimo run verde da main e de 15:46 do mesmo dia. Reproduzido com o schema do repositorio:
-- `INSERT INTO public.contact_emails` de um contato proprio, como `authenticated`, estoura a recursao.
--
-- Causa: ciclo de policies.
--   1. contacts_compartilhado_select (em `contacts`) le `user_contacts_link`;
--   2. user_contacts_link_dono_gerencia (em `user_contacts_link`) le `contacts`;
--   3. contact_relation_active_owner_or_admin (RESTRICTIVE em `contact_emails`, `contact_phones` e nas
--      demais filhas de dado pessoal) le `contacts`.
-- Qualquer caminho que passe por (3) volta para (1), que ja esta ativo na pilha -> recursao. O
-- cabecalho da migration do compartilhamento afirma "sem recursao" supondo que a policy de
-- `user_contacts_link` nao lia `contacts`; ela le, e fecha o ciclo.
--
-- Correcao minima: quebra o ciclo no elo (2). A posse do contato passa a ser respondida por
-- fn_sou_dono_do_contato(), SECURITY DEFINER com search_path fixo -- mesmo padrao ja usado por
-- fn_contato_de_empresa_reprovada_ic() (20261206231000). A semantica da policy nao muda: o dono segue
-- sendo quem tem shared_by = auth.uid() E e dono do contato; quem recebeu o vinculo continua entrando
-- por user_contacts_link_owner_access. A fronteira continua no usuario: a funcao so responde sim/nao
-- para o auth.uid() do chamador e nao devolve coluna nenhuma.
--
-- Idempotente: DROP POLICY IF EXISTS antes do CREATE. Rollback: DROP FUNCTION e recriar a policy
-- anterior (bloco comentado no fim).

CREATE OR REPLACE FUNCTION public.fn_sou_dono_do_contato(p_contact_id uuid)
RETURNS boolean
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path TO 'public', 'pg_catalog'
AS $function$
  SELECT p_contact_id IS NOT NULL AND EXISTS (
    SELECT 1 FROM public.contacts c
    WHERE c.id = p_contact_id
      AND c.user_id = (SELECT auth.uid())
  );
$function$;

REVOKE ALL ON FUNCTION public.fn_sou_dono_do_contato(uuid) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.fn_sou_dono_do_contato(uuid) TO authenticated, service_role;

DROP POLICY IF EXISTS user_contacts_link_dono_gerencia ON public.user_contacts_link;
CREATE POLICY user_contacts_link_dono_gerencia
  ON public.user_contacts_link
  FOR ALL
  TO authenticated
  USING (
    shared_by = (SELECT auth.uid())
    AND (SELECT public.fn_sou_dono_do_contato(contact_id))
  )
  WITH CHECK (
    shared_by = (SELECT auth.uid())
    AND (SELECT public.fn_sou_dono_do_contato(contact_id))
  );

COMMENT ON FUNCTION public.fn_sou_dono_do_contato(uuid) IS
  'RLS: responde sim/nao se o contato pertence ao auth.uid() do chamador. Existe para a policy de user_contacts_link nao ler contacts sob RLS (ciclo de policies descrito em 20261212200000).';

-- Rollback (nao executar no mesmo passo):
--   DROP POLICY IF EXISTS user_contacts_link_dono_gerencia ON public.user_contacts_link;
--   CREATE POLICY user_contacts_link_dono_gerencia ON public.user_contacts_link
--     FOR ALL TO authenticated
--     USING (shared_by = (SELECT auth.uid()) AND EXISTS (
--       SELECT 1 FROM public.contacts c
--       WHERE c.id = user_contacts_link.contact_id AND c.user_id = (SELECT auth.uid())))
--     WITH CHECK (shared_by = (SELECT auth.uid()) AND EXISTS (
--       SELECT 1 FROM public.contacts c
--       WHERE c.id = user_contacts_link.contact_id AND c.user_id = (SELECT auth.uid())));
--   DROP FUNCTION IF EXISTS public.fn_sou_dono_do_contato(uuid);
