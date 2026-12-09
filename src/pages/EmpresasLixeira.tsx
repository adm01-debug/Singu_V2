import { Helmet } from 'react-helmet-async';
import { Link } from 'react-router-dom';
import { ArrowLeft, ArchiveRestore, Trash2 } from 'lucide-react';
import { AppLayout } from '@/components/layout/AppLayout';
import { Button } from '@/components/ui/button';
import { Badge } from '@/components/ui/badge';
import { Card, CardContent } from '@/components/ui/card';
import { Skeleton } from '@/components/ui/skeleton';
import { Table, TableBody, TableCell, TableHead, TableHeader, TableRow } from '@/components/ui/table';
import { rotuloPrazo, useEmpresasExcluidas, useRestaurarEmpresa } from '@/hooks/useEmpresasExcluidas';

export default function EmpresasLixeira() {
  const { data: rows = [], isLoading, isError, refetch } = useEmpresasExcluidas();
  const restaurar = useRestaurarEmpresa();

  return (
    <AppLayout>
      <Helmet><title>Empresas excluídas | SINGU</title></Helmet>
      <div className="space-y-4 p-4 md:p-6">
        <div className="flex items-center justify-between gap-2">
          <h1 className="flex items-center gap-2 text-2xl font-bold tracking-tight"><Trash2 className="h-6 w-6" /> Empresas excluídas</h1>
          <Button asChild variant="outline" size="sm"><Link to="/empresas"><ArrowLeft className="mr-1 h-4 w-4" /> Empresas</Link></Button>
        </div>
        <p className="text-sm text-muted-foreground">Restaurar devolve a empresa junto com seus contatos e clientes. Você só vê as empresas que pode restaurar.</p>

        {isLoading && <Skeleton className="h-40 w-full" />}
        {isError && (
          <p className="text-sm text-destructive">
            Não foi possível carregar a lixeira.{' '}
            <button className="underline" onClick={() => refetch()}>Tentar de novo</button>
          </p>
        )}
        {!isLoading && !isError && rows.length === 0 && (
          <Card><CardContent className="p-6 text-sm text-muted-foreground">Nenhuma empresa excluída.</CardContent></Card>
        )}
        {rows.length > 0 && (
          <Card>
            <Table>
              <TableHeader>
                <TableRow><TableHead>Empresa</TableHead><TableHead>CNPJ</TableHead><TableHead>Excluída há</TableHead><TableHead>Prazo</TableHead><TableHead className="text-right">Ação</TableHead></TableRow>
              </TableHeader>
              <TableBody>
                {rows.map((r) => (
                  <TableRow key={r.id}>
                    <TableCell className="font-medium">{r.nome_crm}</TableCell>
                    <TableCell>{r.cnpj || '—'}</TableCell>
                    <TableCell>{r.dias_deletado === 0 ? 'hoje' : `${r.dias_deletado} d`}</TableCell>
                    <TableCell><Badge variant="outline">{rotuloPrazo(r.dias_deletado)}</Badge></TableCell>
                    <TableCell className="text-right">
                      <Button size="sm" variant="outline" disabled={restaurar.isPending} onClick={() => restaurar.mutate(r.id)}>
                        <ArchiveRestore className="mr-1 h-4 w-4" /> Restaurar
                      </Button>
                    </TableCell>
                  </TableRow>
                ))}
              </TableBody>
            </Table>
          </Card>
        )}
      </div>
    </AppLayout>
  );
}
