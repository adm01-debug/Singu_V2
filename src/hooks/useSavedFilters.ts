import { logger } from "@/lib/logger";

export interface SavedFilter {
  id: string;
  name: string;
  type: 'contacts' | 'companies' | 'interactions';
  filters: Record<string, unknown>;
  createdAt: string;
  updatedAt: string;
  isDefault?: boolean;
  usageCount: number;
}

export const SAVED_FILTERS_KEY = 'relateiq_saved_filters';
export type SavedFilterType = SavedFilter['type'];

function storeKey(userId?: string | null): string {
  return userId ? `${SAVED_FILTERS_KEY}-${userId}` : SAVED_FILTERS_KEY;
}

function readAll(userId?: string | null): SavedFilter[] {
  try {
    const stored = localStorage.getItem(storeKey(userId));
    const parsed = stored ? JSON.parse(stored) : [];
    return Array.isArray(parsed) ? (parsed as SavedFilter[]) : [];
  } catch {
    return [];
  }
}

/**
 * Presets de um tipo (contacts/companies/...). Lê a chave por usuário quando
 * informada e cai na chave global, que é onde `saveCurrentFilter` grava.
 */
export function listSavedFilters(type: SavedFilterType, userId?: string | null): SavedFilter[] {
  const byType = (list: SavedFilter[]) => list.filter((filter) => filter.type === type);
  const scoped = byType(readAll(userId));
  if (scoped.length > 0) return scoped;
  return userId ? byType(readAll()) : scoped;
}

export function saveCurrentFilter(name: string, filterConfig: Record<string, unknown>, type: SavedFilterType = 'contacts', userId?: string | null) {
  try {
    const all = readAll(userId);
    const novo: SavedFilter = {
      id: crypto.randomUUID(),
      name,
      type,
      filters: filterConfig,
      createdAt: new Date().toISOString(),
      updatedAt: new Date().toISOString(),
      isDefault: false,
      usageCount: 0,
    };
    localStorage.setItem(storeKey(userId), JSON.stringify([...all, novo]));
    return novo;
  } catch (error) {
    logger.error('Failed to save filter preset:', { error: error instanceof Error ? error.message : 'unknown' });
    return null;
  }
}
