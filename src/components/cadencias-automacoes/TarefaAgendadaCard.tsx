import { useState } from 'react';
import { Card, CardContent, CardDescription, CardHeader, CardTitle } from '@/components/ui/card';
import { Button } from '@/components/ui/button';
import { Input } from '@/components/ui/input';
import { Label } from '@/components/ui/label';
import { Textarea } from '@/components/ui/textarea';
import { useAuth } from '@/hooks/useAuth';
import {
  useAgendarTarefaAutomatica,
  useNomesEmpresas,
  useTarefasAgendadas,
} from '@/hooks/useCadenciasAutomacoes';
import { LIMITES_EVENTO, LIMITES_TAREFA, TIPOS_TAREFA_SUGERIDOS } from '@/hooks/cadenciasAutomacoesRegras';
import { SeletorEmpresa } from './SeletorEmpresa';

function formatarDataHora(iso: string | null): string {
  return iso ? new Date(iso).toLocaleString('pt-BR') : '—';
}

export function TarefaAgendadaCard() {
  const { user } = useAuth();
  const [empresaId, setEmpresaId] = useState('');
  const [tipo, setTipo] = useState('');
  const [quando, setQuando] = useState('');
  const [payload, setPayload] = useState('');
  const agendar = useAgendarTarefaAutomatica();
  const tarefas = useTarefasAgendadas();
  const nomes = useNomesEmpresas((tarefas.data ?? []).flatMap((t) => (t.company_id ? [t.company_id] : [])));

  const enviar = () => {
    agendar.mutate(
      { empresaId, tipo, quando, payload, userId: user?.id },
      {
        onSuccess: () => {
          setTipo('');
          setQuando('');
          setPayload('');
        },
      },
    );
  };

  return (
    <Card>
      <CardHeader>
        <CardTitle className="text-base">Agendar tarefa automática</CardTitle>
        <CardDescription>Cria uma tarefa de sistema agendada para uma empresa da sua carteira.</CardDescription>
      </CardHeader>
      <CardContent className="space-y-4">
        <SeletorEmpresa id="tar-empresa" value={empresaId} onChange={setEmpresaId} disabled={agendar.isPending} />
        <div className="space-y-2">
          <Label htmlFor="tar-tipo">Tipo da tarefa</Label>
          <Input
            id="tar-tipo"
            list="tar-tipos-sugeridos"
            value={tipo}
            maxLength={LIMITES_TAREFA.tipoMax}
            onChange={(e) => setTipo(e.target.value)}
            placeholder="follow_up"
            disabled={agendar.isPending}
          />
          <datalist id="tar-tipos-sugeridos">
            {TIPOS_TAREFA_SUGERIDOS.map((t) => <option key={t.value} value={t.value}>{t.label}</option>)}
          </datalist>
        </div>
        <div className="space-y-2">
          <Label htmlFor="tar-quando">Data e hora</Label>
          <Input
            id="tar-quando"
            type="datetime-local"
            value={quando}
            onChange={(e) => setQuando(e.target.value)}
            disabled={agendar.isPending}
          />
        </div>
        <div className="space-y-2">
          <Label htmlFor="tar-payload">Dados extras em JSON (opcional)</Label>
          <Textarea
            id="tar-payload"
            rows={2}
            value={payload}
            maxLength={LIMITES_EVENTO.payloadMax}
            onChange={(e) => setPayload(e.target.value)}
            placeholder='{"observacao": "ligar de manhã"}'
            disabled={agendar.isPending}
          />
        </div>
        <Button onClick={enviar} disabled={agendar.isPending || !empresaId || !tipo.trim() || !quando}>
          {agendar.isPending ? 'Agendando...' : 'Agendar tarefa'}
        </Button>

        <div className="border-t pt-3">
          <p className="mb-2 text-sm font-medium">Próximas tarefas agendadas</p>
          {tarefas.isLoading && <p className="text-sm text-muted-foreground">Carregando...</p>}
          {tarefas.isError && <p className="text-sm text-destructive">Não foi possível carregar as tarefas.</p>}
          {tarefas.data && tarefas.data.length === 0 && (
            <p className="text-sm text-muted-foreground">Nenhuma tarefa agendada.</p>
          )}
          <ul className="space-y-1 text-sm">
            {(tarefas.data ?? []).map((t) => (
              <li key={t.id} className="flex justify-between gap-2">
                <span>
                  {t.title}
                  <span className="text-muted-foreground"> · {(t.company_id && nomes.data?.[t.company_id]) || 'Empresa'}</span>
                </span>
                <span className="shrink-0 text-xs text-muted-foreground">{formatarDataHora(t.data_agendada)}</span>
              </li>
            ))}
          </ul>
        </div>
      </CardContent>
    </Card>
  );
}
