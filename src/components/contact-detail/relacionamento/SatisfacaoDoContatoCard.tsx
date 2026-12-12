import { useState } from 'react';
import { Save, Smile } from 'lucide-react';
import { toast } from 'sonner';
import { Badge } from '@/components/ui/badge';
import { Button } from '@/components/ui/button';
import { Card, CardContent, CardHeader, CardTitle } from '@/components/ui/card';
import { Label } from '@/components/ui/label';
import { Select, SelectContent, SelectItem, SelectTrigger, SelectValue } from '@/components/ui/select';
import { Slider } from '@/components/ui/slider';
import { Textarea } from '@/components/ui/textarea';
import { ListaDeTextos } from '@/components/contact-detail/relacionamento/ListaDeTextos';
import { useNotasSatisfacao, useSalvarNotaSatisfacao } from '@/hooks/usePerfilRelacionamento';
import { mensagemDeErroRelacionamento } from '@/hooks/useInteligenciaRelacionamento';
import {
  CANAIS_PESQUISA,
  ROTULO_CATEGORIA_NPS,
  TIPOS_PESQUISA,
  categoriaNps,
} from '@/types/relacionamento';

interface Props {
  contactId: string;
  companyId?: string | null;
}

/**
 * Registro de satisfação do contato, gravado em `satisfaction_scores`.
 *
 * Duas coisas dependem desta tabela e estavam paradas por ela estar vazia:
 * `vw_satisfaction_trend`, que o cartão de satisfação já exibe, e o componente de satisfação
 * do `calculate_client_health_score` — que, sem nota registrada, usa 50 fixo e representa 30%
 * do health score. Ou seja: sem esta tela, quase um terço do health score era um palpite.
 *
 * A categoria do NPS é derivada aqui (9–10 promotor, 7–8 neutro, 0–6 detrator) porque nenhum
 * trigger do banco deriva, e é a coluna que a view usa para classificar.
 */
export function SatisfacaoDoContatoCard({ contactId, companyId }: Props) {
  const { data: notas = [], isLoading } = useNotasSatisfacao(contactId);
  const salvar = useSalvarNotaSatisfacao(contactId);

  const [geral, setGeral] = useState(70);
  const [produto, setProduto] = useState(70);
  const [atendimento, setAtendimento] = useState(70);
  const [suporte, setSuporte] = useState(70);
  const [nps, setNps] = useState(8);
  const [comentario, setComentario] = useState('');
  const [sugestoes, setSugestoes] = useState<string[]>([]);
  const [tipo, setTipo] = useState<string>(TIPOS_PESQUISA[0]);
  const [canal, setCanal] = useState<string>(CANAIS_PESQUISA[0]);

  const categoria = categoriaNps(nps);
  const ultima = notas[0] ?? null;

  const gravar = () => {
    salvar.mutate(
      {
        geral, produto, atendimento, suporte, nps,
        comentario, sugestoes, tipoPesquisa: tipo, canal,
        empresaId: companyId ?? null,
      },
      {
        onSuccess: () => {
          toast.success('Satisfação registrada — o health score já considera esta nota.');
          setComentario('');
          setSugestoes([]);
        },
        onError: (erro) => toast.error(mensagemDeErroRelacionamento(erro)),
      },
    );
  };

  const faixas: Array<[string, number, (v: number) => void]> = [
    ['Satisfação geral (entra no health score)', geral, setGeral],
    ['Produto', produto, setProduto],
    ['Atendimento', atendimento, setAtendimento],
    ['Suporte', suporte, setSuporte],
  ];

  return (
    <Card>
      <CardHeader className="pb-3">
        <CardTitle className="flex items-center justify-between text-sm">
          <span className="flex items-center gap-2">
            <Smile className="h-4 w-4 text-warning" /> Satisfação do contato
          </span>
          {ultima?.overall_score != null && (
            <Badge variant="outline" className="text-[10px]">Última: {ultima.overall_score}</Badge>
          )}
        </CardTitle>
      </CardHeader>
      <CardContent className="space-y-4">
        {faixas.map(([rotulo, valor, setar]) => (
          <div key={rotulo} className="space-y-1">
            <div className="flex items-center justify-between">
              <Label className="text-xs">{rotulo}</Label>
              <span className="text-xs font-semibold">{valor}</span>
            </div>
            <Slider value={[valor]} min={0} max={100} step={1} aria-label={rotulo} onValueChange={([v]) => setar(v)} />
          </div>
        ))}

        <div className="space-y-1">
          <div className="flex items-center justify-between">
            <Label className="text-xs">NPS (0 a 10)</Label>
            <span className="text-xs font-semibold">
              {nps} {categoria ? `· ${ROTULO_CATEGORIA_NPS[categoria]}` : ''}
            </span>
          </div>
          <Slider value={[nps]} min={0} max={10} step={1} aria-label="NPS" onValueChange={([v]) => setNps(v)} />
        </div>

        <div className="grid gap-3 sm:grid-cols-2">
          <div className="space-y-1.5">
            <Label className="text-xs">Tipo de pesquisa</Label>
            <Select value={tipo} onValueChange={setTipo}>
              <SelectTrigger className="h-8 text-xs" aria-label="Tipo de pesquisa"><SelectValue /></SelectTrigger>
              <SelectContent>
                {TIPOS_PESQUISA.map((t) => <SelectItem key={t} value={t} className="text-xs">{t}</SelectItem>)}
              </SelectContent>
            </Select>
          </div>
          <div className="space-y-1.5">
            <Label className="text-xs">Canal</Label>
            <Select value={canal} onValueChange={setCanal}>
              <SelectTrigger className="h-8 text-xs" aria-label="Canal"><SelectValue /></SelectTrigger>
              <SelectContent>
                {CANAIS_PESQUISA.map((c) => <SelectItem key={c} value={c} className="text-xs">{c}</SelectItem>)}
              </SelectContent>
            </Select>
          </div>
        </div>

        <div className="space-y-1.5">
          <Label className="text-xs" htmlFor={`comentario-satisfacao-${contactId}`}>O que ele falou</Label>
          <Textarea
            id={`comentario-satisfacao-${contactId}`}
            value={comentario}
            onChange={(e) => setComentario(e.target.value)}
            rows={2}
            className="text-xs"
          />
        </div>

        <ListaDeTextos rotulo="Sugestões de melhoria" itens={sugestoes} onMudar={setSugestoes} exemplo="prazo de entrega" />

        <Button onClick={gravar} disabled={salvar.isPending || isLoading} size="sm" className="gap-1.5">
          <Save className="h-3.5 w-3.5" />
          {salvar.isPending ? 'Gravando…' : 'Registrar satisfação'}
        </Button>

        {notas.length > 0 && (
          <div className="border-t pt-2">
            <p className="mb-1 text-xs font-medium text-muted-foreground">Histórico</p>
            <ul className="space-y-1">
              {notas.slice(0, 5).map((n) => (
                <li key={n.id} className="flex items-center justify-between text-[11px]">
                  <span>
                    Geral {n.overall_score ?? '—'}
                    {n.nps_score != null ? ` · NPS ${n.nps_score}` : ''}
                    {n.nps_category ? ` (${ROTULO_CATEGORIA_NPS[n.nps_category] ?? n.nps_category})` : ''}
                  </span>
                  <span className="text-muted-foreground">
                    {n.collected_at ? new Date(n.collected_at).toLocaleDateString('pt-BR') : '—'}
                  </span>
                </li>
              ))}
            </ul>
          </div>
        )}
      </CardContent>
    </Card>
  );
}
