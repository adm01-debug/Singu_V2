import { CalendarCheck, Bell, FileText } from 'lucide-react';
import { Badge } from '@/components/ui/badge';
import { Button } from '@/components/ui/button';
import { Card, CardContent, CardHeader, CardTitle } from '@/components/ui/card';
import { useToast } from '@/hooks/use-toast';
import { mensagemDeErroRelacionamento } from '@/hooks/useInteligenciaRelacionamento';
import {
  useGerarResumoDiario,
  useResumoDeNotificacoes,
  useResumosDiarios,
} from '@/hooks/useResumoOperacional';

/**
 * As duas funções de resumo que o banco tinha e ninguém chamava, e a tabela `digest_history`,
 * que nunca teve leitor nem escritor.
 *
 * `get_notification_summary` é leitura e aparece sozinha. `generate_daily_digest` grava uma
 * linha em `digest_history`, então só roda no botão — nunca ao abrir a tela.
 *
 * Enquanto a migration 20261209160000 não for aplicada em produção, as duas respondem 42501 e
 * o cartão mostra a mensagem de "ainda não liberado no banco" em vez de números inventados.
 *
 * Não substitui o `DailySummaryWidget`, que chama `get_daily_summary` com a data e o fuso do
 * navegador: aquele mede o dia-calendário e não guarda nada. Este mede as 24 horas corridas e
 * grava a linha com destaques e alertas. As janelas são diferentes de propósito, e o cartão diz
 * isso na tela — dois números para janelas diferentes não são contradição, mas só se estiver
 * escrito qual é qual.
 */
export function ResumoOperacionalCard() {
  const { toast } = useToast();
  const resumo = useResumoDeNotificacoes();
  const historico = useResumosDiarios(5);
  const gerar = useGerarResumoDiario();

  const ultimo = historico.data?.[0] ?? null;

  const numeros = resumo.data
    ? [
        { rotulo: 'Não lidas', valor: resumo.data.total_unread },
        { rotulo: 'Urgentes', valor: resumo.data.urgent_count },
        { rotulo: 'Follow-ups hoje', valor: resumo.data.follow_ups_today },
        { rotulo: 'Reuniões hoje', valor: resumo.data.meetings_today },
        { rotulo: 'Alertas ativos', valor: resumo.data.alerts_active },
        { rotulo: 'Lembretes atrasados', valor: resumo.data.reminders_overdue },
      ]
    : [];

  async function aoGerar() {
    try {
      await gerar.mutateAsync();
      toast({ title: 'Resumo gerado', description: 'As últimas 24 horas foram consolidadas.' });
    } catch (erro) {
      toast({
        title: 'Não foi possível gerar o resumo',
        description: mensagemDeErroRelacionamento(erro),
        variant: 'destructive',
      });
    }
  }

  return (
    <Card>
      <CardHeader className="pb-3">
        <CardTitle className="flex items-center justify-between text-sm">
          <span className="flex items-center gap-2">
            <Bell className="h-4 w-4 text-primary" /> Pendências e resumos salvos
          </span>
          <Button
            size="sm"
            variant="outline"
            className="h-7 text-[10px]"
            disabled={gerar.isPending}
            onClick={() => void aoGerar()}
          >
            <FileText className="mr-1 h-3 w-3" />
            {gerar.isPending ? 'Gerando…' : 'Gerar resumo de 24 h'}
          </Button>
        </CardTitle>
      </CardHeader>
      <CardContent className="space-y-4">
        {resumo.isLoading && <p className="text-xs text-muted-foreground">Carregando…</p>}
        {resumo.error && (
          <p className="text-xs text-destructive">{mensagemDeErroRelacionamento(resumo.error)}</p>
        )}

        {numeros.length > 0 && (
          <div className="grid grid-cols-3 gap-2">
            {numeros.map((n) => (
              <div key={n.rotulo} className="rounded-md border p-2 text-center">
                <p className="text-lg font-semibold tabular-nums">{n.valor}</p>
                <p className="text-[10px] leading-tight text-muted-foreground">{n.rotulo}</p>
              </div>
            ))}
          </div>
        )}

        {ultimo && (
          <div className="space-y-1.5 border-t pt-3">
            <p className="flex items-center gap-1.5 text-xs font-medium">
              <CalendarCheck className="h-3.5 w-3.5 text-success" /> Último resumo de 24 h
              {ultimo.created_at && (
                <span className="font-normal text-muted-foreground">
                  · {new Date(ultimo.created_at).toLocaleString('pt-BR')}
                </span>
              )}
            </p>
            <div className="flex flex-wrap gap-1.5">
              <Badge variant="secondary" className="text-[10px]">
                {ultimo.total_interactions ?? 0} interação(ões)
              </Badge>
              <Badge variant="secondary" className="text-[10px]">
                {ultimo.new_contacts ?? 0} contato(s) novo(s)
              </Badge>
              <Badge variant="secondary" className="text-[10px]">
                {ultimo.follow_ups_pending ?? 0} follow-up(s) pendente(s)
              </Badge>
            </div>
            {(ultimo.highlights ?? []).map((destaque) => (
              <p key={destaque} className="text-xs text-success">• {destaque}</p>
            ))}
            {(ultimo.alerts ?? []).map((alerta) => (
              <p key={alerta} className="text-xs text-destructive">• {alerta}</p>
            ))}
          </div>
        )}

        {!historico.isLoading && !ultimo && !historico.error && (
          <p className="text-xs text-muted-foreground">
            Nenhum resumo gerado ainda. O botão consolida as últimas 24 horas corridas e guarda
            a linha no histórico — janela diferente do resumo do dia-calendário mostrado acima no
            painel.
          </p>
        )}
        {historico.error && (
          <p className="text-xs text-destructive">{mensagemDeErroRelacionamento(historico.error)}</p>
        )}
      </CardContent>
    </Card>
  );
}
