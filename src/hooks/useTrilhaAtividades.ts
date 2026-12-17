import { useQuery } from '@tanstack/react-query';
import { supabase } from '@/integrations/supabase/client';
import { useAuth } from '@/hooks/useAuth';

/** Uma linha da tabela `activities` pronta para a tela. */
export interface AtividadeRegistrada {
  id: string;
  tipo: string;
  descricao: string | null;
  criada_em: string;
  autor_id: string;
  autor_nome: string | null;
  entidade: string | null;
  entidade_id: string | null;
  entidade_nome: string | null;
  motivo: string | null;
  quantidade_registros: number | null;
}

export type EscopoTrilha =
  | { tipo: 'cadastro'; entidade: 'contact' | 'company'; entidadeId: string }
  | { tipo: 'global' };

type LinhaBruta = {
  id: string;
  type: string | null;
  description: string | null;
  created_at: string;
  user_id: string;
  entity_type: string | null;
  entity_id: string | null;
  entity_name: string | null;
  reason: string | null;
  metadata: unknown;
};

function contagemDeRegistros(metadata: unknown): number | null {
  if (!metadata || typeof metadata !== 'object') return null;
  const valor = (metadata as Record<string, unknown>).record_count;
  return typeof valor === 'number' ? valor : null;
}

function paraAtividade(linha: LinhaBruta, autores: Map<string, string>): AtividadeRegistrada {
  return {
    id: linha.id,
    tipo: linha.type ?? 'desconhecido',
    descricao: linha.description,
    criada_em: linha.created_at,
    autor_id: linha.user_id,
    autor_nome: autores.get(linha.user_id) ?? null,
    entidade: linha.entity_type,
    entidade_id: linha.entity_id,
    entidade_nome: linha.entity_name,
    motivo: linha.reason,
    quantidade_registros: contagemDeRegistros(linha.metadata),
  };
}

const COLUNAS =
  'id, type, description, created_at, user_id, entity_type, entity_id, entity_name, reason, metadata';

/** Nome de quem registrou. A RLS de `profiles` entrega o próprio perfil ao vendedor e todos ao admin. */
async function nomesDosAutores(ids: readonly string[]): Promise<Map<string, string>> {
  const unicos = [...new Set(ids)];
  if (unicos.length === 0) return new Map();
  const { data } = await supabase.from('profiles').select('id, full_name, email').in('id', unicos);
  const mapa = new Map<string, string>();
  for (const perfil of data ?? []) {
    // full_name vem em branco para parte dos perfis migrados: cai no e-mail nesse caso.
    const nome = perfil.full_name?.trim() || perfil.email?.trim();
    if (nome) mapa.set(perfil.id, nome);
  }
  return mapa;
}

/**
 * Lê a trilha gravada em `activities` (criação, alteração, exclusão e acesso a cadastro).
 * A RLS limita o vendedor ao que ele mesmo registrou; o admin enxerga a trilha inteira
 * (policy `activities_select_admin`).
 */
export function useTrilhaAtividades(escopo: EscopoTrilha, limite = 50) {
  const { user } = useAuth();
  const chave = escopo.tipo === 'cadastro'
    ? ['trilha-atividades', escopo.entidade, escopo.entidadeId, limite]
    : ['trilha-atividades', 'global', limite];

  return useQuery({
    queryKey: chave,
    queryFn: async (): Promise<AtividadeRegistrada[]> => {
      let consulta = supabase
        .from('activities')
        .select(COLUNAS)
        .order('created_at', { ascending: false })
        .limit(limite);

      if (escopo.tipo === 'cadastro') {
        const coluna = escopo.entidade === 'contact' ? 'contact_id' : 'company_id';
        consulta = consulta
          .eq('entity_type', escopo.entidade)
          .or(`entity_id.eq.${escopo.entidadeId},${coluna}.eq.${escopo.entidadeId}`);
      }

      const { data, error } = await consulta;
      if (error) throw error;
      const linhas = (data ?? []) as unknown as LinhaBruta[];
      const autores = await nomesDosAutores(linhas.map((l) => l.user_id));
      return linhas.map((linha) => paraAtividade(linha, autores));
    },
    enabled: !!user && (escopo.tipo === 'global' || !!escopo.entidadeId),
    staleTime: 60_000,
  });
}
