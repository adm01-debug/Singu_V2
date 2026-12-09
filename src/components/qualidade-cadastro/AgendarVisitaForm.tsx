import { useState } from 'react';
import { CalendarClock, Loader2 } from 'lucide-react';
import { Input } from '@/components/ui/input';
import { Label } from '@/components/ui/label';
import { Button } from '@/components/ui/button';
import { Textarea } from '@/components/ui/textarea';
import { Select, SelectContent, SelectItem, SelectTrigger, SelectValue } from '@/components/ui/select';
import { useAuth } from '@/hooks/useAuth';
import { useAgendarVisita } from '@/hooks/useQualidadeCadastro';
import {
  DURACAO_VISITA_MAX,
  DURACAO_VISITA_MIN,
  DURACAO_VISITA_PADRAO,
  TIPOS_VISITA,
} from '@/hooks/qualidadeCadastro.regras';

interface Props {
  empresaId: string;
}

const ROTULOS: Record<(typeof TIPOS_VISITA)[number], string> = {
  commercial: 'Comercial',
  prospecção: 'Prospecção',
  relacionamento: 'Relacionamento',
  demonstração: 'Demonstração',
  entrega: 'Entrega',
};

export function AgendarVisitaForm({ empresaId }: Props) {
  const { user } = useAuth();
  const agendar = useAgendarVisita();
  const [dataHora, setDataHora] = useState('');
  const [tipo, setTipo] = useState<string>('commercial');
  const [duracao, setDuracao] = useState(String(DURACAO_VISITA_PADRAO));
  const [observacoes, setObservacoes] = useState('');

  const enviar = (e: React.FormEvent) => {
    e.preventDefault();
    agendar.mutate(
      { empresaId, usuarioId: user?.id, dataHoraLocal: dataHora, tipo, duracaoMinutos: duracao, observacoes },
      {
        onSuccess: () => {
          setDataHora('');
          setObservacoes('');
        },
      },
    );
  };

  return (
    <form onSubmit={enviar} className="space-y-3">
      <h3 className="flex items-center gap-2 text-sm font-semibold">
        <CalendarClock className="h-4 w-4" /> Agendar visita
      </h3>
      <div className="grid gap-3 sm:grid-cols-3">
        <div className="space-y-1">
          <Label htmlFor="vis-data">Data e hora</Label>
          <Input
            id="vis-data"
            type="datetime-local"
            value={dataHora}
            disabled={agendar.isPending}
            onChange={(e) => setDataHora(e.target.value)}
          />
        </div>
        <div className="space-y-1">
          <Label htmlFor="vis-tipo">Tipo</Label>
          <Select value={tipo} onValueChange={setTipo} disabled={agendar.isPending}>
            <SelectTrigger id="vis-tipo">
              <SelectValue />
            </SelectTrigger>
            <SelectContent>
              {TIPOS_VISITA.map((t) => (
                <SelectItem key={t} value={t}>
                  {ROTULOS[t]}
                </SelectItem>
              ))}
            </SelectContent>
          </Select>
        </div>
        <div className="space-y-1">
          <Label htmlFor="vis-dur">Duração (min)</Label>
          <Input
            id="vis-dur"
            type="number"
            min={DURACAO_VISITA_MIN}
            max={DURACAO_VISITA_MAX}
            value={duracao}
            disabled={agendar.isPending}
            onChange={(e) => setDuracao(e.target.value)}
          />
        </div>
      </div>
      <div className="space-y-1">
        <Label htmlFor="vis-obs">Observações (opcional)</Label>
        <Textarea id="vis-obs" rows={2} value={observacoes} disabled={agendar.isPending} onChange={(e) => setObservacoes(e.target.value)} />
      </div>
      <Button type="submit" disabled={agendar.isPending || !dataHora}>
        {agendar.isPending && <Loader2 className="mr-2 h-4 w-4 animate-spin" />}
        Agendar visita
      </Button>
    </form>
  );
}
