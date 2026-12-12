import { useState } from 'react';
import { MessageSquare, Save } from 'lucide-react';
import { toast } from 'sonner';
import { Badge } from '@/components/ui/badge';
import { Button } from '@/components/ui/button';
import { Card, CardContent, CardHeader, CardTitle } from '@/components/ui/card';
import { Label } from '@/components/ui/label';
import { Select, SelectContent, SelectItem, SelectTrigger, SelectValue } from '@/components/ui/select';
import { Slider } from '@/components/ui/slider';
import { Switch } from '@/components/ui/switch';
import { ListaDeTextos } from '@/components/contact-detail/relacionamento/ListaDeTextos';
import { useEstiloComunicacao, useSalvarEstiloComunicacao } from '@/hooks/usePerfilRelacionamento';
import { mensagemDeErroRelacionamento } from '@/hooks/useInteligenciaRelacionamento';
import {
  ESTILOS_DECISAO,
  PREFERENCIAS_DETALHE,
  RITMOS,
  ROTULO_DECISAO,
  ROTULO_DETALHE,
  ROTULO_RITMO,
  ROTULO_TOM,
  TONS,
  type EstiloDecisao,
  type PreferenciaDetalhe,
  type Ritmo,
  type Tom,
} from '@/types/relacionamento';

interface Props {
  contactId: string;
}

/**
 * Estilo de comunicação do contato, gravado em `contact_communication_style`.
 *
 * `generate_rapport_suggestions` lê exatamente estas colunas para montar as dicas de
 * espelhamento, e `vw_rapport_points` — que o cartão "Pontos de Rapport" já exibe — lê as
 * mesmas. A tabela estava vazia porque nada a escrevia: o cartão de rapport mostrava "Sem
 * dados" para todos os contatos. Os rótulos dizem quais escolhas geram dica, porque os
 * valores neutros gravam e o motor, de propósito, não comenta.
 */
export function EstiloComunicacaoCard({ contactId }: Props) {
  const { data: vigente, isLoading } = useEstiloComunicacao(contactId);
  const salvar = useSalvarEstiloComunicacao(contactId);

  const [ritmo, setRitmo] = useState<Ritmo>('moderate');
  const [tom, setTom] = useState<Tom>('neutral');
  const [detalhe, setDetalhe] = useState<PreferenciaDetalhe>('medium');
  const [decisao, setDecisao] = useState<EstiloDecisao>('analytical');
  const [prefereDados, setPrefereDados] = useState(false);
  const [prefereHistorias, setPrefereHistorias] = useState(false);
  const [prefereVisual, setPrefereVisual] = useState(false);
  const [palavras, setPalavras] = useState<string[]>([]);
  const [expressoes, setExpressoes] = useState<string[]>([]);
  const [engaja, setEngaja] = useState<string[]>([]);
  const [desengaja, setDesengaja] = useState<string[]>([]);
  const [confianca, setConfianca] = useState(60);

  const gravar = () => {
    salvar.mutate(
      {
        ritmo, tom, detalhe, decisao,
        prefereDados, prefereHistorias, prefereVisual,
        palavrasFrequentes: palavras,
        expressoesFavoritas: expressoes,
        gatilhosDeEngajamento: engaja,
        gatilhosDeDesengajamento: desengaja,
        confianca,
      },
      {
        onSuccess: () => toast.success('Estilo de comunicação gravado'),
        onError: (erro) => toast.error(mensagemDeErroRelacionamento(erro)),
      },
    );
  };

  return (
    <Card>
      <CardHeader className="pb-3">
        <CardTitle className="flex items-center justify-between text-sm">
          <span className="flex items-center gap-2">
            <MessageSquare className="h-4 w-4 text-info" /> Estilo de comunicação
          </span>
          {vigente && <Badge variant="outline" className="text-[10px]">Registrado</Badge>}
        </CardTitle>
      </CardHeader>
      <CardContent className="space-y-4">
        <p className="text-[11px] text-muted-foreground">
          Alimenta as dicas de espelhamento do cartão de rapport. Os assuntos de desengajamento
          viram a lista "evitar" nas sugestões.
        </p>

        <div className="grid gap-3 sm:grid-cols-2">
          <div className="space-y-1.5">
            <Label className="text-xs">Ritmo da fala</Label>
            <Select value={ritmo} onValueChange={(v) => setRitmo(v as Ritmo)}>
              <SelectTrigger className="h-8 text-xs" aria-label="Ritmo da fala"><SelectValue /></SelectTrigger>
              <SelectContent>
                {RITMOS.map((r) => <SelectItem key={r} value={r} className="text-xs">{ROTULO_RITMO[r]}</SelectItem>)}
              </SelectContent>
            </Select>
          </div>
          <div className="space-y-1.5">
            <Label className="text-xs">Tom</Label>
            <Select value={tom} onValueChange={(v) => setTom(v as Tom)}>
              <SelectTrigger className="h-8 text-xs" aria-label="Tom"><SelectValue /></SelectTrigger>
              <SelectContent>
                {TONS.map((t) => <SelectItem key={t} value={t} className="text-xs">{ROTULO_TOM[t]}</SelectItem>)}
              </SelectContent>
            </Select>
          </div>
          <div className="space-y-1.5">
            <Label className="text-xs">Quanto detalhe quer</Label>
            <Select value={detalhe} onValueChange={(v) => setDetalhe(v as PreferenciaDetalhe)}>
              <SelectTrigger className="h-8 text-xs" aria-label="Quanto detalhe quer"><SelectValue /></SelectTrigger>
              <SelectContent>
                {PREFERENCIAS_DETALHE.map((d) => <SelectItem key={d} value={d} className="text-xs">{ROTULO_DETALHE[d]}</SelectItem>)}
              </SelectContent>
            </Select>
          </div>
          <div className="space-y-1.5">
            <Label className="text-xs">Como decide</Label>
            <Select value={decisao} onValueChange={(v) => setDecisao(v as EstiloDecisao)}>
              <SelectTrigger className="h-8 text-xs" aria-label="Como decide"><SelectValue /></SelectTrigger>
              <SelectContent>
                {ESTILOS_DECISAO.map((d) => <SelectItem key={d} value={d} className="text-xs">{ROTULO_DECISAO[d]}</SelectItem>)}
              </SelectContent>
            </Select>
          </div>
        </div>

        <div className="space-y-2 rounded border p-2">
          <div className="flex items-center justify-between">
            <Label className="text-xs" htmlFor={`dados-${contactId}`}>Convence com dados e números</Label>
            <Switch id={`dados-${contactId}`} checked={prefereDados} onCheckedChange={setPrefereDados} />
          </div>
          <div className="flex items-center justify-between">
            <Label className="text-xs" htmlFor={`historias-${contactId}`}>Convence com histórias e cases</Label>
            <Switch id={`historias-${contactId}`} checked={prefereHistorias} onCheckedChange={setPrefereHistorias} />
          </div>
          <div className="flex items-center justify-between">
            <Label className="text-xs" htmlFor={`visual-${contactId}`}>Prefere material visual</Label>
            <Switch id={`visual-${contactId}`} checked={prefereVisual} onCheckedChange={setPrefereVisual} />
          </div>
        </div>

        <ListaDeTextos rotulo="Palavras que ele usa muito" itens={palavras} onMudar={setPalavras} exemplo="prazo" />
        <ListaDeTextos rotulo="Expressões favoritas" itens={expressoes} onMudar={setExpressoes} exemplo="fechado!" />
        <ListaDeTextos
          rotulo="Assuntos que engajam"
          itens={engaja}
          onMudar={setEngaja}
          exemplo="resultado do time"
        />
        <ListaDeTextos
          rotulo="Assuntos que desengajam"
          descricao="Vira a lista de temas a evitar nas sugestões de rapport."
          itens={desengaja}
          onMudar={setDesengaja}
          exemplo="concorrente X"
        />

        <div className="space-y-1.5">
          <div className="flex items-center justify-between">
            <Label className="text-xs">Confiança na leitura</Label>
            <span className="text-xs font-semibold">{confianca}%</span>
          </div>
          <Slider value={[confianca]} min={0} max={100} step={5} aria-label="Confiança na leitura" onValueChange={([v]) => setConfianca(v)} />
        </div>

        <Button onClick={gravar} disabled={salvar.isPending || isLoading} size="sm" className="gap-1.5">
          <Save className="h-3.5 w-3.5" />
          {salvar.isPending ? 'Gravando…' : 'Gravar estilo'}
        </Button>
      </CardContent>
    </Card>
  );
}
