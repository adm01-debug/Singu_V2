import type { Json } from '@/integrations/supabase/types';
import { BRAZILIAN_STATES } from '@/lib/brazilianStates';

/** Mesma lista do CHECK contacts_signo_valido. */
export const SIGNOS = [
  'Áries', 'Touro', 'Gêmeos', 'Câncer', 'Leão', 'Virgem',
  'Libra', 'Escorpião', 'Sagitário', 'Capricórnio', 'Aquário', 'Peixes',
] as const;

export const OPCOES_UF = BRAZILIAN_STATES.map(({ uf }) => ({ valor: uf as string, rotulo: uf as string }));

/** Select do Radix nao aceita valor vazio. */
export const NAO_INFORMADO = 'nao_informado';

export interface Pet {
  nome: string;
  especie: string;
}

/** contacts.pets e jsonb livre no banco: so a forma [{nome, especie}] e exibida. */
export function lerPets(valor: Json | null | undefined): Pet[] {
  if (!Array.isArray(valor)) return [];
  return valor.flatMap((item) => {
    if (typeof item === 'string') return item.trim() ? [{ nome: item.trim(), especie: '' }] : [];
    if (!item || typeof item !== 'object' || Array.isArray(item)) return [];
    const nome = typeof item.nome === 'string' ? item.nome : '';
    const especie = typeof item.especie === 'string' ? item.especie : '';
    return nome || especie ? [{ nome, especie }] : [];
  });
}

/** Lista digitada um item por linha (a virgula pode fazer parte do item). */
export function linhasParaLista(texto: string): string[] {
  return [...new Set(texto.split('\n').map((linha) => linha.trim()).filter(Boolean))];
}

export function textoOuNulo(texto: string): string | null {
  return texto.trim() || null;
}

/** Coluna `date` (AAAA-MM-DD) sem passar por Date, que mudaria o dia pelo fuso. */
export function formatarDataSemFuso(data: string): string {
  return data.slice(0, 10).split('-').reverse().join('/');
}
