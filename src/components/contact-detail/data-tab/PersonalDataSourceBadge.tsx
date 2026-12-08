import { DATA_SOURCE_LABELS } from '@/hooks/useContactPersonalData';

export function SourceBadge({ source, date }: { source: string; date: string | null }) {
  return (
    <span className="text-[10px] text-muted-foreground">
      {DATA_SOURCE_LABELS[source] ?? source}
      {date ? ` · ${date.split('-').reverse().join('/')}` : ''}
    </span>
  );
}