import { useState } from 'react';
import { CalendarClock } from 'lucide-react';
import { Button } from '@/components/ui/button';
import { Card, CardContent, CardDescription, CardHeader, CardTitle } from '@/components/ui/card';
import { Input } from '@/components/ui/input';
import { Label } from '@/components/ui/label';
import { Select, SelectContent, SelectItem, SelectTrigger, SelectValue } from '@/components/ui/select';
import { Textarea } from '@/components/ui/textarea';
import { ENTITIES } from '@/lib/reports/reportEngine';
import { useAgendarRelatorioRecorrente } from '@/hooks/useRelatoriosAgendados';
import { FORMATOS_RELATORIO, LIMITES, RECORRENCIAS_PRONTAS } from '@/hooks/relatoriosAgendadosRegras';

const ROTULO_FORMATO: Record<(typeof FORMATOS_RELATORIO)[number], string> = { pdf: 'PDF', xlsx: 'Excel (xlsx)', csv: 'CSV' };
const PERSONALIZADA = 'personalizada';

export function AgendarRelatorioCard() {
  const agendar = useAgendarRelatorioRecorrente();
  const [nome, setNome] = useState('');
  const [tipo, setTipo] = useState('companies');
  const [recorrencia, setRecorrencia] = useState(RECORRENCIAS_PRONTAS[0].valor);
  const [cronLivre, setCronLivre] = useState('');
  const [formato, setFormato] = useState('pdf');
  const [destinatarios, setDestinatarios] = useState('');

  const personalizada = recorrencia === PERSONALIZADA;

  const enviar = () => {
    agendar.mutate(
      { nome, tipo, cron: personalizada ? cronLivre : recorrencia, destinatarios, formato },
      { onSuccess: () => { setNome(''); setDestinatarios(''); setCronLivre(''); } },
    );
  };

  return (
    <Card>
      <CardHeader>
        <CardTitle className="flex items-center gap-2 text-base">
          <CalendarClock className="h-4 w-4" aria-hidden /> Agendar relatório recorrente
        </CardTitle>
        <CardDescription>
          Registra o agendamento com a recorrência escolhida. A primeira execução fica marcada para 24 horas após o
          cadastro. Hoje não há rotina de envio ligada a estes agendamentos: o relatório só é guardado.
        </CardDescription>
      </CardHeader>
      <CardContent className="space-y-4">
        <div className="grid gap-4 sm:grid-cols-2">
          <div className="space-y-1.5">
            <Label htmlFor="ag-nome">Nome</Label>
            <Input id="ag-nome" value={nome} maxLength={LIMITES.nome} onChange={(e) => setNome(e.target.value)} />
          </div>
          <div className="space-y-1.5">
            <Label>Dados do relatório</Label>
            <Select value={tipo} onValueChange={setTipo}>
              <SelectTrigger aria-label="Tipo do relatório"><SelectValue /></SelectTrigger>
              <SelectContent>
                {Object.values(ENTITIES).map((e) => <SelectItem key={e.key} value={e.key}>{e.label}</SelectItem>)}
              </SelectContent>
            </Select>
          </div>
          <div className="space-y-1.5">
            <Label>Recorrência</Label>
            <Select value={recorrencia} onValueChange={setRecorrencia}>
              <SelectTrigger aria-label="Recorrência"><SelectValue /></SelectTrigger>
              <SelectContent>
                {RECORRENCIAS_PRONTAS.map((r) => <SelectItem key={r.valor} value={r.valor}>{r.rotulo}</SelectItem>)}
                <SelectItem value={PERSONALIZADA}>Personalizada (cron)</SelectItem>
              </SelectContent>
            </Select>
          </div>
          <div className="space-y-1.5">
            <Label>Formato</Label>
            <Select value={formato} onValueChange={setFormato}>
              <SelectTrigger aria-label="Formato do arquivo"><SelectValue /></SelectTrigger>
              <SelectContent>
                {FORMATOS_RELATORIO.map((f) => <SelectItem key={f} value={f}>{ROTULO_FORMATO[f]}</SelectItem>)}
              </SelectContent>
            </Select>
          </div>
        </div>
        {personalizada && (
          <div className="space-y-1.5">
            <Label htmlFor="ag-cron">Expressão cron (minuto hora dia mês dia-da-semana)</Label>
            <Input id="ag-cron" value={cronLivre} placeholder="0 9 * * 1-5" onChange={(e) => setCronLivre(e.target.value)} />
          </div>
        )}
        <div className="space-y-1.5">
          <Label htmlFor="ag-dest">Destinatários (e-mails separados por vírgula, até {LIMITES.destinatarios})</Label>
          <Textarea id="ag-dest" rows={2} value={destinatarios} onChange={(e) => setDestinatarios(e.target.value)} />
        </div>
        <Button onClick={enviar} disabled={agendar.isPending}>
          {agendar.isPending ? 'Agendando...' : 'Agendar relatório'}
        </Button>
      </CardContent>
    </Card>
  );
}
