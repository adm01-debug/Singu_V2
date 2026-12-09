import { useMutation, useQuery, useQueryClient } from '@tanstack/react-query';
import { supabase } from '@/integrations/supabase/client';
import { useAuth } from '@/hooks/useAuth';
import { toast } from 'sonner';
import { logger } from '@/lib/logger';
import type { Tables } from '@/integrations/supabase/types';

export type AllowedCity = Tables<'city_whitelist'>;

export const normalizeCity = (s: string) =>
  s.normalize('NFD').replace(/[̀-ͯ]/g, '').trim().toLowerCase();

export interface CityInput { country_code: string; city_name: string; region: string }

/** Regras: país de 2 letras, cidade 2–120 caracteres e sem duplicidade (ignora acento e caixa). */
export function validateCity(i: CityInput, existing: Pick<AllowedCity, 'country_code' | 'city_name'>[]): string | null {
  if (!/^[A-Za-z]{2}$/.test(i.country_code.trim())) return 'Informe o país com 2 letras (ex.: BR).';
  const name = i.city_name.trim();
  if (name.length < 2 || name.length > 120) return 'O nome da cidade deve ter entre 2 e 120 caracteres.';
  const dup = existing.some((c) =>
    c.country_code.trim().toUpperCase() === i.country_code.trim().toUpperCase() && normalizeCity(c.city_name) === normalizeCity(name));
  return dup ? 'Esta cidade já está na lista.' : null;
}

export function useCityWhitelist() {
  const { user } = useAuth();
  const qc = useQueryClient();
  const key = ['city-whitelist', user?.id];

  const list = useQuery({
    queryKey: key,
    enabled: !!user,
    queryFn: async () => {
      const { data, error } = await supabase.from('city_whitelist').select('*')
        .eq('user_id', user!.id).order('city_name').limit(500);
      if (error) throw error;
      return data ?? [];
    },
  });

  const onError = (e: unknown) => { logger.error('[city_whitelist] falha', e); toast.error('Não foi possível salvar a cidade.'); };

  const add = useMutation({
    mutationFn: async (i: CityInput) => {
      if (!user) throw new Error('Não autenticado');
      const invalid = validateCity(i, list.data ?? []);
      if (invalid) throw new Error(invalid);
      const { error } = await supabase.from('city_whitelist').insert({
        user_id: user.id, country_code: i.country_code.trim().toUpperCase(),
        city_name: i.city_name.trim(), region: i.region.trim() || null,
      });
      if (error) throw error;
    },
    onSuccess: () => { toast.success('Cidade adicionada'); qc.invalidateQueries({ queryKey: key }); },
    onError: (e: Error) => (e.message.includes('cidade') || e.message.includes('país') ? toast.error(e.message) : onError(e)),
  });

  const toggle = useMutation({
    mutationFn: async ({ id, is_active }: { id: string; is_active: boolean }) => {
      const { error } = await supabase.from('city_whitelist').update({ is_active }).eq('id', id);
      if (error) throw error;
    },
    onSuccess: () => qc.invalidateQueries({ queryKey: key }),
    onError,
  });

  const remove = useMutation({
    mutationFn: async (id: string) => {
      const { error } = await supabase.from('city_whitelist').delete().eq('id', id);
      if (error) throw error;
    },
    onSuccess: () => { toast.success('Cidade removida'); qc.invalidateQueries({ queryKey: key }); },
    onError,
  });

  return { list, add, toggle, remove };
}
