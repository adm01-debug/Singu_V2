import { useState } from 'react';
import { Archive, Heart, Plus, Repeat } from 'lucide-react';
import { toast } from 'sonner';
import { Badge } from '@/components/ui/badge';
import { Button } from '@/components/ui/button';
import { Card, CardContent, CardHeader, CardTitle } from '@/components/ui/card';
import { Input } from '@/components/ui/input';
import { Label } from '@/components/ui/label';
import { Select, SelectContent, SelectItem, SelectTrigger, SelectValue } from '@/components/ui/select';
import { Textarea } from '@/components/ui/textarea';
import { ListaDeTextos } from '@/components/contact-detail/relacionamento/ListaDeTextos';
import {
  useArquivarInteresse,
  useInteressesEmComum,
  useRegistrarMencaoDeInteresse,
  useSalvarInteresse,
} from '@/hooks/usePerfilRelacionamento';
import { mensagemDeErroRelacionamento } from '@/hooks/useInteligenciaRelacionamento';
import { ROTULO_VALOR_RAPPORT, VALORES_RAPPORT, type ValorRapport } from '@/types/relacionamento';

interface Props {
  contactId: string;
}

const CATEGORIAS_SUGERIDAS = [
  'Esporte', 'Música', 'Viagem', 'Família', 'Carro', 'Gastronomia',
  'Tecnologia', 'Leitura', 'Pet', 'Time de futebol', 'Outro',
];

const ORIGENS = ['conversa', 'whatsapp', 'rede social', 'indicação', 'observação'];

/**
 * Interesses em comum com o contato, gravados em `shared_interests`.
 *
 * Esta é a tabela que destrava duas funcionalidades de uma vez:
 * `generate_pre_contact_briefing` usa os interesses ativos como pontos de rapport do briefing
 * (sem nenhum, o briefing devolve "Pergunte sobre o dia") e `generate_rapport_suggestions`
 * usa as aberturas de conversa. Nada no sistema a escrevia.
 *
 * Arquiva em vez de apagar: o briefing antigo continua explicável.
 */
export function InteressesEmComumCard({ contactId }: Props) {
  const { data: interesses = [], isLoading } = useInteressesEmComum(contactId);
  const salvar = useSalvarInteresse(contactId);
  const arquivar = useArquivarInteresse(contactId);
  const registrarMencao = useRegistrarMencaoDeInteresse(contactId);

  const [aberto, setAberto] = useState(false);
  const [categoria, setCategoria] = useState(CATEGORIAS_SUGERIDAS[0]);
  const [nome, setNome] = useState('');
  const [detalhes, setDetalhes] = useState('');
  const [origem, setOrigem] = useState(ORIGENS[0]);
  const [valor, setValor] = useState<ValorRapport>('medium');
  const [aberturas, setAberturas] = useState<string[]>([]);

  const ativos = interesses.filter((i) => i.is_active !== false);
  const arquivados = interesses.filter((i) => i.is_active === false);

  const limpar = () => {
    setNome('');
    setDetalhes('');
    setAberturas([]);
    setValor('medium');
    setAberto(false);
  };

  const gravar = () => {
    if (!nome.trim()) {
      toast.error('Diga qual é o interesse.');
      return;
    }
    salvar.mutate(
      { categoria, nome: nome.trim(), detalhes, origem, valorRapport: valor, aberturasDeConversa: aberturas },
      {
        onSuccess: () => {
          toast.success('Interesse registrado');
          limpar();
        },
        onError: (erro) => toast.error(mensagemDeErroRelacionamento(erro)),
      },
    );
  };

  return (
    <Card>
      <CardHeader className="pb-3">
        <CardTitle className="flex items-center justify-between text-sm">
          <span className="flex items-center gap-2">
            <Heart className="h-4 w-4 text-success" /> Interesses em comum
          </span>
          <Button variant="outline" size="sm" className="h-7 gap-1 text-xs" onClick={() => setAberto((v) => !v)}>
            <Plus className="h-3 w-3" /> {aberto ? 'Fechar' : 'Novo'}
          </Button>
        </CardTitle>
      </CardHeader>
      <CardContent className="space-y-3">
        <p className="text-[11px] text-muted-foreground">
          Sem nenhum interesse ativo, o briefing pré-contato sai com a sugestão genérica de
          perguntar sobre o dia.
        </p>

        {aberto && (
          <div className="space-y-3 rounded border bg-muted/30 p-3">
            <div className="grid gap-3 sm:grid-cols-2">
              <div className="space-y-1.5">
                <Label className="text-xs">Categoria</Label>
                <Select value={categoria} onValueChange={setCategoria}>
                  <SelectTrigger className="h-8 text-xs" aria-label="Categoria"><SelectValue /></SelectTrigger>
                  <SelectContent>
                    {CATEGORIAS_SUGERIDAS.map((c) => <SelectItem key={c} value={c} className="text-xs">{c}</SelectItem>)}
                  </SelectContent>
                </Select>
              </div>
              <div className="space-y-1.5">
                <Label className="text-xs" htmlFor={`nome-interesse-${contactId}`}>Qual é</Label>
                <Input
                  id={`nome-interesse-${contactId}`}
                  value={nome}
                  onChange={(e) => setNome(e.target.value)}
                  placeholder="Corrida de rua"
                  className="h-8 text-xs"
                />
              </div>
              <div className="space-y-1.5">
                <Label className="text-xs">Como descobriu</Label>
                <Select value={origem} onValueChange={setOrigem}>
                  <SelectTrigger className="h-8 text-xs" aria-label="Como descobriu"><SelectValue /></SelectTrigger>
                  <SelectContent>
                    {ORIGENS.map((o) => <SelectItem key={o} value={o} className="text-xs">{o}</SelectItem>)}
                  </SelectContent>
                </Select>
              </div>
              <div className="space-y-1.5">
                <Label className="text-xs">Peso no rapport</Label>
                <Select value={valor} onValueChange={(v) => setValor(v as ValorRapport)}>
                  <SelectTrigger className="h-8 text-xs" aria-label="Peso no rapport"><SelectValue /></SelectTrigger>
                  <SelectContent>
                    {VALORES_RAPPORT.map((v) => <SelectItem key={v} value={v} className="text-xs">{ROTULO_VALOR_RAPPORT[v]}</SelectItem>)}
                  </SelectContent>
                </Select>
              </div>
            </div>
            <div className="space-y-1.5">
              <Label className="text-xs" htmlFor={`detalhes-interesse-${contactId}`}>Detalhe</Label>
              <Textarea
                id={`detalhes-interesse-${contactId}`}
                value={detalhes}
                onChange={(e) => setDetalhes(e.target.value)}
                rows={2}
                className="text-xs"
                placeholder="Corre meia maratona, treina de manhã"
              />
            </div>
            <ListaDeTextos
              rotulo="Aberturas de conversa"
              descricao="Entram direto nas sugestões de rapport."
              itens={aberturas}
              onMudar={setAberturas}
              exemplo="Como foi a prova de domingo?"
            />
            <Button size="sm" onClick={gravar} disabled={salvar.isPending}>
              {salvar.isPending ? 'Gravando…' : 'Gravar interesse'}
            </Button>
          </div>
        )}

        {isLoading && <p className="text-xs text-muted-foreground">Carregando…</p>}
        {!isLoading && ativos.length === 0 && (
          <p className="text-xs text-muted-foreground">Nenhum interesse registrado ainda.</p>
        )}

        <ul className="space-y-2">
          {ativos.map((i) => (
            <li key={i.id} className="rounded border p-2">
              <div className="flex items-start justify-between gap-2">
                <div className="min-w-0">
                  <p className="text-xs font-medium">{i.interest_name}</p>
                  <p className="text-[11px] text-muted-foreground">
                    {i.interest_category}
                    {i.rapport_value ? ` · peso ${ROTULO_VALOR_RAPPORT[i.rapport_value as ValorRapport] ?? i.rapport_value}` : ''}
                    {i.times_mentioned ? ` · citado ${i.times_mentioned}×` : ''}
                  </p>
                  {i.interest_details && <p className="mt-0.5 text-[11px]">{i.interest_details}</p>}
                  {i.conversation_starters && i.conversation_starters.length > 0 && (
                    <div className="mt-1 flex flex-wrap gap-1">
                      {i.conversation_starters.map((a) => (
                        <Badge key={a} variant="outline" className="text-[10px]">{a}</Badge>
                      ))}
                    </div>
                  )}
                </div>
                <div className="flex shrink-0 gap-1">
                  <Button
                    size="icon"
                    variant="ghost"
                    className="h-6 w-6"
                    aria-label={`Registrar nova menção de ${i.interest_name}`}
                    title="Ele citou de novo"
                    disabled={registrarMencao.isPending}
                    onClick={() => registrarMencao.mutate(i)}
                  >
                    <Repeat className="h-3.5 w-3.5" />
                  </Button>
                  <Button
                    size="icon"
                    variant="ghost"
                    className="h-6 w-6 text-muted-foreground"
                    aria-label={`Arquivar ${i.interest_name}`}
                    title="Arquivar"
                    disabled={arquivar.isPending}
                    onClick={() => arquivar.mutate(i.id)}
                  >
                    <Archive className="h-3.5 w-3.5" />
                  </Button>
                </div>
              </div>
            </li>
          ))}
        </ul>

        {arquivados.length > 0 && (
          <p className="text-[11px] text-muted-foreground">
            {arquivados.length} interesse(s) arquivado(s) — fora do briefing, mas preservados.
          </p>
        )}
      </CardContent>
    </Card>
  );
}
