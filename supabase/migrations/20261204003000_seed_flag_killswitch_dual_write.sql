-- B/N04: o proxy de dual-write agora consulta `dual_write_enabled` antes de espelhar.
-- Sem a linha, `!flag?.enabled` desligaria o espelhamento para sempre; com `enabled = false`
-- o comportamento atual (nada espelhado) se mantem e o operador liga a flag no painel
-- quando o bake comecar. O verificador `dual-write-diverge.ts` a desliga sozinho na divergencia.
insert into public.feature_flags (name, enabled, description, roles)
values (
  'dual_write_enabled',
  false,
  'Kill-switch do dual-write-proxy: liga o espelhamento para o banco legado durante o bake. Desligada automaticamente quando a divergencia passa do limite.',
  '{}'
)
on conflict (name) do nothing;
