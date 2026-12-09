import { useMemo, useState } from 'react';
import { Helmet } from 'react-helmet-async';
import { PackagePlus, Search, Star } from 'lucide-react';
import { AppLayout } from '@/components/layout/AppLayout';
import { Badge } from '@/components/ui/badge';
import { Card, CardContent } from '@/components/ui/card';
import { Input } from '@/components/ui/input';
import { Skeleton } from '@/components/ui/skeleton';
import { Select, SelectContent, SelectItem, SelectTrigger, SelectValue } from '@/components/ui/select';
import { Table, TableBody, TableCell, TableHead, TableHeader, TableRow } from '@/components/ui/table';
import {
  NOVELTY_SOURCE_LABEL, daysLeft, isNoveltyLive, sortNovelties, useProductNovelties,
} from '@/hooks/useProductNovelties';

export default function NovidadesProdutos() {
  const { data: rows = [], isLoading, isError, refetch } = useProductNovelties();
  const [search, setSearch] = useState('');
  const [source, setSource] = useState('all');
  const [onlyLive, setOnlyLive] = useState('live');

  const sources = useMemo(() => [...new Set(rows.map((r) => r.source))].sort(), [rows]);

  const filtered = useMemo(() => {
    const q = search.trim().toLowerCase();
    const list = rows.filter((r) =>
      (onlyLive === 'all' || isNoveltyLive(r)) &&
      (source === 'all' || r.source === source) &&
      (!q || r.product_name.toLowerCase().includes(q) || (r.product_sku ?? '').toLowerCase().includes(q)));
    return sortNovelties(list);
  }, [rows, search, source, onlyLive]);

  const liveCount = rows.filter((r) => isNoveltyLive(r)).length;
  const highlighted = rows.filter((r) => isNoveltyLive(r) && r.is_highlighted).length;

  return (
    <AppLayout>
      <Helmet><title>Novidades de produtos | SINGU</title></Helmet>
      <div className="mx-auto max-w-6xl space-y-4 p-4 md:p-6">
        <header>
          <h1 className="flex items-center gap-2 text-2xl font-bold tracking-tight"><PackagePlus className="h-6 w-6" /> Novidades de produtos</h1>
          <p className="text-sm text-muted-foreground">Lançamentos detectados nos fornecedores, para oferecer aos clientes antes da concorrência.</p>
        </header>

        <div className="grid grid-cols-2 gap-3">
          <Card><CardContent className="p-3"><p className="text-2xl font-bold">{liveCount}</p><p className="text-xs text-muted-foreground">Novidades vigentes</p></CardContent></Card>
          <Card><CardContent className="p-3"><p className="text-2xl font-bold">{highlighted}</p><p className="text-xs text-muted-foreground">Em destaque</p></CardContent></Card>
        </div>

        <div className="flex flex-wrap gap-2">
          <div className="relative min-w-56 flex-1">
            <Search className="absolute left-2 top-2.5 h-4 w-4 text-muted-foreground" />
            <Input className="pl-8" placeholder="Buscar por nome ou SKU" aria-label="Buscar novidade" value={search} onChange={(e) => setSearch(e.target.value)} />
          </div>
          <Select value={source} onValueChange={setSource}>
            <SelectTrigger className="w-52"><SelectValue placeholder="Origem" /></SelectTrigger>
            <SelectContent>
              <SelectItem value="all">Todas as origens</SelectItem>
              {sources.map((s) => <SelectItem key={s} value={s}>{NOVELTY_SOURCE_LABEL[s] ?? s}</SelectItem>)}
            </SelectContent>
          </Select>
          <Select value={onlyLive} onValueChange={setOnlyLive}>
            <SelectTrigger className="w-40"><SelectValue /></SelectTrigger>
            <SelectContent>
              <SelectItem value="live">Só vigentes</SelectItem>
              <SelectItem value="all">Incluir expiradas</SelectItem>
            </SelectContent>
          </Select>
        </div>

        {isLoading && <Skeleton className="h-40 w-full" />}
        {isError && <p className="text-sm text-destructive">Não foi possível carregar as novidades.{' '}
          <button className="underline" onClick={() => refetch()}>Tentar de novo</button></p>}
        {!isLoading && !isError && filtered.length === 0 && (
          <p className="py-10 text-center text-sm text-muted-foreground">
            {rows.length === 0 ? 'Nenhuma novidade registrada ainda. Elas aparecem aqui quando os pipelines de fornecedores detectam lançamentos.' : 'Nenhuma novidade com esses filtros.'}
          </p>
        )}
        {filtered.length > 0 && (
          <Table>
            <TableHeader>
              <TableRow>
                <TableHead>Produto</TableHead><TableHead>SKU</TableHead><TableHead>Categoria</TableHead>
                <TableHead>Origem</TableHead><TableHead>Detectada em</TableHead><TableHead>Validade</TableHead>
              </TableRow>
            </TableHeader>
            <TableBody>
              {filtered.map((r) => {
                const left = daysLeft(r);
                return (
                  <TableRow key={r.id}>
                    <TableCell className="font-medium">
                      {r.is_highlighted && <Star className="mr-1 inline h-3.5 w-3.5 text-warning" aria-label="Em destaque" />}
                      {r.product_name}
                    </TableCell>
                    <TableCell>{r.product_sku ?? '—'}</TableCell>
                    <TableCell>{r.product_category ?? '—'}</TableCell>
                    <TableCell><Badge variant="secondary">{NOVELTY_SOURCE_LABEL[r.source] ?? r.source}</Badge></TableCell>
                    <TableCell className="text-xs">{new Date(r.detected_at).toLocaleDateString('pt-BR')}</TableCell>
                    <TableCell className="text-xs">
                      {!isNoveltyLive(r) ? <Badge variant="outline">Expirada</Badge> : left == null ? 'Sem prazo' : `${left} dia${left === 1 ? '' : 's'}`}
                    </TableCell>
                  </TableRow>
                );
              })}
            </TableBody>
          </Table>
        )}
      </div>
    </AppLayout>
  );
}
