import { Card, CardContent, CardHeader, CardTitle, CardDescription } from '@/components/ui/card';
import { Switch } from '@/components/ui/switch';
import { Label } from '@/components/ui/label';
import { Skeleton } from '@/components/ui/skeleton';
import { Settings, Monitor, Globe, Shield } from 'lucide-react';
import { useAccessSecurity } from '@/hooks/useAccessSecurity';

export function SecuritySettings() {
  const { settings, isLoading, update } = useAccessSecurity();

  if (isLoading) return <Skeleton className="h-48" />;

  return (
    <Card>
      <CardHeader>
        <CardTitle className="text-sm flex items-center gap-2">
          <Settings className="h-4 w-4 text-primary" />Configurações de Segurança
        </CardTitle>
        <CardDescription className="text-xs">Ajuste o nível de proteção da sua conta</CardDescription>
      </CardHeader>
      <CardContent className="space-y-4">
        <div className="flex items-center justify-between p-3 rounded-lg bg-muted/30">
          <div className="flex items-center gap-2">
            <Globe className="h-4 w-4 text-muted-foreground" />
            <Label className="text-sm cursor-pointer">Restrição por IP</Label>
          </div>
          <Switch
            checked={settings.enable_ip_restriction}
            onCheckedChange={v => update({ enable_ip_restriction: v })}
          />
        </div>
        <div className="flex items-center justify-between p-3 rounded-lg bg-muted/30">
          <div className="flex items-center gap-2">
            <Shield className="h-4 w-4 text-muted-foreground" />
            <Label className="text-sm cursor-pointer">Geo-Blocking</Label>
          </div>
          <Switch
            checked={settings.enable_geo_blocking}
            onCheckedChange={v => update({ enable_geo_blocking: v })}
          />
        </div>
        <div className="flex items-center justify-between p-3 rounded-lg bg-muted/30">
          <div className="flex items-center gap-2">
            <Monitor className="h-4 w-4 text-muted-foreground" />
            <Label className="text-sm cursor-pointer">Notificar novo dispositivo</Label>
          </div>
          <Switch
            checked={settings.notify_new_device}
            onCheckedChange={v => update({ notify_new_device: v })}
          />
        </div>
      </CardContent>
    </Card>
  );
}
