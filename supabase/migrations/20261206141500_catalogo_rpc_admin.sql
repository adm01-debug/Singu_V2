-- Catálogo de RPCs do banco para a tela /admin/catalogo-rpc.
-- Expõe apenas metadados (pg_proc) das funções que o papel `authenticated` já pode
-- executar hoje via PostgREST; não concede nenhuma permissão nova.
-- SECURITY INVOKER de propósito: só lê catálogos do Postgres (pg_proc, pg_namespace),
-- que já são legíveis por qualquer papel, e o guard de admin vem de has_role(), que é
-- DEFINER. Não entra, portanto, no baseline de DEFINERs de tests/rls/.
-- Rollback: DROP FUNCTION IF EXISTS public.get_rpc_catalog();

create or replace function public.get_rpc_catalog()
returns table (
  nome text,
  categoria text,
  argumentos jsonb,
  assinatura text,
  tipo_retorno text,
  somente_leitura boolean,
  security_definer boolean,
  retorna_conjunto boolean,
  comentario text
)
language plpgsql
stable
security invoker
set search_path = public, pg_catalog
as $$
begin
  if not public.has_role(auth.uid(), 'admin'::public.app_role) then
    raise exception 'acesso restrito a administradores' using errcode = '42501';
  end if;

  return query
  select
    p.proname::text,
    (case
      when p.proname like 'get\_%' or p.proname like 'list\_%'
        then nullif(split_part(p.proname, '_', 2), '')
      else nullif(split_part(p.proname, '_', 1), '')
     end)::text,
    coalesce(
      (
        select jsonb_agg(
                 jsonb_build_object(
                   'nome', coalesce(p.proargnames[i], 'arg' || i),
                   'tipo', format_type(p.proargtypes[i - 1], null),
                   'tem_default', i > (p.pronargs - p.pronargdefaults)
                 )
                 order by i
               )
        from generate_series(1, p.pronargs) as i
      ),
      '[]'::jsonb
    ),
    pg_get_function_arguments(p.oid)::text,
    pg_get_function_result(p.oid)::text,
    p.provolatile in ('i', 's'),
    p.prosecdef,
    p.proretset,
    obj_description(p.oid, 'pg_proc')::text
  from pg_proc p
  join pg_namespace n on n.oid = p.pronamespace
  where n.nspname = 'public'
    and p.prokind = 'f'
    and p.prorettype <> 'trigger'::regtype
    and has_function_privilege('authenticated', p.oid, 'EXECUTE')
  order by p.proname;
end;
$$;

comment on function public.get_rpc_catalog() is
  'Metadados das funções public chamáveis por authenticated. Só admin. Usado por /admin/catalogo-rpc.';

revoke all on function public.get_rpc_catalog() from public;
grant execute on function public.get_rpc_catalog() to authenticated;
