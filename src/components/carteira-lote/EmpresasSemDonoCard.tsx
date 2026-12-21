import { useState } from 'react';
import { AlertTriangle, PackagePlus, Sparkles, UserX } from 'lucide-react';
import { Alert, AlertDescription } from '@/components/ui/alert';
import { Button } from '@/components/ui/button';
import { Card, CardContent, CardDescription, CardHeader, CardTitle } from '@/components/ui/card';
import { Input } from '@/components/ui/input';
import { Label } from '@/components/ui/label';
import { Skeleton } from '@/components/ui/skeleton';
import {
  useMaterializarEmpresasSemCadastro,
  useSemDonoResumo,
  useSugerirDistribuicaoSemDono,
} from '@/hooks/useRodizioOndas';

function Contador({ rotulo, valor }: { rotulo: string; valor: number }) {
  return (
    <div className="rounded-lg border p-3">
      <p className="text-xs text-muted-foreground">{rotulo}</p>
      <p className="text-2xl font-semibold tabular-nums">{valor.toLocaleString('pt-BR')}</p>
    </div>
  );
}

/**
 * A4-002: empresas ativas que ficaram fora da carteira.
 * (1) empresa sem linha em `customers` nunca entra no rodízio nem na carga do vendedor;
 * (2) cliente em `customers` sem vendedor não é visto pelo `rodizio_sugerir_distribuicao`.
 */
export function EmpresasSemDonoCard() {
  const resumo = useSemDonoResumo();
  const materializar = useMaterializarEmpresasSemCadastro();
  const sugerir = useSugerirDistribuicaoSemDono();
  const [onda, setOnda] = useState(1);
  const [limit, setLimit] = useState(5000);

  const carregando = resumo.isLoading;
  const erro = resumo.isError;
  const empresas = resumo.data?.empresas_sem_cadastro ?? 0;
  const semDono = resumo.data?.clientes_sem_dono ?? 0;
  const elegiveis = resumo.data?.clientes_sem_dono_elegiveis ?? 0;
  const limitValido = Number.isInteger(limit) && limit >= 1 && limit <= 20000;
  const ondaValida = Number.isInteger(onda) && onda >= 1;

  return (
    <Card>
      <CardHeader className="pb-3">
        <CardTitle className="flex items-center gap-2 text-base">
          <UserX className="h-4 w-4" /> Empresas sem dono
        </CardTitle>
        <CardDescription>
          Empresas que hoje não têm vendedor responsável. Primeiro criamos a carteira de quem ainda não tem
          cadastro; depois as empresas entram na fila de sugestão do rodízio como cliente sem dono.
        </CardDescription>
      </CardHeader>
      <CardContent className="space-y-4">
        {carregando && <Skeleton className="h-24 w-full" />}
        {erro && (
          <Alert variant="destructive">
            <AlertTriangle className="h-4 w-4" />
            <AlertDescription className="flex items-center justify-between gap-2">
              <span>Não foi possível carregar as contagens.</span>
              <Button size="sm" variant="outline" onClick={() => resumo.refetch()}>Tentar novamente</Button>
            </AlertDescription>
          </Alert>
        )}
        {!carregando && !erro && resumo.data && (
          <>
            <div className="grid gap-3 sm:grid-cols-3">
              <Contador rotulo="Empresas ativas sem cadastro de carteira" valor={empresas} />
              <Contador rotulo="Clientes sem vendedor" valor={semDono} />
              <Contador rotulo="Elegíveis ao rodízio agora" valor={elegiveis} />
            </div>

            {empresas === 0 && semDono === 0 && (
              <p className="text-sm text-muted-foreground">
                Tudo distribuído: nenhuma empresa está fora da carteira.
              </p>
            )}

            {empresas > 0 && (
              <div className="rounded-lg border p-3 space-y-2">
                <p className="text-sm font-medium">1. Criar o cadastro de carteira das empresas</p>
                <p className="text-xs text-muted-foreground">
                  Cria em lotes de até 500 empresas para não estourar o tempo do banco. Se sobrarem empresas,
                  o botão continua disponível para concluir.
                </p>
                <Button disabled={materializar.isPending} onClick={() => materializar.mutate()}>
                  <PackagePlus className="mr-2 h-4 w-4" />
                  {materializar.isPending ? 'Criando cadastros…' : `Criar cadastro de ${empresas.toLocaleString('pt-BR')} empresa(s)`}
                </Button>
              </div>
            )}

            {elegiveis > 0 && (
              <div className="rounded-lg border p-3 space-y-3">
                <p className="text-sm font-medium">2. Sugerir distribuição dos clientes sem dono</p>
                <p className="text-xs text-muted-foreground">
                  Os clientes entram como rascunho na onda escolhida. Revise, aprove e aplique na aba Ondas do rodízio.
                </p>
                <div className="flex flex-wrap items-end gap-3">
                  <div className="space-y-1">
                    <Label htmlFor="sem-dono-onda" className="text-xs">Onda</Label>
                    <Input id="sem-dono-onda" type="number" min={1} value={onda} className="w-24"
                      onChange={(e) => setOnda(Number(e.target.value))} />
                  </div>
                  <div className="space-y-1">
                    <Label htmlFor="sem-dono-limit" className="text-xs">Máximo de clientes</Label>
                    <Input id="sem-dono-limit" type="number" min={1} max={20000} value={limit} className="w-32"
                      onChange={(e) => setLimit(Number(e.target.value))} />
                  </div>
                  <Button
                    variant="outline"
                    disabled={!ondaValida || !limitValido || sugerir.isPending}
                    onClick={() => sugerir.mutate({ onda, limit })}
                  >
                    <Sparkles className="mr-2 h-4 w-4" />
                    {sugerir.isPending ? 'Sugerindo…' : `Sugerir ${elegiveis.toLocaleString('pt-BR')} cliente(s)`}
                  </Button>
                </div>
              </div>
            )}

            {empresas === 0 && semDono > 0 && elegiveis === 0 && (
              <p className="text-sm text-muted-foreground">
                Os {semDono.toLocaleString('pt-BR')} clientes sem vendedor estão protegidos por regra de retenção
                (proteção de carteira, IC reprovada ou cadastro do vendedor sem compra) e não podem ser distribuídos automaticamente.
              </p>
            )}
          </>
        )}
      </CardContent>
    </Card>
  );
}
