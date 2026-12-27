import { format } from 'date-fns';
import { LayoutList } from 'lucide-react';
import type { Tables } from '@/integrations/supabase/types';

interface ReportHistorySectionProps {
  interactions: Tables<'interactions'>[];
}

export function ReportHistorySection({ interactions }: ReportHistorySectionProps) {
  if (interactions.length === 0) return null;

  return (
    <section className="mb-8">
      <h2 className="text-xl font-bold text-foreground border-b-2 border-primary pb-2 mb-4 flex items-center gap-2">
        <LayoutList className="h-5 w-5 text-primary" /> Histórico Recente
      </h2>
      <div className="space-y-3">
        {interactions.slice(0, 5).map((interaction, i) => (
          <div key={i} className="border p-3 rounded-lg">
            <div className="flex justify-between items-start mb-1">
              <span className="font-medium text-sm">{interaction.type || 'Interação'}</span>
              <span className="text-xs text-muted-foreground">
                {format(new Date(interaction.created_at ?? 0), "dd/MM/yyyy")}
              </span>
            </div>
            <p className="text-sm text-muted-foreground line-clamp-2">{interaction.content}</p>
          </div>
        ))}
      </div>
    </section>
  );
}
