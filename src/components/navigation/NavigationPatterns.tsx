import { useState, ReactNode } from 'react';
import { ChevronRight, ChevronDown } from 'lucide-react';
import { Link } from 'react-router-dom';
import { cn } from '@/lib/utils';
import { Button } from '@/components/ui/button';
import {
  DropdownMenu,
  DropdownMenuContent,
  DropdownMenuItem,
  DropdownMenuTrigger,
} from '@/components/ui/dropdown-menu';

// ============================================
// BREADCRUMBS INTELIGENTES - Pilar 5.2
// ============================================

interface BreadcrumbItem {
  label: string;
  path: string;
  icon?: ReactNode;
  siblings?: Array<{ label: string; path: string }>;
}

interface EllipsisItem {
  label: string;
  path: string;
  isEllipsis: boolean;
}

type BreadcrumbDisplayItem = BreadcrumbItem | EllipsisItem;

function isBreadcrumbItem(item: BreadcrumbDisplayItem): item is BreadcrumbItem {
  return !('isEllipsis' in item);
}

interface SmartBreadcrumbsProps {
  items: BreadcrumbItem[];
  className?: string;
  maxItems?: number;
}

export function SmartBreadcrumbs({ items, className, maxItems = 4 }: SmartBreadcrumbsProps) {
  const [isCollapsed] = useState(items.length > maxItems);
  
  const visibleItems = isCollapsed 
    ? [items[0], { label: '...', path: '', isEllipsis: true }, ...items.slice(-2)]
    : items;

  return (
    <nav 
      aria-label="Breadcrumb"
      className={cn("flex items-center gap-1 text-sm", className)}
    >
      <ol className="flex items-center gap-1">
        {visibleItems.map((item, index) => {
          const isLast = index === visibleItems.length - 1;
          const isEllipsis = 'isEllipsis' in item && item.isEllipsis;
          
          if (isEllipsis) {
            return (
              <li key="ellipsis" className="flex items-center gap-1">
                <DropdownMenu>
                  <DropdownMenuTrigger asChild>
                    <Button 
                      variant="ghost"
                      size="sm"
                      className="px-2 py-1 text-muted-foreground hover:text-foreground"
                      aria-label="Ver itens ocultos"
                    >
                      ...
                    </Button>
                  </DropdownMenuTrigger>
                  <DropdownMenuContent align="start">
                    {items.slice(1, -2).map((hiddenItem) => (
                      <DropdownMenuItem key={hiddenItem.path} asChild>
                        <Link to={hiddenItem.path}>{hiddenItem.label}</Link>
                      </DropdownMenuItem>
                    ))}
                  </DropdownMenuContent>
                </DropdownMenu>
                <ChevronRight className="w-4 h-4 text-muted-foreground/70" aria-hidden />
              </li>
            );
          }
          
          // Type guard to access BreadcrumbItem properties
          const breadcrumbItem = item as BreadcrumbItem;
          const hasSiblings = breadcrumbItem.siblings && breadcrumbItem.siblings.length > 0;
          
          return (
            <li key={item.path} className="flex items-center gap-1">
              {hasSiblings ? (
                <DropdownMenu>
                  <DropdownMenuTrigger asChild>
                    <Button 
                      variant="ghost"
                      size="sm"
                      className={cn(
                        "flex items-center gap-1.5 px-2 py-1",
                        isLast 
                          ? "text-foreground font-medium cursor-default" 
                          : "text-muted-foreground hover:text-foreground"
                      )}
                    >
                      {breadcrumbItem.icon}
                      <span>{item.label}</span>
                      <ChevronDown className="w-3 h-3 opacity-50" />
                    </Button>
                  </DropdownMenuTrigger>
                  <DropdownMenuContent align="start">
                    {breadcrumbItem.siblings?.map((sibling) => (
                      <DropdownMenuItem key={sibling.path} asChild>
                        <Link to={sibling.path}>{sibling.label}</Link>
                      </DropdownMenuItem>
                    ))}
                  </DropdownMenuContent>
                </DropdownMenu>
              ) : isLast ? (
                <span 
                  className="flex items-center gap-1.5 px-2 py-1 text-foreground font-medium"
                  aria-current="page"
                >
                  {breadcrumbItem.icon}
                  {item.label}
                </span>
              ) : (
                <Link
                  to={item.path}
                  className="flex items-center gap-1.5 px-2 py-1 text-muted-foreground hover:text-foreground hover:bg-muted rounded transition-colors"
                >
                  {breadcrumbItem.icon}
                  {item.label}
                </Link>
              )}
              {!isLast && (
                <ChevronRight className="w-4 h-4 text-muted-foreground/70" aria-hidden />
              )}
            </li>
          );
        })}
      </ol>
    </nav>
  );
}

// ============================================
// SKIP LINK - Acessibilidade
// ============================================

export function SkipToContent() {
  return (
    <a
      href="#main-content"
      className="skip-to-content"
    >
      Pular para o conteúdo principal
    </a>
  );
}
