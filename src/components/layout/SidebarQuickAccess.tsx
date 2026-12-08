import { useEffect, useState } from 'react';
import { useLocation, Link } from 'react-router-dom';
import { Building2, Clock, Star, UserRound } from 'lucide-react';
import {
  SidebarGroup, SidebarGroupContent, SidebarGroupLabel, SidebarMenu, SidebarMenuButton, SidebarMenuItem,
} from '@/components/ui/sidebar';
import { getRecentItems } from '@/lib/recentItems';
import { useFavoriteEntities } from '@/hooks/useFavoriteEntities';

const QUICK_ACCESS_LIMIT = 5;

interface MegaMenuEntry {
  key: string;
  title: string;
  url: string;
  icon: typeof Building2;
}

/**
 * PD-2.2: mega menu de acesso rápido do menu lateral.
 *
 * Recentes vêm do mesmo storage do command palette (src/lib/recentItems.ts)
 * — abrir um registro pela busca já o coloca aqui. Favoritos usam a tabela
 * `favorites` via useFavoriteEntities, sem segundo modelo de dados.
 */
export function SidebarQuickAccess({ userId, enabled }: { userId?: string; enabled: boolean }) {
  const location = useLocation();
  const [recentes, setRecentes] = useState<ReturnType<typeof getRecentItems>>([]);
  const ativo = enabled && Boolean(userId);
  const { favorites: empresasFavoritas } = useFavoriteEntities('company', { enabled: ativo });
  const { favorites: contatosFavoritos } = useFavoriteEntities('contact', { enabled: ativo });

  // Reler ao trocar de rota mantém a lista em dia quando o usuário abre um registro.
  useEffect(() => {
    if (!enabled) return;
    setRecentes(getRecentItems(userId).filter(r => r.type === 'company' || r.type === 'contact'));
  }, [enabled, userId, location.pathname]);

  if (!ativo) return null;

  const favoritos: MegaMenuEntry[] = [
    ...empresasFavoritas.map(f => ({ key: `company-${f.entityId}`, title: f.name, url: `/empresas/${f.entityId}`, icon: Building2 })),
    ...contatosFavoritos.map(f => ({ key: `contact-${f.entityId}`, title: f.name, url: `/contatos/${f.entityId}`, icon: UserRound })),
  ].slice(0, QUICK_ACCESS_LIMIT);

  const recentesEntries: MegaMenuEntry[] = recentes
    .slice(0, QUICK_ACCESS_LIMIT)
    .map(r => ({ key: `${r.type}-${r.id}`, title: r.title, url: r.path, icon: r.type === 'company' ? Building2 : UserRound }));

  if (favoritos.length === 0 && recentesEntries.length === 0) return null;

  const renderGroup = (label: string, Icon: typeof Clock, entries: MegaMenuEntry[]) => {
    if (entries.length === 0) return null;
    return (
      <div key={label} className="mb-1">
        <SidebarGroupLabel className="flex items-center gap-1.5 px-2 h-auto py-1 text-[10px] uppercase tracking-widest text-muted-foreground/70">
          <Icon className="h-3 w-3" aria-hidden="true" />
          {label}
        </SidebarGroupLabel>
        <SidebarMenu>
          {entries.map(entry => {
            const EntryIcon = entry.icon;
            const isActive = location.pathname === entry.url;
            return (
              <SidebarMenuItem key={entry.key}>
                <SidebarMenuButton asChild isActive={isActive} tooltip={entry.title} className="h-8 rounded-md">
                  <Link to={entry.url} aria-current={isActive ? 'page' : undefined}>
                    <EntryIcon className="h-3.5 w-3.5 shrink-0 text-muted-foreground" aria-hidden="true" />
                    <span className="text-xs truncate">{entry.title}</span>
                  </Link>
                </SidebarMenuButton>
              </SidebarMenuItem>
            );
          })}
        </SidebarMenu>
      </div>
    );
  };

  return (
    <SidebarGroup aria-label="Acesso rápido">
      <SidebarGroupLabel className="px-2 text-[10px] uppercase tracking-widest text-muted-foreground/70">
        Acesso rápido
      </SidebarGroupLabel>
      <SidebarGroupContent role="navigation" aria-label="Favoritos e recentes">
        {renderGroup('Favoritos', Star, favoritos)}
        {renderGroup('Recentes', Clock, recentesEntries)}
      </SidebarGroupContent>
    </SidebarGroup>
  );
}