CREATE OR REPLACE FUNCTION public.fn_vendas_definir_preferencias(p_sound_enabled boolean, p_sound_volume numeric, p_celebration_sound text, p_notification_sound text)
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'pg_catalog', 'pg_temp'
AS $function$
declare
  v_sp uuid;
  v_sons text[] := array['default', 'aplauso', 'sino', 'moeda', 'silencioso'];
begin
  if (select auth.uid()) is null then
    raise exception 'sem sessao' using errcode = '42501';
  end if;
  v_sp := public.fn_vendas_meu_vendedor();
  if v_sp is null then
    raise exception 'usuario sem cadastro de vendedor' using errcode = '42501';
  end if;
  if p_sound_volume is null or p_sound_volume < 0 or p_sound_volume > 1 then
    raise exception 'volume deve ficar entre 0 e 1' using errcode = '22023';
  end if;
  if not (coalesce(p_celebration_sound, 'default') = any (v_sons))
     or not (coalesce(p_notification_sound, 'default') = any (v_sons)) then
    raise exception 'som fora da lista permitida' using errcode = '22023';
  end if;

  insert into public.salesperson_preferences
    (salesperson_id, sound_enabled, sound_volume, celebration_sound, notification_sound)
  values (v_sp, coalesce(p_sound_enabled, true), round(p_sound_volume, 2),
          coalesce(p_celebration_sound, 'default'), coalesce(p_notification_sound, 'default'))
  on conflict (salesperson_id) do update
    set sound_enabled = excluded.sound_enabled,
        sound_volume = excluded.sound_volume,
        celebration_sound = excluded.celebration_sound,
        notification_sound = excluded.notification_sound,
        updated_at = now();
end $function$
