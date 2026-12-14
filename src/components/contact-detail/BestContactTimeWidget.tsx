import { Clock } from 'lucide-react';
import { Card, CardContent, CardHeader, CardTitle } from '@/components/ui/card';
import { Badge } from '@/components/ui/badge';
import { Skeleton } from '@/components/ui/skeleton';
import { useBestContactTime } from '@/hooks/useBestContactTime';
import { cn } from '@/lib/utils';

interface Props {
  contactId: string;
}

const DAYS_OF_WEEK = ['Dom', 'Seg', 'Ter', 'Qua', 'Qui', 'Sex', 'Sáb'];

export function BestContactTimeWidget({ contactId }: Props) {
  const { data, isLoading, error } = useBestContactTime(contactId);

  if (isLoading) {
    return (
      <Card>
        <CardHeader className="pb-2"><Skeleton className="h-4 w-32" /></CardHeader>
        <CardContent><Skeleton className="h-16" /></CardContent>
      </Card>
    );
  }

  if (error || !data) return null;

  const dayName = data.best_day_label
    ?? (data.best_day !== undefined ? DAYS_OF_WEEK[data.best_day] : null);
  const hour = data.best_hour !== undefined ? `${String(data.best_hour).padStart(2, '0')}:00` : null;
  // success_rate chega normalizado da RPC, que devolve percentual (0-100).
  const successRate = typeof data.success_rate === 'number' ? Math.round(data.success_rate) : null;

  return (
    <Card>
      <CardHeader className="pb-2">
        <CardTitle className="flex items-center gap-2 text-sm">
          <Clock className="h-4 w-4 text-primary" />
          Melhor Momento
        </CardTitle>
      </CardHeader>
      <CardContent>
        <div className="flex items-center gap-4">
          <div className="flex items-center justify-center w-12 h-12 rounded-xl bg-primary/10">
            <Clock className="h-6 w-6 text-primary" />
          </div>
          <div className="space-y-1">
            <div className="flex items-center gap-2">
              {dayName && <Badge variant="outline" className="text-xs">{dayName}</Badge>}
              {hour && <Badge variant="outline" className="text-xs tabular-nums">{hour}</Badge>}
            </div>
            <div className="flex items-center gap-3 text-xs text-muted-foreground">
              {successRate !== null && (
                <span className={cn('font-medium',
                  successRate >= 70 ? 'text-success' : successRate >= 40 ? 'text-warning' : 'text-destructive'
                )}>
                  {successRate}% taxa de sucesso
                </span>
              )}
            </div>
            {data.recommendation && (
              <p className="text-xs text-muted-foreground">{data.recommendation}</p>
            )}
          </div>
        </div>
      </CardContent>
    </Card>
  );
}
