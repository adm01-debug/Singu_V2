import { useSocialMediaStats } from '@/hooks/useSocialMediaStats';
import { Card, CardContent, CardHeader, CardTitle } from '@/components/ui/card';
import { Skeleton } from '@/components/ui/skeleton';
import { Share2 } from 'lucide-react';

const ENTIDADE_LABELS: Record<string, string> = {
  companies: 'Empresas',
  contacts: 'Contatos',
};

export function SocialMediaCoverageCard() {
  const { data, isLoading } = useSocialMediaStats();

  if (isLoading) return <Skeleton className="h-28 rounded-lg" />;
  if (!data || data.length === 0) return null;

  return (
    <Card>
      <CardHeader className="pb-3">
        <CardTitle className="text-sm flex items-center gap-2">
          <Share2 className="h-4 w-4 text-primary" />
          Cobertura de redes sociais
        </CardTitle>
      </CardHeader>
      <CardContent className="space-y-3">
        {data.map((row) => (
          <div key={row.entidade} className="space-y-1.5">
            <div className="flex items-center justify-between text-xs">
              <span className="font-medium">{ENTIDADE_LABELS[row.entidade] ?? row.entidade}</span>
              <span className="text-muted-foreground">
                {row.pct_com_alguma_rede ?? 0}% com alguma rede ({row.total_registros})
              </span>
            </div>
            <div className="grid grid-cols-4 gap-1.5">
              <div className="rounded border p-1.5 text-center">
                <p className="text-sm font-bold">{row.com_linkedin}</p>
                <p className="text-[9px] text-muted-foreground">LinkedIn</p>
              </div>
              <div className="rounded border p-1.5 text-center">
                <p className="text-sm font-bold">{row.com_instagram}</p>
                <p className="text-[9px] text-muted-foreground">Instagram</p>
              </div>
              <div className="rounded border p-1.5 text-center">
                <p className="text-sm font-bold">{row.com_facebook}</p>
                <p className="text-[9px] text-muted-foreground">Facebook</p>
              </div>
              <div className="rounded border p-1.5 text-center">
                <p className="text-sm font-bold">{row.com_x}</p>
                <p className="text-[9px] text-muted-foreground">X</p>
              </div>
            </div>
          </div>
        ))}
      </CardContent>
    </Card>
  );
}
