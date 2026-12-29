import { useState } from 'react';
import { Tags } from 'lucide-react';
import { Card, CardContent, CardHeader, CardTitle } from '@/components/ui/card';
import { Button } from '@/components/ui/button';
import { Skeleton } from '@/components/ui/skeleton';
import { Switch } from '@/components/ui/switch';
import { Label } from '@/components/ui/label';
import { Select, SelectContent, SelectItem, SelectTrigger, SelectValue } from '@/components/ui/select';
import {
  AlertDialog, AlertDialogAction, AlertDialogCancel, AlertDialogContent,
  AlertDialogDescription, AlertDialogFooter, AlertDialogHeader, AlertDialogTitle,
} from '@/components/ui/alert-dialog';
import {
  PAPEIS_EMPRESA, PAPEL_ROTULO, SUBTIPO_FORNECEDOR, useDefinirPapel, usePapeisDaEmpresa, type PapelEmpresa,
} from '@/hooks/useEmpresaPapeis';
import { formatarDataBr } from '@/lib/carteiraTextos';
import { ContatosVinculados } from './ContatosVinculados';

/** Papéis da empresa (vários ao mesmo tempo) e contatos de outras empresas que também a atendem. */
export function PapeisDaEmpresaCard({ companyId, onMudou }: { companyId: string; onMudou?: () => void }) {
  const { data, isLoading, isError, refetch } = usePapeisDaEmpresa(companyId);
  const definir = useDefinirPapel(companyId);
  const [alvo, setAlvo] = useState<{ papel: PapelEmpresa; ativo: boolean } | null>(null);

  const abertos = new Map((data ?? []).filter((r) => r.encerrado_em === null).map((r) => [r.papel, r]));
  const confirmar = () => {
    if (alvo) definir.mutate(alvo, { onSuccess: onMudou });
    setAlvo(null);
  };

  return (
    <Card>
      <CardHeader className="pb-3">
        <CardTitle className="flex items-center gap-2 text-base"><Tags className="h-4 w-4" />Papéis da empresa</CardTitle>
      </CardHeader>
      <CardContent className="space-y-3">
        {isLoading && <Skeleton className="h-24 w-full" />}
        {isError && (
          <div role="alert" className="flex items-center gap-3 text-sm text-destructive">
            Não foi possível carregar os papéis.
            <Button size="sm" variant="outline" onClick={() => void refetch()}>Tentar de novo</Button>
          </div>
        )}
        {data && PAPEIS_EMPRESA.map((papel) => {
          const aberto = abertos.get(papel);
          return (
            <div key={papel} className="space-y-1.5">
              <div className="flex items-center justify-between gap-2">
                <Label htmlFor={`papel-${papel}`} className="cursor-pointer font-normal">
                  {PAPEL_ROTULO[papel]}
                  {aberto && <span className="ml-2 text-xs text-muted-foreground">desde {formatarDataBr(aberto.iniciado_em)}</span>}
                </Label>
                <Switch
                  id={`papel-${papel}`}
                  checked={!!aberto}
                  disabled={definir.isPending}
                  onCheckedChange={(ativo) => setAlvo({ papel, ativo })}
                />
              </div>
              {papel === 'fornecedor' && aberto && (
                <Select
                  value={aberto.subtipo ?? ''}
                  disabled={definir.isPending}
                  onValueChange={(subtipo) => definir.mutate({ papel, ativo: true, subtipo }, { onSuccess: onMudou })}
                >
                  <SelectTrigger aria-label="O que fornece" className="h-8 text-xs"><SelectValue placeholder="O que fornece?" /></SelectTrigger>
                  <SelectContent>
                    {Object.entries(SUBTIPO_FORNECEDOR).map(([v, rotulo]) => <SelectItem key={v} value={v}>{rotulo}</SelectItem>)}
                  </SelectContent>
                </Select>
              )}
            </div>
          );
        })}
        <ContatosVinculados companyId={companyId} />
      </CardContent>

      <AlertDialog open={alvo !== null} onOpenChange={(aberto) => !aberto && setAlvo(null)}>
        <AlertDialogContent>
          <AlertDialogHeader>
            <AlertDialogTitle>
              {alvo && (alvo.ativo ? `Marcar como ${PAPEL_ROTULO[alvo.papel].toLowerCase()}?` : `Encerrar o papel de ${PAPEL_ROTULO[alvo.papel].toLowerCase()}?`)}
            </AlertDialogTitle>
            <AlertDialogDescription>
              {alvo?.ativo
                ? 'Os outros papéis da empresa continuam valendo.'
                : 'O histórico fica guardado e o papel pode ser marcado de novo.'}
            </AlertDialogDescription>
          </AlertDialogHeader>
          <AlertDialogFooter>
            <AlertDialogCancel>Cancelar</AlertDialogCancel>
            <AlertDialogAction onClick={confirmar}>Confirmar</AlertDialogAction>
          </AlertDialogFooter>
        </AlertDialogContent>
      </AlertDialog>
    </Card>
  );
}
