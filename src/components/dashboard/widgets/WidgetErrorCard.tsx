import { AlertTriangle, RefreshCw } from 'lucide-react';
import { Card, CardContent, CardHeader, CardTitle } from '@/components/ui/card';
import { Button } from '@/components/ui/button';

interface WidgetErrorCardProps {
  title: string;
  onRetry?: () => void;
}

/**
 * A1-005: um widget que falha precisa aparecer como falha. Antes ele sumia
 * (`return null`) e o usuário não distinguia "sem dados" de "quebrou".
 */
export function WidgetErrorCard({ title, onRetry }: WidgetErrorCardProps) {
  return (
    <Card className="border-destructive/20 bg-destructive/5">
      <CardHeader className="pb-2">
        <CardTitle className="text-sm font-medium text-muted-foreground">{title}</CardTitle>
      </CardHeader>
      <CardContent className="flex items-center justify-between gap-3">
        <p className="flex items-center gap-2 text-sm text-muted-foreground">
          <AlertTriangle className="w-4 h-4 text-destructive" aria-hidden="true" />
          Não foi possível carregar agora.
        </p>
        {onRetry && (
          <Button variant="ghost" size="sm" onClick={onRetry} className="gap-1.5">
            <RefreshCw className="w-3.5 h-3.5" aria-hidden="true" />
            Tentar novamente
          </Button>
        )}
      </CardContent>
    </Card>
  );
}
