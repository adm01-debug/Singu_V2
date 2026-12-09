import { useState } from 'react';
import { format } from 'date-fns';
import { ptBR } from 'date-fns/locale';
import { MessageSquarePlus, PieChart, RefreshCw, Route, ThumbsDown, ThumbsUp } from 'lucide-react';
import { Badge } from '@/components/ui/badge';
import { Button } from '@/components/ui/button';
import { Card, CardContent, CardHeader, CardTitle } from '@/components/ui/card';
import { Input } from '@/components/ui/input';
import { Label } from '@/components/ui/label';
import { Skeleton } from '@/components/ui/skeleton';
import { Table, TableBody, TableCell, TableHead, TableHeader, TableRow } from '@/components/ui/table';
import { Textarea } from '@/components/ui/textarea';
import {
  useDesempenhoActions, useDesfechos, useEstagiosDoNegocio, useParticipacaoPorCategoria, usePerguntasDoNegocio,
} from '@/hooks/useDesempenhoVendas';
import {
  CATEGORIA_LABEL, ESTAGIO_LABEL, descreverErroDesempenho, diasNoEstagio, validarPergunta,
} from '@/lib/vendas/xp';

const quando = (iso: string) => format(new Date(iso), 'dd/MM/yy HH:mm', { locale: ptBR });
const dia = (iso: string) => format(new Date(`${iso}T12:00:00`), 'dd/MM/yy', { locale: ptBR });
const curto = (id: string | null) => (id ? id.slice(0, 8) : '—');

export function NegocioHistoricoPanel() {
  const estagios = useEstagiosDoNegocio();
  const desfechos = useDesfechos();
  const perguntas = usePerguntasDoNegocio();
  const categorias = useParticipacaoPorCategoria();
  const { registrarPergunta, responderPergunta, recalcularCategorias } = useDesempenhoActions();

  const [saleId, setSaleId] = useState('');
  const [pergunta, setPergunta] = useState('');
  const [tocado, setTocado] = useState(false);
  const [respostas, setRespostas] = useState<Record<string, string>>({});

  const erroPergunta = tocado ? validarPergunta(pergunta) : null;
  const agora = new Date();
  const hoje = format(agora, 'yyyy-MM-dd');

  const enviarPergunta = () => {
    setTocado(true);
    if (!saleId.trim() || validarPergunta(pergunta)) return;
    registrarPergunta.mutate({ saleId: saleId.trim(), pergunta }, {
      onSuccess: () => { setPergunta(''); setTocado(false); },
    });
  };

  const erroGeral = [estagios.error, desfechos.error, perguntas.error, categorias.error].find(Boolean);

  return (
    <div className="space-y-4">
      {erroGeral && (
        <Card>
          <CardContent className="p-4">
            <p className="text-sm text-destructive" data-testid="negocio-erro">{descreverErroDesempenho(erroGeral)}</p>
          </CardContent>
        </Card>
      )}

      <Card>
        <CardHeader className="pb-2">
          <CardTitle className="flex items-center gap-2 text-base"><Route className="h-4 w-4" /> Trilha de estágio</CardTitle>
        </CardHeader>
        <CardContent>
          {estagios.isLoading ? (
            <Skeleton className="h-24 w-full" />
          ) : (estagios.data ?? []).length === 0 ? (
            <p className="text-sm text-muted-foreground" data-testid="estagios-vazio">
              Nenhum movimento de estágio registrado. A trilha passa a ser gravada a cada mudança de status da venda.
            </p>
          ) : (
            <Table>
              <TableHeader>
                <TableRow>
                  <TableHead>Venda</TableHead><TableHead>Estágio</TableHead>
                  <TableHead>Entrou</TableHead><TableHead>Saiu</TableHead><TableHead className="text-right">Dias</TableHead>
                </TableRow>
              </TableHeader>
              <TableBody>
                {(estagios.data ?? []).map((l) => (
                  <TableRow key={l.id} data-testid="estagio-linha">
                    <TableCell className="font-mono text-xs">{curto(l.saleId)}</TableCell>
                    <TableCell className="text-xs">{ESTAGIO_LABEL[l.estagio] ?? l.estagio}</TableCell>
                    <TableCell className="whitespace-nowrap text-xs">{quando(l.entrouEm)}</TableCell>
                    <TableCell className="whitespace-nowrap text-xs">
                      {l.saiuEm ? quando(l.saiuEm) : <Badge variant="secondary">em curso</Badge>}
                    </TableCell>
                    <TableCell className="text-right text-xs">{diasNoEstagio(l, agora)}</TableCell>
                  </TableRow>
                ))}
              </TableBody>
            </Table>
          )}
        </CardContent>
      </Card>

      <Card>
        <CardHeader className="pb-2"><CardTitle className="text-base">Desfechos</CardTitle></CardHeader>
        <CardContent>
          {desfechos.isLoading ? (
            <Skeleton className="h-24 w-full" />
          ) : (desfechos.data ?? []).length === 0 ? (
            <p className="text-sm text-muted-foreground" data-testid="desfechos-vazio">
              Nenhuma venda fechada ainda. Ao mudar o status para concluída ou cancelada, o desfecho é gravado com o motivo.
            </p>
          ) : (
            <Table>
              <TableHeader>
                <TableRow>
                  <TableHead>Venda</TableHead><TableHead>Desfecho</TableHead>
                  <TableHead>Motivo</TableHead><TableHead>Observação</TableHead><TableHead>Quando</TableHead>
                </TableRow>
              </TableHeader>
              <TableBody>
                {(desfechos.data ?? []).map((l) => (
                  <TableRow key={l.id} data-testid="desfecho-linha">
                    <TableCell className="font-mono text-xs">{curto(l.saleId)}</TableCell>
                    <TableCell className="text-xs">
                      {l.desfecho === 'won'
                        ? <Badge variant="secondary" className="gap-1"><ThumbsUp className="h-3 w-3" /> Ganhou</Badge>
                        : <Badge variant="outline" className="gap-1"><ThumbsDown className="h-3 w-3" /> Perdeu</Badge>}
                    </TableCell>
                    <TableCell className="text-xs">{l.motivo}</TableCell>
                    <TableCell className="text-xs">{l.notas ?? '—'}</TableCell>
                    <TableCell className="whitespace-nowrap text-xs">{quando(l.em)}</TableCell>
                  </TableRow>
                ))}
              </TableBody>
            </Table>
          )}
        </CardContent>
      </Card>

      <Card>
        <CardHeader className="pb-2">
          <CardTitle className="flex items-center gap-2 text-base"><MessageSquarePlus className="h-4 w-4" /> Perguntas sobre o negócio</CardTitle>
        </CardHeader>
        <CardContent className="space-y-3">
          <div className="grid gap-2 sm:grid-cols-[220px_1fr]">
            <div className="space-y-1">
              <Label htmlFor="pergunta-venda" className="text-xs">Id da venda</Label>
              <Input
                id="pergunta-venda" data-testid="pergunta-venda" value={saleId}
                placeholder="cole o id da venda" onChange={(e) => setSaleId(e.target.value)}
              />
            </div>
            <div className="space-y-1">
              <Label htmlFor="pergunta-texto" className="text-xs">Pergunta</Label>
              <Textarea
                id="pergunta-texto" data-testid="pergunta-texto" rows={2} value={pergunta}
                onChange={(e) => setPergunta(e.target.value)}
              />
            </div>
          </div>
          {erroPergunta && <p className="text-sm text-destructive" data-testid="erro-pergunta">{erroPergunta}</p>}
          <Button size="sm" data-testid="enviar-pergunta" disabled={registrarPergunta.isPending} onClick={enviarPergunta}>
            Registrar pergunta
          </Button>

          {(perguntas.data ?? []).length === 0 ? (
            <p className="text-sm text-muted-foreground" data-testid="perguntas-vazio">Nenhuma pergunta registrada.</p>
          ) : (
            <div className="space-y-3">
              {(perguntas.data ?? []).map((p) => (
                <div key={p.id} className="rounded-md border p-3" data-testid="pergunta-linha">
                  <p className="text-xs text-muted-foreground">
                    venda {curto(p.dealId)} · {quando(p.em)}
                  </p>
                  <p className="mt-1 text-sm font-medium">{p.pergunta}</p>
                  {p.resposta ? (
                    <p className="mt-1 text-sm text-muted-foreground">{p.resposta}</p>
                  ) : (
                    <div className="mt-2 flex gap-2">
                      <Input
                        data-testid={`resposta-${p.id}`}
                        placeholder="escreva a resposta"
                        value={respostas[p.id] ?? ''}
                        onChange={(e) => setRespostas((r) => ({ ...r, [p.id]: e.target.value }))}
                      />
                      <Button
                        size="sm" variant="outline" data-testid={`salvar-resposta-${p.id}`}
                        disabled={responderPergunta.isPending}
                        onClick={() => responderPergunta.mutate({ id: p.id, resposta: respostas[p.id] ?? '' })}
                      >
                        Responder
                      </Button>
                    </div>
                  )}
                </div>
              ))}
            </div>
          )}
        </CardContent>
      </Card>

      <Card>
        <CardHeader className="flex flex-row items-center justify-between pb-2">
          <CardTitle className="flex items-center gap-2 text-base"><PieChart className="h-4 w-4" /> Participação por categoria</CardTitle>
          <Button
            size="sm" variant="outline" data-testid="recalcular-categorias"
            disabled={recalcularCategorias.isPending}
            onClick={() => recalcularCategorias.mutate(hoje)}
          >
            <RefreshCw className="mr-2 h-4 w-4" /> Recalcular hoje
          </Button>
        </CardHeader>
        <CardContent>
          {categorias.isLoading ? (
            <Skeleton className="h-24 w-full" />
          ) : (categorias.data ?? []).length === 0 ? (
            <p className="text-sm text-muted-foreground" data-testid="categorias-vazio">
              Sem participação calculada. O recálculo roda todo dia às 03:22 e também pelo botão acima.
            </p>
          ) : (
            <Table>
              <TableHeader>
                <TableRow><TableHead>Dia</TableHead><TableHead>Categoria</TableHead><TableHead className="text-right">Participação</TableHead></TableRow>
              </TableHeader>
              <TableBody>
                {(categorias.data ?? []).map((l) => (
                  <TableRow key={`${l.dia}-${l.categoria}`} data-testid="categoria-linha">
                    <TableCell className="whitespace-nowrap text-xs">{dia(l.dia)}</TableCell>
                    <TableCell className="text-xs">{CATEGORIA_LABEL[l.categoria] ?? l.categoria}</TableCell>
                    <TableCell className="text-right text-xs">{l.percentual.toFixed(2)}%</TableCell>
                  </TableRow>
                ))}
              </TableBody>
            </Table>
          )}
        </CardContent>
      </Card>
    </div>
  );
}
