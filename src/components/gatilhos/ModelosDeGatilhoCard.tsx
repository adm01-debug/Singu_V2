/**
 * Gerência dos modelos de mensagem por gatilho (`trigger_templates`).
 *
 * Fecha um laço que já existia pela metade: `suggest_triggers_for_contact` devolve, para cada
 * gatilho sugerido, o id do modelo ATIVO de maior taxa de sucesso daquele gatilho. Com a
 * tabela vazia, essa coluna vinha sempre nula e a sugestão não tinha texto para oferecer.
 * O cartão marca, em cada gatilho, qual modelo a sugestão escolheria.
 */
import { useState } from 'react';
import { Card, CardContent, CardDescription, CardHeader, CardTitle } from '@/components/ui/card';
import { Badge } from '@/components/ui/badge';
import { Button } from '@/components/ui/button';
import { Switch } from '@/components/ui/switch';
import { Skeleton } from '@/components/ui/skeleton';
import { FileText, Pencil, Plus, Star, Trash2 } from 'lucide-react';
import { toast } from 'sonner';
import { mensagemDeErroRelacionamento } from '@/hooks/useInteligenciaRelacionamento';
import { useCatalogoDeGatilhos } from '@/hooks/useGatilhosMedidos';
import {
  useAlternarModeloDeGatilho,
  useAtualizarModeloDeGatilho,
  useCriarModeloDeGatilho,
  useModelosDeGatilho,
  useRemoverModeloDeGatilho,
} from '@/hooks/useModelosDeGatilho';
import {
  ROTULO_TIPO_MODELO,
  TIPOS_MODELO_GATILHO,
  modeloQueASugestaoEscolhe,
  nomeDoGatilho,
  type EntradaDeModelo,
  type ModeloDeGatilho,
  type PerfilDiscModelo,
  type TipoModeloGatilho,
} from '@/types/gatilhos';
import { FormularioDeModelo } from './FormularioDeModelo';

function paraEntrada(m: ModeloDeGatilho): Partial<EntradaDeModelo> {
  const tipo = (TIPOS_MODELO_GATILHO as readonly string[]).includes(m.template_type)
    ? (m.template_type as TipoModeloGatilho)
    : 'message';
  return {
    trigger_type_id: m.trigger_type_id ?? '',
    template_type: tipo,
    title: m.title,
    content: m.content,
    trigger_application: m.trigger_application ?? '',
    best_for: (m.best_for ?? []).filter((p): p is PerfilDiscModelo =>
      p === 'D' || p === 'I' || p === 'S' || p === 'C',
    ),
    combine_with: m.combine_with ?? [],
    success_rate: m.success_rate ?? 0,
    is_active: m.is_active ?? true,
  };
}

export function ModelosDeGatilhoCard() {
  const [editando, setEditando] = useState<string | null>(null);
  const [criando, setCriando] = useState(false);

  const catalogo = useCatalogoDeGatilhos();
  const modelos = useModelosDeGatilho();
  const criar = useCriarModeloDeGatilho();
  const atualizar = useAtualizarModeloDeGatilho();
  const alternar = useAlternarModeloDeGatilho();
  const remover = useRemoverModeloDeGatilho();

  const lista = modelos.data ?? [];
  const gatilhos = catalogo.data ?? [];

  const aoCriar = (entrada: EntradaDeModelo): void => {
    criar.mutate(entrada, {
      onSuccess: () => {
        toast.success('Modelo criado.');
        setCriando(false);
      },
      onError: (erro) => toast.error(mensagemDeErroRelacionamento(erro)),
    });
  };

  const aoAtualizar = (id: string, entrada: EntradaDeModelo): void => {
    atualizar.mutate(
      { id, entrada },
      {
        onSuccess: () => {
          toast.success('Modelo salvo.');
          setEditando(null);
        },
        onError: (erro) => toast.error(mensagemDeErroRelacionamento(erro)),
      },
    );
  };

  if (modelos.isLoading || catalogo.isLoading) return <Skeleton className="h-64 w-full" />;

  return (
    <Card>
      <CardHeader className="pb-3">
        <CardTitle className="text-sm flex items-center gap-2">
          <FileText className="h-4 w-4 text-primary" />
          Modelos de mensagem por gatilho
        </CardTitle>
        <CardDescription className="text-xs">
          Todos no time leem estes modelos; cada um altera e apaga só os seus. A sugestão de
          gatilho de cada contato aponta para o modelo ativo de maior taxa.
        </CardDescription>
      </CardHeader>
      <CardContent className="space-y-4">
        {modelos.isError ? (
          <p className="text-xs text-muted-foreground">
            {mensagemDeErroRelacionamento(modelos.error)}
          </p>
        ) : null}

        {criando ? (
          <FormularioDeModelo
            catalogo={gatilhos}
            salvando={criar.isPending}
            onSalvar={aoCriar}
            onCancelar={() => setCriando(false)}
          />
        ) : (
          <Button type="button" size="sm" variant="outline" onClick={() => setCriando(true)}>
            <Plus className="h-3.5 w-3.5 mr-1.5" />
            Novo modelo
          </Button>
        )}

        {lista.length === 0 && !criando ? (
          <p className="text-xs text-muted-foreground">
            Nenhum modelo cadastrado. Enquanto estiver assim, a sugestão de gatilho não traz
            texto pronto — ela indica o gatilho, sem o modelo.
          </p>
        ) : null}

        <div className="space-y-3">
          {gatilhos
            .map((g) => ({ gatilho: g, modelos: lista.filter((m) => m.trigger_type_id === g.id) }))
            .filter((grupo) => grupo.modelos.length > 0)
            .map(({ gatilho, modelos: doGatilho }) => {
              const escolhido = modeloQueASugestaoEscolhe(doGatilho, gatilho.id);
              return (
                <div key={gatilho.id} className="space-y-2">
                  <p className="text-xs font-semibold">{nomeDoGatilho(gatilho)}</p>
                  {doGatilho.map((m) =>
                    editando === m.id ? (
                      <FormularioDeModelo
                        key={m.id}
                        catalogo={gatilhos}
                        inicial={paraEntrada(m)}
                        salvando={atualizar.isPending}
                        onSalvar={(entrada) => aoAtualizar(m.id, entrada)}
                        onCancelar={() => setEditando(null)}
                      />
                    ) : (
                      <div
                        key={m.id}
                        className="rounded-md border border-border/60 bg-muted/20 p-3 space-y-2"
                      >
                        <div className="flex items-start justify-between gap-2">
                          <div className="min-w-0 space-y-1">
                            <div className="flex flex-wrap items-center gap-1.5">
                              <p className="text-xs font-medium">{m.title}</p>
                              {escolhido?.id === m.id ? (
                                <Badge className="text-[10px] gap-1">
                                  <Star className="h-3 w-3" />
                                  a sugestão usa este
                                </Badge>
                              ) : null}
                              <Badge variant="outline" className="text-[10px]">
                                {ROTULO_TIPO_MODELO[m.template_type as TipoModeloGatilho] ??
                                  m.template_type}
                              </Badge>
                              <Badge variant="outline" className="text-[10px]">
                                taxa {Math.round(m.success_rate ?? 0)}
                              </Badge>
                              {(m.best_for ?? []).length > 0 ? (
                                <Badge variant="outline" className="text-[10px]">
                                  DISC {(m.best_for ?? []).join('/')}
                                </Badge>
                              ) : null}
                            </div>
                            <p className="text-[11px] text-muted-foreground whitespace-pre-wrap">
                              {m.content}
                            </p>
                            {m.trigger_application ? (
                              <p className="text-[10px] italic text-muted-foreground">
                                {m.trigger_application}
                              </p>
                            ) : null}
                          </div>
                          <div className="flex shrink-0 items-center gap-1">
                            <Switch
                              checked={m.is_active ?? false}
                              disabled={alternar.isPending}
                              aria-label={`Ativar modelo ${m.title}`}
                              onCheckedChange={(v) =>
                                alternar.mutate(
                                  { id: m.id, ativo: v },
                                  { onError: (e) => toast.error(mensagemDeErroRelacionamento(e)) },
                                )
                              }
                            />
                            <Button
                              type="button"
                              size="icon"
                              variant="ghost"
                              className="h-7 w-7"
                              aria-label={`Editar modelo ${m.title}`}
                              onClick={() => setEditando(m.id)}
                            >
                              <Pencil className="h-3.5 w-3.5" />
                            </Button>
                            <Button
                              type="button"
                              size="icon"
                              variant="ghost"
                              className="h-7 w-7"
                              aria-label={`Apagar modelo ${m.title}`}
                              disabled={remover.isPending}
                              onClick={() =>
                                remover.mutate(m.id, {
                                  onSuccess: () => toast.success('Modelo apagado.'),
                                  onError: (e) => toast.error(mensagemDeErroRelacionamento(e)),
                                })
                              }
                            >
                              <Trash2 className="h-3.5 w-3.5" />
                            </Button>
                          </div>
                        </div>
                      </div>
                    ),
                  )}
                </div>
              );
            })}
        </div>

        {lista.some((m) => m.trigger_type_id === null) ? (
          <p className="text-[11px] text-muted-foreground border-t pt-2">
            Há modelo sem gatilho associado. A sugestão casa por gatilho, então um modelo
            assim nunca é escolhido — edite-o e escolha o gatilho.
          </p>
        ) : null}
      </CardContent>
    </Card>
  );
}
