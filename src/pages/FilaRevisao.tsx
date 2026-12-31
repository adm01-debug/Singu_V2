import { useState } from 'react';
import { useSearchParams } from 'react-router-dom';
import { Helmet } from 'react-helmet-async';
import { ListChecks } from 'lucide-react';
import { Card, CardContent, CardDescription, CardHeader, CardTitle } from '@/components/ui/card';
import { Skeleton } from '@/components/ui/skeleton';
import { Button } from '@/components/ui/button';
import { Label } from '@/components/ui/label';
import { Select, SelectContent, SelectItem, SelectTrigger, SelectValue } from '@/components/ui/select';
import { InlineEmptyState } from '@/components/ui/empty-state';
import { cn } from '@/lib/utils';
import { CasoRevisaoCartao } from '@/components/revisao/CasoRevisaoCartao';
import { nomeDoTipo } from '@/components/revisao/revisaoTextos';
import { LIMITE_PAGINA, useContagemRevisao, useFilaRevisao, type StatusRevisao } from '@/hooks/useFilaRevisao';
import { useRBAC } from '@/hooks/useRBAC';

const TODOS = 'todos';
const STATUS_OPCOES: { valor: StatusRevisao | typeof TODOS; texto: string }[] = [
  { valor: 'pendente', texto: 'Pendentes' },
  { valor: 'aprovada', texto: 'Aprovados' },
  { valor: 'recusada', texto: 'Recusados' },
  { valor: TODOS, texto: 'Todos' },
];

/**
 * Fila de revisão: casos duvidosos das importações (leads do Bitrix, empresas citadas no WhaTicket,
<<<<<<< HEAD
 * nomes de PA...) para a equipe aprovar ou recusar. Aprovar só registra a decisão, menos nos cadastros
 * repetidos (cnpj_repetido e empresa_sem_cnpj_repetida): neles o banco junta as duas na mesma transação.
||||||| 5a87a3c59
 * nomes de PA...) para a equipe aprovar ou recusar. Aprovar só registra a decisão; aplicar os aprovados
 * nos cadastros é um passo à parte, combinado antes com o dono.
=======
 * nomes de PA...) para a equipe aprovar ou recusar. Aprovar só registra a decisão, menos nos cadastros
 * repetidos (cnpj_repetido e empresa_sem_cnpj_repetida), em que o banco junta as duas na mesma transação, e nos
 * pedidos de cadastro (cadastro_empresa), em que ele cria a empresa.
>>>>>>> origin/claude/lote5-restante-261229-1800
 */
export default function FilaRevisao() {
  const [params] = useSearchParams();
  const [tipo, setTipo] = useState<string>(() => params.get('tipo') || TODOS);
  const [status, setStatus] = useState<StatusRevisao | typeof TODOS>('pendente');
  const { hasRole } = useRBAC();
  const podeDecidir = hasRole('admin') || hasRole('manager') || hasRole('inteligencia_comercial');
  const contagem = useContagemRevisao();
  const lista = useFilaRevisao(tipo === TODOS ? null : tipo, status === TODOS ? null : status);
  const tipos = contagem.data ?? [];
  const totalPendentes = tipos.reduce((s, t) => s + t.pendentes, 0);
  const casos = lista.data ?? [];

  return (
    <>
      <Helmet>
        <title>Fila de revisão | SINGU</title>
        <meta name="description" content="Casos duvidosos das importações para aprovar ou recusar." />
      </Helmet>
      <div className="container mx-auto max-w-6xl space-y-6 px-4 py-6">
        <div>
          <h1 className="text-2xl font-bold text-foreground">Fila de revisão</h1>
          <p className="text-sm text-muted-foreground">
<<<<<<< HEAD
            Casos que o sistema não pode decidir sozinho. Nos cadastros repetidos, aprovar junta as duas empresas na hora.
            Nos demais, aprovar só registra a decisão.
||||||| 5a87a3c59
            Casos que as importações não puderam decidir sozinhas. Aprovar só registra a decisão: nada é gravado
            nos cadastros de empresas e contatos nesta etapa.
=======
            Casos que o sistema não pode decidir sozinho. Nos cadastros repetidos, aprovar junta as duas empresas na hora; nos
            pedidos de cadastro, cria a empresa. Nos demais, aprovar só registra a decisão.
>>>>>>> origin/claude/lote5-restante-261229-1800
          </p>
        </div>

        <Card>
          <CardHeader className="pb-3">
            <CardTitle className="text-base">Pendentes por tipo ({totalPendentes})</CardTitle>
          </CardHeader>
          <CardContent>
            {contagem.isLoading && <Skeleton className="h-8 w-full" />}
            {contagem.isError && <p role="alert" className="text-sm text-destructive">Não foi possível carregar a contagem.</p>}
            {!contagem.isLoading && !contagem.isError && tipos.length === 0 && (
              <p className="text-sm text-muted-foreground">Nenhum caso na fila.</p>
            )}
            <div className="flex flex-wrap gap-2">
              {tipos.map((t) => (
                <button
                  key={t.tipo}
                  type="button"
                  onClick={() => setTipo(tipo === t.tipo ? TODOS : t.tipo)}
                  aria-pressed={tipo === t.tipo}
                  className={cn('rounded-md border px-3 py-1.5 text-left text-sm transition-colors',
                    tipo === t.tipo ? 'border-primary bg-primary/10' : 'border-border hover:bg-muted')}
                >
                  <span className="font-medium">{nomeDoTipo(t.tipo)}</span>
                  <span className="ml-2 text-muted-foreground">{t.pendentes} pendente(s) · {t.aprovadas} aprovado(s) · {t.recusadas} recusado(s)</span>
                </button>
              ))}
            </div>
          </CardContent>
        </Card>

        <Card>
          <CardHeader className="flex flex-row flex-wrap items-end justify-between gap-3 pb-3">
            <div>
              <CardTitle className="flex items-center gap-2 text-base"><ListChecks className="h-4 w-4" /> Casos</CardTitle>
              <CardDescription>
                {podeDecidir ? 'Compare a proposta com a prova; recuse com o motivo quando estiver errada.' : 'Só admin, gestor ou Inteligência Comercial decidem. Você acompanha.'}
              </CardDescription>
            </div>
            <div className="flex flex-wrap items-end gap-3">
              <div className="space-y-1">
                <Label htmlFor="revisao-tipo" className="text-xs">Tipo</Label>
                <Select value={tipo} onValueChange={setTipo}>
                  <SelectTrigger id="revisao-tipo" className="w-56"><SelectValue /></SelectTrigger>
                  <SelectContent>
                    <SelectItem value={TODOS}>Todos os tipos</SelectItem>
                    {tipo !== TODOS && !tipos.some((t) => t.tipo === tipo) && <SelectItem value={tipo}>{nomeDoTipo(tipo)}</SelectItem>}
                    {tipos.map((t) => <SelectItem key={t.tipo} value={t.tipo}>{nomeDoTipo(t.tipo)}</SelectItem>)}
                  </SelectContent>
                </Select>
              </div>
              <div className="space-y-1">
                <Label htmlFor="revisao-status" className="text-xs">Situação</Label>
                <Select value={status} onValueChange={(v) => setStatus(v as StatusRevisao | typeof TODOS)}>
                  <SelectTrigger id="revisao-status" className="w-40"><SelectValue /></SelectTrigger>
                  <SelectContent>
                    {STATUS_OPCOES.map((o) => <SelectItem key={o.valor} value={o.valor}>{o.texto}</SelectItem>)}
                  </SelectContent>
                </Select>
              </div>
            </div>
          </CardHeader>
          <CardContent className="space-y-2">
            {lista.isLoading && [0, 1, 2].map((i) => <Skeleton key={i} className="h-28 w-full" />)}
            {lista.isError && (
              <div role="alert" className="flex items-center justify-between gap-2 text-sm text-destructive">
                <span>Não foi possível carregar a fila.</span>
                <Button size="sm" variant="outline" onClick={() => void lista.refetch()}>Tentar novamente</Button>
              </div>
            )}
            {!lista.isLoading && !lista.isError && casos.length === 0 && (
              <InlineEmptyState icon={ListChecks} title="Nada por aqui" description="Nenhum caso com esses filtros." />
            )}
            {casos.map((c) => <CasoRevisaoCartao key={c.id} caso={c} podeDecidir={podeDecidir} />)}
            {casos.length === LIMITE_PAGINA && (
              <p className="text-xs text-muted-foreground">
                Mostrando os {LIMITE_PAGINA} mais antigos. Decida estes para ver os próximos.
              </p>
            )}
          </CardContent>
        </Card>
      </div>
    </>
  );
}
