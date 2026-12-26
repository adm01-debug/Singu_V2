import { MessageCircle, Wifi, WifiOff, Send, Inbox, Clock } from 'lucide-react';
import { Card, CardContent, CardHeader, CardTitle } from '@/components/ui/card';
import { Badge } from '@/components/ui/badge';
import { cn } from '@/lib/utils';
import { useWhatsAppData } from '@/hooks/useWhatsAppData';
import { format, formatDistanceStrict } from 'date-fns';
import { ptBR } from 'date-fns/locale';

interface Props {
  contactId: string;
}

export function WhatsAppDashboard({ contactId }: Props) {
  const { instances, messages, kpis, loading, isError } = useWhatsAppData(contactId);

  if (loading) return null;
  if (isError) {
    return (
      <p role="alert" className="py-6 text-center text-sm text-destructive">
        Não foi possível carregar o WhatsApp deste contato.
      </p>
    );
  }

  const hasData = instances.length > 0 || messages.length > 0 || kpis;
  if (!hasData) { return null; }

  return (
    <div className="space-y-4 animate-in fade-in duration-500">
      {/* Instances */}
      {instances.length > 0 && (
        <Card>
          <CardHeader className="pb-3">
            <CardTitle className="flex items-center gap-2 text-sm">
              <MessageCircle className="h-4 w-4 text-success" />
              Instâncias WhatsApp ({instances.length})
            </CardTitle>
          </CardHeader>
          <CardContent className="space-y-2">
            {instances.map(inst => (
              <div key={inst.id} className="flex items-center justify-between rounded-lg border p-2.5 text-sm">
                <div className="flex items-center gap-2">
                  {inst.status === 'connected' ? (
                    <Wifi className="h-4 w-4 text-success" />
                  ) : (
                    <WifiOff className="h-4 w-4 text-destructive" />
                  )}
                  <div>
                    <p className="font-medium text-foreground">{inst.instance_name}</p>
                    {inst.phone_number && (
                      <p className="text-xs text-muted-foreground">{inst.phone_number}</p>
                    )}
                  </div>
                </div>
                <Badge
                  variant={inst.status === 'connected' ? 'default' : 'secondary'}
                  className="text-xs capitalize"
                >
                  {inst.status === 'connected' ? 'Conectado' : inst.status}
                </Badge>
              </div>
            ))}
          </CardContent>
        </Card>
      )}

      {/* KPIs */}
      {kpis && (
        <Card>
          <CardHeader className="pb-3">
            <CardTitle className="flex items-center gap-2 text-sm">
              <MessageCircle className="h-4 w-4 text-primary" />
              KPIs WhatsApp
            </CardTitle>
          </CardHeader>
          <CardContent>
            <div className="grid grid-cols-2 gap-3">
              <div className="rounded-lg border p-2.5 text-center">
                <Send className="h-4 w-4 mx-auto text-primary mb-1" />
                <p className="text-xs text-muted-foreground">Enviadas</p>
                <p className="text-lg font-bold text-foreground">{kpis.enviadas}</p>
              </div>
              <div className="rounded-lg border p-2.5 text-center">
                <Inbox className="h-4 w-4 mx-auto text-info mb-1" />
                <p className="text-xs text-muted-foreground">Recebidas</p>
                <p className="text-lg font-bold text-foreground">{kpis.recebidas}</p>
              </div>
            </div>

            {kpis.tempoRespostaSegundos != null && (
              <div className="mt-4 flex items-center gap-2">
                <Clock className="h-3.5 w-3.5 text-muted-foreground" />
                <span className="text-xs text-muted-foreground">Tempo de resposta (mediana):</span>
                <span className="text-xs font-medium text-foreground">
                  {formatDistanceStrict(0, kpis.tempoRespostaSegundos * 1000, { locale: ptBR })}
                </span>
              </div>
            )}
          </CardContent>
        </Card>
      )}

      {/* Recent Messages */}
      {messages.length > 0 && (
        <Card>
          <CardHeader className="pb-3">
            <CardTitle className="flex items-center gap-2 text-sm">
              <MessageCircle className="h-4 w-4 text-muted-foreground" />
              Mensagens Recentes ({messages.length})
            </CardTitle>
          </CardHeader>
          <CardContent>
            <div className="space-y-1.5 max-h-72 overflow-y-auto">
              {messages.map(msg => (
                <div
                  key={msg.id}
                  className={cn(
                    'rounded-lg p-2.5 text-sm max-w-[85%]',
                    msg.from_me
                      ? 'ml-auto bg-primary/10 border border-primary/20'
                      : 'bg-muted border'
                  )}
                >
                  <div className="flex items-center justify-between gap-2 mb-0.5">
                    <span className="text-xs font-medium text-foreground">
                      {msg.from_me ? 'Você' : 'Contato'}
                    </span>
                    <span className="text-xs text-muted-foreground">
                      {format(new Date(msg.timestamp), 'dd/MM/yy HH:mm')}
                    </span>
                  </div>
                  {msg.content && (
                    <p className="text-xs text-foreground whitespace-pre-wrap">{msg.content}</p>
                  )}
                  {msg.message_type && msg.message_type !== 'text' && (
                    <Badge variant="secondary" className="text-xs mt-1 capitalize">
                      {msg.message_type}
                    </Badge>
                  )}
                </div>
              ))}
            </div>
          </CardContent>
        </Card>
      )}
    </div>
  );
}
