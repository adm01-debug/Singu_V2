-- Cria public.v_bitrix_coverage, lida por src/hooks/useQualidadeCadastral.ts:112 (aba "Vinculo Bitrix" de
-- /admin/qualidade-cadastral) e que nunca existiu em nenhum ambiente: a aba so mostra erro.
-- As 3 colunas sao exatamente as do select do hook: total, com_vinculo, sem_vinculo.
-- Vinculo = public.companies.bitrix_company_id preenchido.
-- security_invoker = true + guard de admin no corpo: para quem nao e admin a view retorna 0 linhas, e o
-- hook cai no fallback {total:0,com_vinculo:0,sem_vinculo:0} em vez de vazar contagem global da base.
-- O guard e necessario porque a rota e protegida por <Admin> apenas no front; a edge external-data
-- atende qualquer authenticated.
-- Rollback: DROP VIEW IF EXISTS public.v_bitrix_coverage;

create or replace view public.v_bitrix_coverage
with (security_invoker = true) as
select
  count(*)::bigint                                                      as total,
  count(*) filter (where c.bitrix_company_id is not null)::bigint       as com_vinculo,
  count(*) filter (where c.bitrix_company_id is null)::bigint           as sem_vinculo
from public.companies c
where public.has_role((select auth.uid()), 'admin'::public.app_role);

comment on view public.v_bitrix_coverage is
  'Cobertura de vinculo Bitrix das empresas (total / com / sem), para a aba Vinculo Bitrix de /admin/qualidade-cadastral. Somente admin: retorna 0 linhas para os demais papeis.';

grant select on public.v_bitrix_coverage to authenticated;
revoke insert, update, delete on public.v_bitrix_coverage from authenticated;
