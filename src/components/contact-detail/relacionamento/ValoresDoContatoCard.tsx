import { useState } from 'react';
import { Gem, Plus, Trash2 } from 'lucide-react';
import { toast } from 'sonner';
import { Badge } from '@/components/ui/badge';
import { Button } from '@/components/ui/button';
import { Card, CardContent, CardHeader, CardTitle } from '@/components/ui/card';
import { Input } from '@/components/ui/input';
import { Label } from '@/components/ui/label';
import { Select, SelectContent, SelectItem, SelectTrigger, SelectValue } from '@/components/ui/select';
import { Slider } from '@/components/ui/slider';
import { Textarea } from '@/components/ui/textarea';
import { useRemoverValor, useSalvarValor, useValoresDoContato } from '@/hooks/usePerfilRelacionamento';
import { mensagemDeErroRelacionamento } from '@/hooks/useInteligenciaRelacionamento';
import { CATEGORIAS_VALOR, ROTULO_CATEGORIA_VALOR, type CategoriaValor } from '@/types/relacionamento';

interface Props {
  contactId: string;
}

/**
 * Valores pessoais do contato, gravados em `contact_values`.
 *
 * A tabela é lida por `calculate_closing_score`, que a tela de score de fechamento já usa:
 * `CASE WHEN EXISTS (SELECT 1 FROM contact_values WHERE contact_id = ...) THEN 20 ELSE 0 END`
 * — vinte pontos pela simples existência de um valor registrado. Como nada escrevia a tabela,
 * cada contato perdia esses vinte pontos. A categoria vem do CHECK de produção, a importância
 * é 1 a 10 e a confiança 0 a 1 — faixas do próprio banco.
 */
export function ValoresDoContatoCard({ contactId }: Props) {
  const { data: valores = [], isLoading } = useValoresDoContato(contactId);
  const salvar = useSalvarValor(contactId);
  const remover = useRemoverValor(contactId);

  const [aberto, setAberto] = useState(false);
  const [nome, setNome] = useState('');
  const [categoria, setCategoria] = useState<CategoriaValor>('professional');
  const [importancia, setImportancia] = useState(7);
  const [evidencia, setEvidencia] = useState('');
  const [confianca, setConfianca] = useState(70);

  const gravar = () => {
    if (!nome.trim()) {
      toast.error('Diga qual é o valor.');
      return;
    }
    salvar.mutate(
      { nome: nome.trim(), categoria, importancia, evidencia, confianca: confianca / 100 },
      {
        onSuccess: () => {
          toast.success('Valor registrado');
          setNome('');
          setEvidencia('');
          setAberto(false);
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
            <Gem className="h-4 w-4 text-primary" /> Valores do contato
          </span>
          <Button variant="outline" size="sm" className="h-7 gap-1 text-xs" onClick={() => setAberto((v) => !v)}>
            <Plus className="h-3 w-3" /> {aberto ? 'Fechar' : 'Novo'}
          </Button>
        </CardTitle>
      </CardHeader>
      <CardContent className="space-y-3">
        <p className="text-[11px] text-muted-foreground">
          Vale 20 pontos no score de fechamento: basta um valor registrado.
        </p>

        {aberto && (
          <div className="space-y-3 rounded border bg-muted/30 p-3">
            <div className="grid gap-3 sm:grid-cols-2">
              <div className="space-y-1.5">
                <Label className="text-xs" htmlFor={`valor-nome-${contactId}`}>Qual é o valor</Label>
                <Input
                  id={`valor-nome-${contactId}`}
                  value={nome}
                  onChange={(e) => setNome(e.target.value)}
                  placeholder="Pontualidade"
                  className="h-8 text-xs"
                />
              </div>
              <div className="space-y-1.5">
                <Label className="text-xs">Categoria</Label>
                <Select value={categoria} onValueChange={(v) => setCategoria(v as CategoriaValor)}>
                  <SelectTrigger className="h-8 text-xs" aria-label="Categoria"><SelectValue /></SelectTrigger>
                  <SelectContent>
                    {CATEGORIAS_VALOR.map((c) => (
                      <SelectItem key={c} value={c} className="text-xs">{ROTULO_CATEGORIA_VALOR[c]}</SelectItem>
                    ))}
                  </SelectContent>
                </Select>
              </div>
            </div>
            <div className="space-y-1">
              <div className="flex items-center justify-between">
                <Label className="text-xs">Importância para ele (1 a 10)</Label>
                <span className="text-xs font-semibold">{importancia}</span>
              </div>
              <Slider value={[importancia]} min={1} max={10} step={1} aria-label="Importância" onValueChange={([v]) => setImportancia(v)} />
            </div>
            <div className="space-y-1">
              <div className="flex items-center justify-between">
                <Label className="text-xs">Sua confiança nessa leitura</Label>
                <span className="text-xs font-semibold">{confianca}%</span>
              </div>
              <Slider value={[confianca]} min={0} max={100} step={5} aria-label="Confiança" onValueChange={([v]) => setConfianca(v)} />
            </div>
            <div className="space-y-1.5">
              <Label className="text-xs" htmlFor={`valor-evidencia-${contactId}`}>Em que você se baseou</Label>
              <Textarea
                id={`valor-evidencia-${contactId}`}
                value={evidencia}
                onChange={(e) => setEvidencia(e.target.value)}
                rows={2}
                className="text-xs"
                placeholder="Reclamou duas vezes de atraso de fornecedor"
              />
            </div>
            <Button size="sm" onClick={gravar} disabled={salvar.isPending}>
              {salvar.isPending ? 'Gravando…' : 'Gravar valor'}
            </Button>
          </div>
        )}

        {isLoading && <p className="text-xs text-muted-foreground">Carregando…</p>}
        {!isLoading && valores.length === 0 && (
          <p className="text-xs text-muted-foreground">Nenhum valor registrado ainda.</p>
        )}

        <ul className="space-y-1.5">
          {valores.map((v) => (
            <li key={v.id} className="flex items-start justify-between gap-2 rounded border p-2">
              <div className="min-w-0">
                <p className="text-xs font-medium">
                  {v.value_name}{' '}
                  <Badge variant="secondary" className="ml-1 text-[10px]">
                    {v.category ? ROTULO_CATEGORIA_VALOR[v.category as CategoriaValor] ?? v.category : 'sem categoria'}
                  </Badge>
                </p>
                <p className="text-[11px] text-muted-foreground">
                  Importância {v.importance ?? '—'}/10
                  {v.confidence != null ? ` · confiança ${Math.round(v.confidence * 100)}%` : ''}
                </p>
                {v.evidence && <p className="mt-0.5 text-[11px]">{v.evidence}</p>}
              </div>
              <Button
                size="icon"
                variant="ghost"
                className="h-6 w-6 shrink-0 text-destructive"
                aria-label={`Remover ${v.value_name}`}
                disabled={remover.isPending}
                onClick={() => remover.mutate(v.id)}
              >
                <Trash2 className="h-3.5 w-3.5" />
              </Button>
            </li>
          ))}
        </ul>
      </CardContent>
    </Card>
  );
}
