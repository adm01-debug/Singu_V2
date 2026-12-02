import { Building2, MessageSquare, Plus, User } from 'lucide-react';
import { Button } from '@/components/ui/button';
import {
  DropdownMenu, DropdownMenuContent, DropdownMenuItem, DropdownMenuLabel,
  DropdownMenuSeparator, DropdownMenuTrigger,
} from '@/components/ui/dropdown-menu';
import { Tooltip, TooltipContent, TooltipTrigger } from '@/components/ui/tooltip';
import { cn } from '@/lib/utils';

/**
 * UX-013: criação rápida no cabeçalho do menu lateral.
 *
 * Só despacha os eventos que o QuickAddButton já escuta
 * (src/components/quick-add/QuickAddButton.tsx:61) — quem monta e envia os
 * formulários continua sendo ele, sem segunda cópia de ContactForm/CompanyForm/
 * InteractionForm. O TooltipProvider vem do SidebarProvider
 * (src/components/ui/sidebar/sidebar-context.tsx:109).
 */
const ITENS = [
  { evento: 'quick-add-contact', rotulo: 'Novo contato', icone: User },
  { evento: 'quick-add-company', rotulo: 'Nova empresa', icone: Building2 },
  { evento: 'quick-add-interaction', rotulo: 'Nova interação', icone: MessageSquare },
] as const;

export function QuickAddMenuTrigger({ collapsed = false }: { collapsed?: boolean }) {
  return (
    <DropdownMenu>
      <Tooltip>
        <TooltipTrigger asChild>
          <DropdownMenuTrigger asChild>
            <Button
              variant="ghost"
              size="icon"
              aria-label="Criação rápida"
              className={cn('shrink-0 text-muted-foreground hover:text-foreground', collapsed ? 'h-8 w-8' : 'h-7 w-7')}
            >
              <Plus className="h-4 w-4" />
            </Button>
          </DropdownMenuTrigger>
        </TooltipTrigger>
        <TooltipContent side="right">Criação rápida (⌘N)</TooltipContent>
      </Tooltip>
      <DropdownMenuContent align="start" className="w-48">
        <DropdownMenuLabel>Criar</DropdownMenuLabel>
        <DropdownMenuSeparator />
        {ITENS.map(({ evento, rotulo, icone: Icone }) => (
          <DropdownMenuItem
            key={evento}
            onSelect={() => window.dispatchEvent(new CustomEvent(evento))}
          >
            <Icone className="mr-2 h-4 w-4" />
            {rotulo}
          </DropdownMenuItem>
        ))}
      </DropdownMenuContent>
    </DropdownMenu>
  );
}
