/**
 * Relatórios salvos (`custom_reports` + `get_available_reports` + `save_custom_report`).
 *
 * O cartão não tem botão "executar" de propósito: `run_custom_report` recusa qualquer chamada
 * com usuário logado (`insufficient_privilege`) e não tem EXECUTE para `authenticated`. Quem
 * roda é service_role. O cartão mostra quantas vezes já rodou e quando, e diz que a execução
 * agendada ainda depende de publicação — em vez de oferecer um botão que sempre falha.
 */
import { useState } from 'react';
import { Card, CardContent, CardDescription, CardHeader, CardTitle } from '@/components/ui/card';
import { Alert, AlertDescription } from '@/components/ui/alert';
import { Badge } from '@/components/ui/badge';
import { Button } from '@/components/ui/button';
import { Input } from '@/components/ui/input';
import { Label } from '@/components/ui/label';
import { Switch } from '@/components/ui/switch';
import { Textarea } from '@/components/ui/textarea';
import { Skeleton } from '@/components/ui/skeleton';
import {
  Select,
  SelectContent,
  SelectItem,
  SelectTrigger,
  SelectValue,
} from '@/components/ui/select';
import { FileBarChart, Info, Pencil, Plus, Trash2 } from 'lucide-react';
import { format } from 'date-fns';
import { ptBR } from 'date-fns/locale';
import { toast } from 'sonner';
import { mensagemDeErroRelacionamento } from '@/hooks/useInteligenciaRelacionamento';
import {
  useAtualizarRelatorio,
  useFiltrosDosRelatorios,
  useRelatoriosDisponiveis,
  useRemoverRelatorio,
  useSalvarRelatorio,
} from '@/hooks/useRelatoriosSalvos';
import {
  ENTRADA_VAZIA,
  ROTULO_TIPO_RELATORIO,
  STATUS_EMPRESA,
  TIPOS_RELATORIO,
  descricaoDoFiltro,
  entradaDoRelatorio,
  problemasDoRelatorio,
  type EntradaDeRelatorio,
  type StatusEmpresa,
  type TipoRelatorio,
} from '@/types/relatoriosSalvos';

export function RelatoriosSalvosCard() {
  const [criando, setCriando] = useState(false);
  const [entrada, setEntrada] = useState<EntradaDeRelatorio>(ENTRADA_VAZIA);
  const [editandoId, setEditandoId] = useState<string | null>(null);

  const relatorios = useRelatoriosDisponiveis();
  const filtros = useFiltrosDosRelatorios();
  const salvar = useSalvarRelatorio();
  const atualizar = useAtualizarRelatorio();
  const remover = useRemoverRelatorio();

  const problemas = problemasDoRelatorio(entrada);
  const lista = relatorios.data ?? [];

  const formularioAberto = criando || editandoId !== null;
  const gravando = salvar.isPending || atualizar.isPending;

  const fecharFormulario = (): void => {
    setCriando(false);
    setEditandoId(null);
    setEntrada(ENTRADA_VAZIA);
  };

  const aoSalvar = (): void => {
    const callbacks = {
      onSuccess: () => {
        toast.success(editandoId ? 'Relatório atualizado.' : 'Relatório salvo.');
        fecharFormulario();
      },
      onError: (erro: unknown) => toast.error(mensagemDeErroRelacionamento(erro)),
    };
    if (editandoId) atualizar.mutate({ id: editandoId, entrada }, callbacks);
    else salvar.mutate(entrada, callbacks);
  };

  if (relatorios.isLoading) return <Skeleton className="h-56 w-full" />;

  return (
    <Card>
      <CardHeader className="pb-3">
        <CardTitle className="text-sm flex items-center gap-2">
          <FileBarChart className="h-4 w-4 text-primary" />
          Relatórios salvos
        </CardTitle>
        <CardDescription className="text-xs">
          Guarde o recorte que você quer acompanhar. O conteúdo é sempre o mesmo conjunto de
          números (empresas, interações dos últimos 30 dias e contatos); o que você escolhe é
          o filtro de empresas.
        </CardDescription>
      </CardHeader>
      <CardContent className="space-y-4">
        <Alert>
          <Info className="h-4 w-4" />
          <AlertDescription className="text-xs">
            A execução do relatório é feita pelo processo de serviço, não pelo navegador — a
            função recusa chamada de usuário logado. Aqui você define e acompanha; a rodada
            agendada depende de publicação por quem administra.
          </AlertDescription>
        </Alert>

        {relatorios.isError ? (
          <p className="text-xs text-muted-foreground">
            {mensagemDeErroRelacionamento(relatorios.error)}
          </p>
        ) : null}

        {formularioAberto ? (
          <div className="space-y-3 rounded-lg border border-border p-3">
            <div className="space-y-1.5">
              <Label htmlFor="rel-nome" className="text-xs">Nome</Label>
              <Input
                id="rel-nome"
                value={entrada.name}
                maxLength={120}
                onChange={(e) => setEntrada((a) => ({ ...a, name: e.target.value }))}
                placeholder="Ex.: Empresas ativas do ramo gráfico"
              />
            </div>
            <div className="space-y-1.5">
              <Label htmlFor="rel-descricao" className="text-xs">Descrição (opcional)</Label>
              <Textarea
                id="rel-descricao"
                rows={2}
                value={entrada.description}
                onChange={(e) => setEntrada((a) => ({ ...a, description: e.target.value }))}
              />
            </div>
            <div className="grid gap-3 sm:grid-cols-2">
              <div className="space-y-1.5">
                <Label htmlFor="rel-status" className="text-xs">Status da empresa</Label>
                <Select
                  value={entrada.status}
                  onValueChange={(v) =>
                    setEntrada((a) => ({ ...a, status: v as StatusEmpresa | 'todos' }))
                  }
                >
                  <SelectTrigger id="rel-status" aria-label="Status da empresa">
                    <SelectValue />
                  </SelectTrigger>
                  <SelectContent>
                    <SelectItem value="todos">Todos</SelectItem>
                    {STATUS_EMPRESA.map((s) => (
                      <SelectItem key={s} value={s}>{s}</SelectItem>
                    ))}
                  </SelectContent>
                </Select>
              </div>
              <div className="space-y-1.5">
                <Label htmlFor="rel-tipo" className="text-xs">Rótulo do tipo</Label>
                <Select
                  value={entrada.report_type}
                  onValueChange={(v) => setEntrada((a) => ({ ...a, report_type: v as TipoRelatorio }))}
                >
                  <SelectTrigger id="rel-tipo" aria-label="Tipo do relatório">
                    <SelectValue />
                  </SelectTrigger>
                  <SelectContent>
                    {TIPOS_RELATORIO.map((t) => (
                      <SelectItem key={t} value={t}>{ROTULO_TIPO_RELATORIO[t]}</SelectItem>
                    ))}
                  </SelectContent>
                </Select>
              </div>
            </div>
            <div className="space-y-1.5">
              <Label htmlFor="rel-ramo" className="text-xs">Ramo de atividade contém</Label>
              <Input
                id="rel-ramo"
                value={entrada.segment}
                maxLength={80}
                onChange={(e) => setEntrada((a) => ({ ...a, segment: e.target.value }))}
                placeholder="Deixe em branco para não filtrar"
              />
            </div>
            <label className="flex items-center justify-between gap-2 rounded-md border border-border px-3 py-2">
              <div>
                <span className="text-sm">Compartilhar com o time</span>
                <p className="text-[11px] text-muted-foreground">
                  Marcado, qualquer pessoa autenticada vê este relatório na lista.
                </p>
              </div>
              <Switch
                checked={entrada.is_public}
                onCheckedChange={(v) => setEntrada((a) => ({ ...a, is_public: v }))}
                aria-label="Compartilhar com o time"
              />
            </label>

            {problemas.length > 0 ? (
              <ul className="space-y-0.5">
                {problemas.map((p) => (
                  <li key={p} className="text-[11px] text-destructive">{p}</li>
                ))}
              </ul>
            ) : null}

            <div className="flex gap-2">
              <Button
                type="button"
                size="sm"
                disabled={gravando || problemas.length > 0}
                onClick={aoSalvar}
              >
                {gravando ? 'Salvando…' : editandoId ? 'Salvar alterações' : 'Salvar relatório'}
              </Button>
              <Button
                type="button"
                size="sm"
                variant="ghost"
                onClick={fecharFormulario}
              >
                Cancelar
              </Button>
            </div>
          </div>
        ) : (
          <Button type="button" size="sm" variant="outline" onClick={() => setCriando(true)}>
            <Plus className="h-3.5 w-3.5 mr-1.5" />
            Novo relatório
          </Button>
        )}

        <div className="space-y-2">
          {lista.length === 0 ? (
            <p className="text-xs text-muted-foreground">Nenhum relatório salvo ainda.</p>
          ) : (
            lista.map((r) => (
              <div
                key={r.id}
                className="flex items-start justify-between gap-2 rounded-md border border-border/60 bg-muted/20 p-3"
              >
                <div className="min-w-0 space-y-1">
                  <div className="flex flex-wrap items-center gap-1.5">
                    <p className="text-xs font-medium">{r.name}</p>
                    <Badge variant="outline" className="text-[10px]">
                      {ROTULO_TIPO_RELATORIO[(r.report_type ?? 'summary') as TipoRelatorio] ??
                        r.report_type}
                    </Badge>
                    {r.is_public ? (
                      <Badge variant="outline" className="text-[10px]">do time</Badge>
                    ) : null}
                  </div>
                  {r.description ? (
                    <p className="text-[11px] text-muted-foreground">{r.description}</p>
                  ) : null}
                  <p className="text-[10px] text-muted-foreground">
                    {descricaoDoFiltro(filtros.data?.[r.id])}
                  </p>
                  <p className="text-[10px] text-muted-foreground">
                    {(r.run_count ?? 0) === 0
                      ? 'Nunca executado'
                      : `Executado ${r.run_count}x · último em ${
                          r.last_run_at
                            ? format(new Date(r.last_run_at), "dd/MM/yyyy 'às' HH:mm", { locale: ptBR })
                            : 'data não registrada'
                        }`}
                    {r.owner_name ? ` · de ${r.owner_name}` : ''}
                  </p>
                </div>
                <div className="flex shrink-0 gap-1">
                  <Button
                    type="button"
                    size="icon"
                    variant="ghost"
                    className="h-7 w-7"
                    aria-label={`Editar relatório ${r.name}`}
                    disabled={gravando || filtros.isLoading}
                    onClick={() => {
                      setCriando(false);
                      setEditandoId(r.id);
                      setEntrada(entradaDoRelatorio(r, filtros.data?.[r.id]));
                    }}
                  >
                    <Pencil className="h-3.5 w-3.5" />
                  </Button>
                  <Button
                    type="button"
                    size="icon"
                    variant="ghost"
                    className="h-7 w-7"
                    aria-label={`Apagar relatório ${r.name}`}
                    disabled={remover.isPending}
                    onClick={() =>
                      remover.mutate(r.id, {
                        onSuccess: () => toast.success('Relatório apagado.'),
                        onError: (e) => toast.error(mensagemDeErroRelacionamento(e)),
                      })
                    }
                  >
                    <Trash2 className="h-3.5 w-3.5" />
                  </Button>
                </div>
              </div>
            ))
          )}
        </div>
      </CardContent>
    </Card>
  );
}
