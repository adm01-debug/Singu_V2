import { useMutation, useQuery, useQueryClient } from '@tanstack/react-query';
import { toast } from 'sonner';
import { supabase } from '@/integrations/supabase/client';
import { parseApiError } from '@/lib/errorMessages';

/** De quem é cada login (migration 20270101200000). O banco confere: só administrador com segundo fator. */
const CHAVE = ['logins-sem-ficha'];

export function useLoginsSemFicha(ativo: boolean) {
  return useQuery({
    queryKey: CHAVE,
    enabled: ativo,
    staleTime: 60_000,
    retry: false,
    queryFn: async () => {
      const { data, error } = await supabase.rpc('equipe_logins_sem_ficha');
      if (error?.code === '42501') return { faltaSegundoFator: true, logins: [] };
      if (error) throw error;
      return { faltaSegundoFator: false, logins: data ?? [] };
    },
  });
}

/** Fichas que ainda não são de nenhum login, para quando a sugestão não serve. */
export function useFichasLivres(ativo: boolean) {
  return useQuery({
    queryKey: [...CHAVE, 'fichas'],
    enabled: ativo,
    staleTime: 60_000,
    queryFn: async () => {
      const [fichas, perfis] = await Promise.all([
        supabase.from('users').select('id, name, is_active').order('name').limit(500),
        supabase.from('profiles').select('bitrix_user_id').not('bitrix_user_id', 'is', null),
      ]);
      if (fichas.error) throw fichas.error;
      if (perfis.error) throw perfis.error;
      const usadas = new Set(perfis.data.map((p) => p.bitrix_user_id));
      return fichas.data.filter((f) => !usadas.has(f.id));
    },
  });
}

function useMudarPar<V>(fn: (v: V) => Promise<void>) {
  const qc = useQueryClient();
  return useMutation({
    mutationFn: fn,
    onError: (e) => toast.error(parseApiError(e)),
    onSettled: () => { for (const k of [CHAVE, ['rodizio-equipe']]) void qc.invalidateQueries({ queryKey: k }); },
  });
}

export function useConfirmarPar() {
  const desfazer = useMudarPar(async (perfilId: string) => {
    const { error } = await supabase.rpc('equipe_desfazer_par', { p_perfil_id: perfilId, p_motivo: 'desfeito logo depois de confirmar' });
    if (error) throw error;
    toast.success('Ligação desfeita');
  });
  return useMudarPar(async (v: { perfilId: string; fichaId: number }) => {
    const { error } = await supabase.rpc('equipe_confirmar_par', { p_perfil_id: v.perfilId, p_ficha_id: v.fichaId });
    if (error) throw error;
    toast.success('Login ligado à ficha', { description: 'Ligar não ativa a pessoa no rodízio.', action: { label: 'Desfazer', onClick: () => desfazer.mutate(v.perfilId) } });
  });
}
