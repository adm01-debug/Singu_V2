/**
 * Histórico de alterações da entidade — porta de entrada de `get_entity_history` e
 * `compare_entity_versions`, que existiam sem nenhum chamador.
 *
 * O cartão diz de onde os dados vêm. Quando a função ainda aponta para a tabela duplicada e
 * vazia (antes de 20261209180000), a lista vem do log vivo por leitura direta e isso aparece
 * na tela — em vez de um "nenhum registro" que não seria verdade.
 */
import { useState } from 'react';
import { Card, CardContent, CardDescription, CardHeader, CardTitle } from '@/components/ui/card';
import { Badge } from '@/components/ui/badge';
import { Button } from '@/components/ui/button';
import { Skeleton } from '@/components/ui/skeleton';
import { History, GitCompare } from 'lucide-react';
import { format } from 'date-fns';
import { ptBR } from 'date-fns/locale';
import { toast } from 'sonner';
import { mensagemDeErroRelacionamento } from '@/hooks/useInteligenciaRelacionamento';
import { useCompararVersoes, useHistoricoDaEntidade } from '@/hooks/useHistoricoDaEntidade';
import {
  diferencasDaComparacao,
  rotuloDaAcao,
  semCamposTecnicos,
  valorResumido,
  type Comparacao,
} from '@/types/historicoEntidade';

interface Props {
  entityType: string;
  entityId: string;
}

export function HistoricoDeAlteracoesCard({ entityType, entityId }: Props) {
  const [escolhidas, setEscolhidas] = useState<string[]>([]);
  const [comparacao, setComparacao] = useState<Comparacao | null>(null);

  const historico = useHistoricoDaEntidade(entityType, entityId);
  const comparar = useCompararVersoes();

  const versoes = historico.data?.versoes ?? [];

  const alternar = (id: string): void => {
    setComparacao(null);
    setEscolhidas((atuais) => {
      if (atuais.includes(id)) return atuais.filter((v) => v !== id);
      return [...atuais, id].slice(-2);
    });
  };

  const aoComparar = (): void => {
    if (escolhidas.length !== 2) return;
    // A lista vem da mais nova para a mais antiga, e a ordem de marcar não importa: o "de"
    // tem de ser sempre a versão mais antiga, senão o de/para aparece invertido.
    const [maisAntiga, maisNova] = [...escolhidas].sort(
      (a, b) => versoes.findIndex((v) => v.log_id === b) - versoes.findIndex((v) => v.log_id === a),
    );
    comparar.mutate(
      { entityType, entityId, versao1: maisAntiga, versao2: maisNova },
      {
        onSuccess: (resultado) => setComparacao(resultado),
        onError: (erro) => toast.error(mensagemDeErroRelacionamento(erro)),
      },
    );
  };

  if (historico.isLoading) return <Skeleton className="h-56 w-full" />;

  const diferencas = comparacao ? semCamposTecnicos(diferencasDaComparacao(comparacao)) : [];

  return (
    <Card>
      <CardHeader className="pb-3">
        <CardTitle className="text-sm font-bold flex items-center gap-2">
          <History className="h-4 w-4 text-primary" />
          Histórico de alterações
        </CardTitle>
        <CardDescription className="text-xs">
          Marque duas versões para ver o que mudou de uma para a outra. Você vê as alterações
          que você mesmo fez; quem administra vê todas.
        </CardDescription>
      </CardHeader>
      <CardContent className="space-y-3">
        {historico.isError ? (
          <p className="text-xs text-muted-foreground">
            {mensagemDeErroRelacionamento(historico.error)}
          </p>
        ) : null}

        {historico.data?.viaLogDireto ? (
          <p className="text-[10px] text-muted-foreground">
            Lido direto do log do sistema: a função de histórico ainda aponta para uma tabela
            duplicada e vazia, e a correção depende de quem administra o banco.
          </p>
        ) : null}

        {versoes.length === 0 ? (
          <p className="text-xs text-muted-foreground">
            Nenhuma alteração registrada para este item.
          </p>
        ) : null}

        <div className="space-y-2">
          {versoes.map((v) => {
            const marcada = escolhidas.includes(v.log_id);
            return (
              <button
                key={v.log_id}
                type="button"
                aria-pressed={marcada}
                onClick={() => alternar(v.log_id)}
                className={`w-full rounded-md border p-2.5 text-left transition-colors ${
                  marcada ? 'border-primary bg-primary/5' : 'border-border/60 hover:bg-accent/40'
                }`}
              >
                <div className="flex items-center justify-between gap-2">
                  <Badge variant="outline" className="text-[10px]">
                    {rotuloDaAcao(v.action)}
                  </Badge>
                  <span className="text-[10px] text-muted-foreground">
                    {v.changed_at
                      ? format(new Date(v.changed_at), "dd/MM/yyyy 'às' HH:mm", { locale: ptBR })
                      : 'Data não registrada'}
                  </span>
                </div>
                <p className="mt-1 text-[10px] text-muted-foreground">
                  {v.changed_by ?? 'Processo do sistema ou outro usuário'}
                  {(v.changed_fields ?? []).length > 0
                    ? ` · ${(v.changed_fields ?? []).length} campo(s)`
                    : ''}
                </p>
              </button>
            );
          })}
        </div>

        {versoes.length > 1 ? (
          <Button
            type="button"
            size="sm"
            variant="outline"
            className="w-full"
            disabled={escolhidas.length !== 2 || comparar.isPending}
            onClick={aoComparar}
          >
            <GitCompare className="h-3.5 w-3.5 mr-1.5" />
            {comparar.isPending
              ? 'Comparando…'
              : escolhidas.length === 2
                ? 'Comparar as duas marcadas'
                : 'Marque duas versões'}
          </Button>
        ) : null}

        {comparacao ? (
          <div className="space-y-2 border-t pt-3">
            <p className="text-xs font-semibold">
              {diferencas.length === 0
                ? 'Nenhuma diferença fora dos campos técnicos.'
                : `${diferencas.length} campo(s) diferentes`}
            </p>
            {diferencas.map((d) => (
              <div key={d.campo} className="rounded-md bg-muted/30 p-2 text-[10px]">
                <p className="font-medium">{d.campo}</p>
                <p className="text-muted-foreground">
                  <span className="font-semibold">de:</span> {valorResumido(d.de)}
                </p>
                <p className="text-muted-foreground">
                  <span className="font-semibold">para:</span> {valorResumido(d.para)}
                </p>
              </div>
            ))}
          </div>
        ) : null}
      </CardContent>
    </Card>
  );
}
