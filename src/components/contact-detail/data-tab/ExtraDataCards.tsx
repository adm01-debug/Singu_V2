import { Database, ExternalLink, Calendar } from 'lucide-react';
import { Card, CardContent, CardHeader, CardTitle } from '@/components/ui/card';
import { Badge } from '@/components/ui/badge';
import type { Contact } from '@/hooks/useContactDetail';

interface Props {
  contact: Contact;
}

export function ExtraDataCard({ contact }: Props) {
  const extraData = (contact as Record<string, unknown>).extra_data;

  if (!extraData || (typeof extraData === 'object' && Object.keys(extraData as object).length === 0)) {
    return null;
  }

  const entries = Object.entries(extraData as Record<string, unknown>).filter(
    ([, v]) => v !== null && v !== undefined && v !== ''
  );

  if (entries.length === 0) return null;

  return (
    <Card>
      <CardHeader className="pb-2">
        <CardTitle className="flex items-center gap-2 text-sm">
          <Database className="h-4 w-4 text-primary" />
          Dados Extras
          <Badge variant="outline" className="ml-auto text-[10px]">
            {entries.length} campos
          </Badge>
        </CardTitle>
      </CardHeader>
      <CardContent>
        <div className="space-y-1.5 max-h-[200px] overflow-y-auto">
          {entries.map(([key, value]) => (
            <div key={key} className="flex items-start gap-2 text-xs">
              <span className="text-muted-foreground font-medium shrink-0 min-w-[80px]">
                {key.replace(/_/g, ' ')}
              </span>
              <span className="text-foreground break-all">
                {typeof value === 'object' ? JSON.stringify(value) : String(value)}
              </span>
            </div>
          ))}
        </div>
      </CardContent>
    </Card>
  );
}

export function ContactOwnerCard({ contact }: Props) {
  const raw = contact as Record<string, unknown>;
  const ownerId = raw.assigned_by_id as number | null;
  const ownerName = (raw.assigned_by_name as string | null) ?? null;
  const legacyCreatedAt = raw.bitrix_created_at as string | null;

  if (!ownerId && !legacyCreatedAt) return null;

  return (
    <Card>
      <CardHeader className="pb-2">
        <CardTitle className="flex items-center gap-2 text-sm">
          <UserCheck className="h-4 w-4 text-primary" />
          Responsável
        </CardTitle>
      </CardHeader>
      <CardContent className="space-y-2">
        <div className="flex items-center justify-between text-xs">
          <span className="text-muted-foreground">Responsável pelo contato</span>
          {ownerName
            ? <span className="text-foreground font-medium">{ownerName}</span>
            : ownerId
              ? <span className="text-muted-foreground">Não identificado</span>
              : <Badge variant="secondary">Sem responsável</Badge>}
        </div>
        {legacyCreatedAt && (
          <div className="flex items-center justify-between text-xs">
            <span className="text-muted-foreground flex items-center gap-1">
              <Calendar className="h-3 w-3" />
              Data de origem do cadastro
            </span>
            <span className="text-foreground tabular-nums">
              {new Date(legacyCreatedAt).toLocaleDateString('pt-BR')}
            </span>
          </div>
        )}
      </CardContent>
    </Card>
  );
}
