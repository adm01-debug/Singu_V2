import { useState } from 'react';
import { Button } from '@/components/ui/button';
import { Card, CardContent, CardDescription, CardHeader, CardTitle } from '@/components/ui/card';
import { Input } from '@/components/ui/input';
import { Label } from '@/components/ui/label';
import { Textarea } from '@/components/ui/textarea';
import { Skeleton } from '@/components/ui/skeleton';
import { Select, SelectContent, SelectItem, SelectTrigger, SelectValue } from '@/components/ui/select';
import {
  useConcorrentesAtivos,
  useNegociosParaPerda,
  useRegistrarPerdaCompetitiva,
} from '@/hooks/useOportunidades';
import {
  parseValorBR,
  validarPerdaCompetitiva,
  type EntradaPerdaCompetitiva,
} from '@/hooks/oportunidadesRegras';

const SEM_CONCORRENTE = 'outro';

interface FormEstado {
  dealId: string;
  competitorId: string;
  competitorNome: string;
  motivo: string;
  diferenca: string;
  notas: string;
}

const ESTADO_INICIAL: FormEstado = {
  dealId: '',
  competitorId: '',
  competitorNome: '',
  motivo: '',
  diferenca: '',
  notas: '',
};

export function PerdaCompetitivaCard() {
  const negocios = useNegociosParaPerda();
  const concorrentes = useConcorrentesAtivos();
  const registrar = useRegistrarPerdaCompetitiva();
  const [form, setForm] = useState<FormEstado>(ESTADO_INICIAL);
  const [erros, setErros] = useState<string[]>([]);

  const atualizar = <K extends keyof FormEstado>(campo: K, valor: FormEstado[K]) =>
    setForm((f) => ({ ...f, [campo]: valor }));

  const enviar = () => {
    const entrada: EntradaPerdaCompetitiva = {
      dealId: form.dealId,
      competitorId: form.competitorId,
      competitorNome: form.competitorNome,
      motivo: form.motivo,
      diferencaPreco: form.diferenca.trim() === '' ? null : parseValorBR(form.diferenca),
      notas: form.notas,
    };
    // diferença ilegível (NaN) é barrada pela regra de faixa finita
    const problemas = validarPerdaCompetitiva(entrada);
    setErros(problemas);
    if (problemas.length > 0) return;
    registrar.mutate(entrada, {
      onSuccess: () => setForm(ESTADO_INICIAL),
    });
  };

  const carregando = negocios.isLoading || concorrentes.isLoading;
  const listaNegocios = negocios.data ?? [];
  const listaConcorrentes = concorrentes.data ?? [];

  return (
    <Card>
      <CardHeader>
        <CardTitle>Perda para concorrente</CardTitle>
        <CardDescription>
          Registre para qual concorrente um negócio foi perdido e por quê. Isso alimenta a análise competitiva e não
          altera a etapa do negócio.
        </CardDescription>
      </CardHeader>
      <CardContent className="space-y-4">
        {carregando && <Skeleton className="h-40 w-full" />}
        {negocios.isError && (
          <p className="text-sm text-destructive">Não foi possível carregar seus negócios. Recarregue a página.</p>
        )}
        {!carregando && !negocios.isError && listaNegocios.length === 0 && (
          <p className="text-sm text-muted-foreground">
            Você não tem negócios em aberto ou perdidos para registrar uma perda.
          </p>
        )}
        {!carregando && listaNegocios.length > 0 && (
          <>
            <div className="space-y-1.5">
              <Label>Negócio</Label>
              <Select
                value={form.dealId}
                onValueChange={(v) => atualizar('dealId', v)}
                disabled={registrar.isPending}
              >
                <SelectTrigger>
                  <SelectValue placeholder="Escolha o negócio" />
                </SelectTrigger>
                <SelectContent>
                  {listaNegocios.map((n) => (
                    <SelectItem key={n.id} value={n.id}>
                      {n.titulo}
                    </SelectItem>
                  ))}
                </SelectContent>
              </Select>
            </div>
            <div className="grid gap-4 sm:grid-cols-2">
              <div className="space-y-1.5">
                <Label>Concorrente</Label>
                <Select
                  value={form.competitorId || SEM_CONCORRENTE}
                  onValueChange={(v) => atualizar('competitorId', v === SEM_CONCORRENTE ? '' : v)}
                  disabled={registrar.isPending}
                >
                  <SelectTrigger>
                    <SelectValue />
                  </SelectTrigger>
                  <SelectContent>
                    <SelectItem value={SEM_CONCORRENTE}>Outro (digitar o nome)</SelectItem>
                    {listaConcorrentes.map((c) => (
                      <SelectItem key={c.id} value={c.id}>
                        {c.name}
                      </SelectItem>
                    ))}
                  </SelectContent>
                </Select>
              </div>
              {!form.competitorId && (
                <div className="space-y-1.5">
                  <Label htmlFor="perda-nome">Nome do concorrente</Label>
                  <Input
                    id="perda-nome"
                    value={form.competitorNome}
                    maxLength={120}
                    disabled={registrar.isPending}
                    onChange={(e) => atualizar('competitorNome', e.target.value)}
                  />
                </div>
              )}
            </div>
            <div className="grid gap-4 sm:grid-cols-2">
              <div className="space-y-1.5">
                <Label htmlFor="perda-motivo">Motivo da perda</Label>
                <Input
                  id="perda-motivo"
                  value={form.motivo}
                  maxLength={500}
                  disabled={registrar.isPending}
                  onChange={(e) => atualizar('motivo', e.target.value)}
                />
              </div>
              <div className="space-y-1.5">
                <Label htmlFor="perda-diferenca">Diferença de preço (R$, opcional)</Label>
                <Input
                  id="perda-diferenca"
                  inputMode="decimal"
                  placeholder="Ex.: 1500,00 (negativo se o nosso era menor)"
                  value={form.diferenca}
                  disabled={registrar.isPending}
                  onChange={(e) => atualizar('diferenca', e.target.value)}
                />
              </div>
            </div>
            <div className="space-y-1.5">
              <Label htmlFor="perda-notas">Observações (opcional)</Label>
              <Textarea
                id="perda-notas"
                rows={3}
                value={form.notas}
                disabled={registrar.isPending}
                onChange={(e) => atualizar('notas', e.target.value)}
              />
            </div>
            {erros.length > 0 && (
              <ul role="alert" className="list-disc space-y-0.5 pl-5 text-sm text-destructive">
                {erros.map((e) => (
                  <li key={e}>{e}</li>
                ))}
              </ul>
            )}
            <Button onClick={enviar} disabled={registrar.isPending}>
              {registrar.isPending ? 'Registrando...' : 'Registrar perda'}
            </Button>
          </>
        )}
      </CardContent>
    </Card>
  );
}
