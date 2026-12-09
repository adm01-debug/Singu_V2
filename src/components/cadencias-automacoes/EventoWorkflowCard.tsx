import { useState } from 'react';
import { Card, CardContent, CardDescription, CardHeader, CardTitle } from '@/components/ui/card';
import { Button } from '@/components/ui/button';
import { Input } from '@/components/ui/input';
import { Label } from '@/components/ui/label';
import { Textarea } from '@/components/ui/textarea';
import { useAuth } from '@/hooks/useAuth';
import {
  useEventosWorkflow,
  useNomesEmpresas,
  useRegistrarEventoWorkflow,
} from '@/hooks/useCadenciasAutomacoes';
import { LIMITES_EVENTO } from '@/hooks/cadenciasAutomacoesRegras';
import { SeletorEmpresa } from './SeletorEmpresa';

function formatarDataHora(iso: string | null): string {
  return iso ? new Date(iso).toLocaleString('pt-BR') : '—';
}

export function EventoWorkflowCard() {
  const { user } = useAuth();
  const [tipo, setTipo] = useState('');
  const [empresaId, setEmpresaId] = useState('');
  const [payload, setPayload] = useState('');
  const registrar = useRegistrarEventoWorkflow();
  const eventos = useEventosWorkflow();
  const nomes = useNomesEmpresas((eventos.data ?? []).flatMap((e) => (e.company_id ? [e.company_id] : [])));

  const enviar = () => {
    registrar.mutate(
      { tipo, empresaId, payload, userId: user?.id },
      {
        onSuccess: () => {
          setTipo('');
          setPayload('');
        },
      },
    );
  };

  return (
    <Card>
      <CardHeader>
        <CardTitle className="text-base">Registrar evento de workflow</CardTitle>
        <CardDescription>
          Grava o evento no histórico da empresa (origem: motor de workflow). Só empresas são aceitas como alvo.
        </CardDescription>
      </CardHeader>
      <CardContent className="space-y-4">
        <div className="space-y-2">
          <Label htmlFor="evt-tipo">Tipo do evento</Label>
          <Input
            id="evt-tipo"
            value={tipo}
            maxLength={LIMITES_EVENTO.tipoMax}
            onChange={(e) => setTipo(e.target.value)}
            placeholder="proposta_enviada"
            disabled={registrar.isPending}
          />
        </div>
        <SeletorEmpresa id="evt-empresa" value={empresaId} onChange={setEmpresaId} disabled={registrar.isPending} />
        <div className="space-y-2">
          <Label htmlFor="evt-payload">Dados extras em JSON (opcional)</Label>
          <Textarea
            id="evt-payload"
            rows={3}
            value={payload}
            maxLength={LIMITES_EVENTO.payloadMax}
            onChange={(e) => setPayload(e.target.value)}
            placeholder='{"valor": 1000}'
            disabled={registrar.isPending}
          />
        </div>
        <Button onClick={enviar} disabled={registrar.isPending || !tipo.trim() || !empresaId}>
          {registrar.isPending ? 'Registrando...' : 'Registrar evento'}
        </Button>

        <div className="border-t pt-3">
          <p className="mb-2 text-sm font-medium">Últimos eventos</p>
          {eventos.isLoading && <p className="text-sm text-muted-foreground">Carregando...</p>}
          {eventos.isError && <p className="text-sm text-destructive">Não foi possível carregar os eventos.</p>}
          {eventos.data && eventos.data.length === 0 && (
            <p className="text-sm text-muted-foreground">Nenhum evento registrado.</p>
          )}
          <ul className="space-y-1 text-sm">
            {(eventos.data ?? []).map((e) => (
              <li key={e.id} className="flex justify-between gap-2">
                <span>
                  {e.title}
                  <span className="text-muted-foreground"> · {(e.company_id && nomes.data?.[e.company_id]) || 'Empresa'}</span>
                </span>
                <span className="shrink-0 text-xs text-muted-foreground">{formatarDataHora(e.created_at)}</span>
              </li>
            ))}
          </ul>
        </div>
      </CardContent>
    </Card>
  );
}
