/**
 * Os três blocos que dão porta de entrada a `notification_settings` (29 colunas, 0 linhas,
 * nenhum leitor antes desta fatia).
 *
 * Eles não repetem o que a tela já tinha. A seção viva de cima grava
 * `notification_preferences` e decide o que o SINO mostra dentro do app (limiar por
 * urgência, silêncio por hora cheia). Estes blocos gravam `notification_settings` e
 * decidem o AVISO DO NAVEGADOR e os RESUMOS: quais eventos avisam, em que dias, em que
 * fuso, com minuto, e a que hora sai o resumo. Cada título diz isso na tela, para ninguém
 * procurar o mesmo botão em dois lugares.
 */
import { Card, CardContent, CardDescription, CardHeader, CardTitle } from '@/components/ui/card';
import { Switch } from '@/components/ui/switch';
import { Label } from '@/components/ui/label';
import { Input } from '@/components/ui/input';
import { Badge } from '@/components/ui/badge';
import {
  Select,
  SelectContent,
  SelectItem,
  SelectTrigger,
  SelectValue,
} from '@/components/ui/select';
import { BellRing, CalendarClock, Clock } from 'lucide-react';
import {
  CANAIS_NOTIFICACAO,
  DESCRICAO_CANAL,
  DESCRICAO_EVENTO,
  DIAS_DA_SEMANA,
  EVENTOS_NOTIFICACAO,
  FUSOS,
  type ConfiguracoesDeNotificacao,
} from '@/types/notificacoesDetalhadas';
import type { RemendoConfiguracoes } from '@/hooks/useConfiguracoesDeNotificacao';

interface Props {
  configuracoes: ConfiguracoesDeNotificacao;
  salvando: boolean;
  onSalvar: (remendo: RemendoConfiguracoes) => void;
}

export function EventosQueAvisamCard({ configuracoes, salvando, onSalvar }: Props) {
  return (
    <Card>
      <CardHeader className="pb-3">
        <CardTitle className="text-sm flex items-center gap-2">
          <BellRing className="h-4 w-4 text-primary" />
          Quais eventos avisam no navegador
        </CardTitle>
        <CardDescription className="text-xs">
          Vale para o aviso do navegador e para os resumos. O sino dentro do app segue os
          limiares por urgência das seções acima.
        </CardDescription>
      </CardHeader>
      <CardContent className="space-y-2">
        {EVENTOS_NOTIFICACAO.map((evento) => {
          const { rotulo, produtor } = DESCRICAO_EVENTO[evento];
          return (
            <div
              key={evento}
              className="flex items-start justify-between gap-3 px-3 py-2 rounded-md border border-border"
            >
              <div className="min-w-0 space-y-0.5">
                <div className="flex items-center gap-2">
                  <Label htmlFor={evento} className="text-sm cursor-pointer">
                    {rotulo}
                  </Label>
                  {produtor === null ? (
                    <Badge variant="outline" className="text-[10px]">
                      sem produtor ainda
                    </Badge>
                  ) : null}
                </div>
                <p className="text-[11px] text-muted-foreground">
                  {produtor ?? 'Nada dispara este evento hoje; a escolha fica guardada.'}
                </p>
              </div>
              <Switch
                id={evento}
                checked={configuracoes[evento]}
                disabled={salvando}
                onCheckedChange={(v) => onSalvar({ [evento]: v })}
                aria-label={rotulo}
              />
            </div>
          );
        })}
      </CardContent>
    </Card>
  );
}

export function ResumosSalvosCard({ configuracoes, salvando, onSalvar }: Props) {
  return (
    <Card>
      <CardHeader className="pb-3">
        <CardTitle className="text-sm flex items-center gap-2">
          <CalendarClock className="h-4 w-4 text-primary" />
          Resumo diário e semanal
        </CardTitle>
        <CardDescription className="text-xs">
          A hora em que o resumo deve sair. O resumo das últimas 24 horas também pode ser
          gerado na hora, pelo cartão “Pendências e resumos salvos” do painel.
        </CardDescription>
      </CardHeader>
      <CardContent className="space-y-4">
        <div className="flex items-center justify-between gap-3 px-3 py-2 rounded-md border border-border">
          <Label htmlFor="daily_digest_enabled" className="text-sm cursor-pointer">
            Resumo diário
          </Label>
          <Switch
            id="daily_digest_enabled"
            checked={configuracoes.daily_digest_enabled}
            disabled={salvando}
            onCheckedChange={(v) => onSalvar({ daily_digest_enabled: v })}
            aria-label="Resumo diário"
          />
        </div>
        <div className="space-y-1.5">
          <Label htmlFor="daily_digest_time" className="text-xs">
            Hora do resumo diário
          </Label>
          <Input
            id="daily_digest_time"
            type="time"
            value={configuracoes.daily_digest_time}
            disabled={salvando || !configuracoes.daily_digest_enabled}
            onChange={(e) => onSalvar({ daily_digest_time: e.target.value })}
          />
        </div>

        <div className="flex items-center justify-between gap-3 px-3 py-2 rounded-md border border-border">
          <Label htmlFor="weekly_digest_enabled" className="text-sm cursor-pointer">
            Resumo semanal
          </Label>
          <Switch
            id="weekly_digest_enabled"
            checked={configuracoes.weekly_digest_enabled}
            disabled={salvando}
            onCheckedChange={(v) => onSalvar({ weekly_digest_enabled: v })}
            aria-label="Resumo semanal"
          />
        </div>
        <div className="grid grid-cols-2 gap-3">
          <div className="space-y-1.5">
            <Label htmlFor="weekly_digest_day" className="text-xs">
              Dia da semana
            </Label>
            <Select
              value={String(configuracoes.weekly_digest_day)}
              disabled={salvando || !configuracoes.weekly_digest_enabled}
              onValueChange={(v) => onSalvar({ weekly_digest_day: Number(v) })}
            >
              <SelectTrigger id="weekly_digest_day" aria-label="Dia do resumo semanal">
                <SelectValue />
              </SelectTrigger>
              <SelectContent>
                {DIAS_DA_SEMANA.map((d) => (
                  <SelectItem key={d.valor} value={String(d.valor)}>
                    {d.nome}
                  </SelectItem>
                ))}
              </SelectContent>
            </Select>
          </div>
          <div className="space-y-1.5">
            <Label htmlFor="weekly_digest_time" className="text-xs">
              Hora
            </Label>
            <Input
              id="weekly_digest_time"
              type="time"
              value={configuracoes.weekly_digest_time}
              disabled={salvando || !configuracoes.weekly_digest_enabled}
              onChange={(e) => onSalvar({ weekly_digest_time: e.target.value })}
            />
          </div>
        </div>
      </CardContent>
    </Card>
  );
}

export function JanelaDeEnvioCard({ configuracoes, salvando, onSalvar }: Props) {
  const alternarDia = (dia: number): void => {
    const atuais = new Set(configuracoes.work_days);
    if (atuais.has(dia)) atuais.delete(dia);
    else atuais.add(dia);
    onSalvar({ work_days: Array.from(atuais).sort((a, b) => a - b) });
  };

  return (
    <Card>
      <CardHeader className="pb-3">
        <CardTitle className="text-sm flex items-center gap-2">
          <Clock className="h-4 w-4 text-primary" />
          Janela de envio e canais
        </CardTitle>
        <CardDescription className="text-xs">
          Dias, fuso e silêncio com minuto exato — usados pelo aviso do navegador. O
          silêncio por hora cheia da seção acima continua valendo para o sino do app.
        </CardDescription>
      </CardHeader>
      <CardContent className="space-y-4">
        <div className="space-y-2">
          <Label className="text-xs">Dias em que posso ser avisado</Label>
          <div className="flex flex-wrap gap-1.5">
            {DIAS_DA_SEMANA.map((d) => {
              const ativo = configuracoes.work_days.includes(d.valor);
              return (
                <button
                  key={d.valor}
                  type="button"
                  disabled={salvando}
                  aria-pressed={ativo}
                  aria-label={d.nome}
                  onClick={() => alternarDia(d.valor)}
                  className={`px-3 py-1.5 rounded-md border text-xs transition-colors ${
                    ativo ? 'border-primary bg-primary/10 font-medium' : 'border-border hover:bg-accent/40'
                  }`}
                >
                  {d.rotulo}
                </button>
              );
            })}
          </div>
          {configuracoes.work_days.length === 0 ? (
            <p className="text-[11px] text-muted-foreground">
              Sem nenhum dia marcado, o aviso do navegador não sai em dia nenhum.
            </p>
          ) : null}
        </div>

        <div className="space-y-1.5">
          <Label htmlFor="timezone" className="text-xs">
            Fuso usado para contar as horas
          </Label>
          <Select
            value={configuracoes.timezone}
            disabled={salvando}
            onValueChange={(v) => onSalvar({ timezone: v })}
          >
            <SelectTrigger id="timezone" aria-label="Fuso horário">
              <SelectValue />
            </SelectTrigger>
            <SelectContent>
              {FUSOS.map((f) => (
                <SelectItem key={f} value={f}>
                  {f.replace('America/', '').replace('_', ' ')}
                </SelectItem>
              ))}
            </SelectContent>
          </Select>
        </div>

        <div className="flex items-center justify-between gap-3 px-3 py-2 rounded-md border border-border">
          <div>
            <Label htmlFor="quiet_hours_enabled" className="text-sm cursor-pointer">
              Silêncio com minuto exato
            </Label>
            <p className="text-[11px] text-muted-foreground">
              A janela pode atravessar a meia-noite (20:00 → 08:00).
            </p>
          </div>
          <Switch
            id="quiet_hours_enabled"
            checked={configuracoes.quiet_hours_enabled}
            disabled={salvando}
            onCheckedChange={(v) => onSalvar({ quiet_hours_enabled: v })}
            aria-label="Silêncio com minuto exato"
          />
        </div>
        <div className="grid grid-cols-2 gap-3">
          <div className="space-y-1.5">
            <Label htmlFor="quiet_hours_start" className="text-xs">
              Começa
            </Label>
            <Input
              id="quiet_hours_start"
              type="time"
              value={configuracoes.quiet_hours_start}
              disabled={salvando || !configuracoes.quiet_hours_enabled}
              onChange={(e) => onSalvar({ quiet_hours_start: e.target.value })}
            />
          </div>
          <div className="space-y-1.5">
            <Label htmlFor="quiet_hours_end" className="text-xs">
              Termina
            </Label>
            <Input
              id="quiet_hours_end"
              type="time"
              value={configuracoes.quiet_hours_end}
              disabled={salvando || !configuracoes.quiet_hours_enabled}
              onChange={(e) => onSalvar({ quiet_hours_end: e.target.value })}
            />
          </div>
        </div>

        <div className="space-y-2 border-t pt-3">
          <Label className="text-xs">Canais</Label>
          {CANAIS_NOTIFICACAO.map((canal) => {
            const { rotulo, remetente } = DESCRICAO_CANAL[canal];
            return (
              <div
                key={canal}
                className="flex items-start justify-between gap-3 px-3 py-2 rounded-md border border-border"
              >
                <div className="min-w-0">
                  <Label htmlFor={canal} className="text-sm cursor-pointer">
                    {rotulo}
                  </Label>
                  <p className="text-[11px] text-muted-foreground">
                    {remetente ?? 'Sem remetente de saída no sistema; a escolha fica guardada.'}
                  </p>
                </div>
                <Switch
                  id={canal}
                  checked={configuracoes[canal]}
                  disabled={salvando}
                  onCheckedChange={(v) => onSalvar({ [canal]: v })}
                  aria-label={rotulo}
                />
              </div>
            );
          })}
        </div>
      </CardContent>
    </Card>
  );
}
