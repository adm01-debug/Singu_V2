import { useEffect, useState } from 'react';
import { History, Loader2, Lock, Save, SlidersHorizontal } from 'lucide-react';
import { Alert, AlertDescription } from '@/components/ui/alert';
import { Badge } from '@/components/ui/badge';
import { Button } from '@/components/ui/button';
import { Card, CardContent, CardHeader, CardTitle } from '@/components/ui/card';
import { Input } from '@/components/ui/input';
import { Skeleton } from '@/components/ui/skeleton';
import { textoConfirmacaoTeto, tetoValido, TETO_MAX, TETO_MIN } from '@/hooks/rodizioTetos.regras';
import { useDefinirTetoRodizio, useHistoricoTetos, useRodizioTetos } from '@/hooks/useRodizioTetos';

function dataCurta(iso: string | null): string {
  if (!iso) return '—';
  const d = new Date(iso);
  return Number.isNaN(d.getTime()) ? '—' : d.toLocaleString('pt-BR', { dateStyle: 'short', timeStyle: 'short' });
}

export function TetosRodizioCard() {
  const tetos = useRodizioTetos();
  const historico = useHistoricoTetos();
  const definir = useDefinirTetoRodizio();
  const [rascunho, setRascunho] = useState<Record<string, string>>({});

  useEffect(() => {
    if (!tetos.data) return;
    setRascunho(Object.fromEntries(tetos.data.map(t => [t.chave, String(t.valor ?? '')])));
  }, [tetos.data]);

  const salvar = (chave: string, valorAtual: number | null) => {
    const novo = Number.parseInt(rascunho[chave] ?? '', 10);
    if (!tetoValido(novo)) return;
    if (novo === valorAtual) return;
    if (!window.confirm(textoConfirmacaoTeto(
      tetos.data?.find(t => t.chave === chave)?.titulo ?? chave, valorAtual, novo,
    ))) return;
    definir.mutate({ chave, valor: novo });
  };

  return (
    <Card>
      <CardHeader>
        <CardTitle className="flex items-center gap-2 text-base">
          <SlidersHorizontal className="h-4 w-4" /> Tetos do rodízio
        </CardTitle>
      </CardHeader>
      <CardContent className="space-y-4">
        <p className="text-sm text-muted-foreground">
          Os dois limites do rodízio ficam no banco e são lidos a cada execução. Alterar aqui vale para a
          próxima rodada — o histórico registra quem mudou, quando e de quanto para quanto.
        </p>

        {tetos.isLoading && (
          <div className="space-y-2">
            <Skeleton className="h-9 w-full" />
            <Skeleton className="h-9 w-full" />
          </div>
        )}

        {tetos.isError && (
          <Alert variant="destructive">
            <AlertDescription>Não foi possível ler os tetos do rodízio. Recarregue a página.</AlertDescription>
          </Alert>
        )}

        {tetos.isSuccess && (tetos.data?.length ?? 0) === 0 && (
          <Alert>
            <AlertDescription>
              Nenhum teto configurado no banco. Rode a migration dos tetos do rodízio para criá-los.
            </AlertDescription>
          </Alert>
        )}

        {tetos.isSuccess && (tetos.data ?? []).map(teto => {
          const texto = rascunho[teto.chave] ?? '';
          const numero = Number.parseInt(texto, 10);
          const invalido = texto !== '' && !tetoValido(numero);
          const semMudanca = numero === teto.valor;
          return (
            <div key={teto.chave} className="rounded-lg border p-3">
              <div className="flex flex-wrap items-center gap-2">
                <span className="text-sm font-medium">{teto.titulo}</span>
                <Badge variant="secondary">valor atual: {teto.valor ?? '—'}</Badge>
                <span className="text-xs text-muted-foreground">atualizado em {dataCurta(teto.updatedAt)}</span>
              </div>
              <p className="mt-1 text-xs text-muted-foreground">{teto.explicacao}</p>
              <div className="mt-2 flex flex-wrap items-center gap-2">
                <Input
                  type="number"
                  min={TETO_MIN}
                  max={TETO_MAX}
                  className="h-8 w-28"
                  aria-label={`Novo valor de ${teto.titulo}`}
                  value={texto}
                  onChange={e => setRascunho(prev => ({ ...prev, [teto.chave]: e.target.value }))}
                />
                <Button
                  size="sm"
                  disabled={definir.isPending || invalido || semMudanca || texto === ''}
                  onClick={() => salvar(teto.chave, teto.valor)}
                >
                  {definir.isPending ? <Loader2 className="mr-1 h-4 w-4 animate-spin" /> : <Save className="mr-1 h-4 w-4" />}
                  Salvar
                </Button>
                {invalido && (
                  <span className="text-xs text-destructive">Use um inteiro entre {TETO_MIN} e {TETO_MAX}.</span>
                )}
              </div>
            </div>
          );
        })}

        <div className="space-y-2">
          <div className="flex items-center gap-2 text-sm font-medium">
            <History className="h-4 w-4" /> Histórico de alterações
          </div>
          {historico.isLoading && <Skeleton className="h-8 w-full" />}
          {historico.isError && (
            <Alert variant="destructive">
              <AlertDescription>Não foi possível ler o histórico dos tetos.</AlertDescription>
            </Alert>
          )}
          {historico.isSuccess && (historico.data?.length ?? 0) === 0 && (
            <p className="text-xs text-muted-foreground">Nenhuma alteração registrada ainda.</p>
          )}
          {historico.isSuccess && (historico.data ?? []).map(item => (
            <p key={item.id} className="text-xs text-muted-foreground">
              {dataCurta(item.alterado_em)} — {item.alterado_por_nome ?? 'autor não identificado'} mudou{' '}
              {item.chave === 'RODIZIO_MAX_POR_EXECUCAO' ? 'teto por execução' : 'teto por closer'} de{' '}
              {item.valor_anterior ?? '—'} para <span className="font-medium text-foreground">{item.valor_novo}</span>.
            </p>
          ))}
        </div>

        <p className="flex items-center gap-1 text-xs text-muted-foreground">
          <Lock className="h-3 w-3" /> Só administrador, gestor, coordenador ou diretoria altera estes números.
          Os demais veem os valores e não conseguem gravar.
        </p>
      </CardContent>
    </Card>
  );
}