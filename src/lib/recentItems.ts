/**
 * PD-2.2: recentes de Empresas/Contatos compartilhados entre o command palette
 * (GlobalSearch) e o mega menu da sidebar. A chave é a mesma que o palette já
 * usava, então o histórico anterior do usuário continua valendo.
 */
export type RecentEntityType = 'contact' | 'company' | 'interaction' | 'page';

export interface RecentEntityItem {
  id: string;
  type: RecentEntityType;
  title: string;
  path: string;
  timestamp: number;
}

export const MAX_RECENT_ITEMS = 5;

export function recentItemsKey(userId?: string) {
  return `command-palette-recent-${userId ?? 'anon'}`;
}

export function getRecentItems(userId?: string): RecentEntityItem[] {
  try {
    const stored = localStorage.getItem(recentItemsKey(userId));
    return stored ? JSON.parse(stored) : [];
  } catch {
    return [];
  }
}

export function addRecentItem(userId: string | undefined, item: Omit<RecentEntityItem, 'timestamp'>) {
  const recent = getRecentItems(userId);
  const filtered = recent.filter(r => !(r.id === item.id && r.type === item.type));
  try {
    localStorage.setItem(recentItemsKey(userId), JSON.stringify([{ ...item, timestamp: Date.now() }, ...filtered].slice(0, MAX_RECENT_ITEMS)));
  } catch { /* quota/private */ }
}