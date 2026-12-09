import { useEffect, useState } from 'react';
import { ChevronLeft, ChevronRight, Search } from 'lucide-react';
import { Badge } from '@/components/ui/badge';
import { Button } from '@/components/ui/button';
import { Input } from '@/components/ui/input';
import { Select, SelectContent, SelectItem, SelectTrigger, SelectValue } from '@/components/ui/select';
import { Skeleton } from '@/components/ui/skeleton';
import { Table, TableBody, TableCell, TableHead, TableHeader, TableRow } from '@/components/ui/table';
import { useBuscaParceiros, useSegmentosParceiro } from '@/hooks/useParceirosRotinas';
import {
  BUSCA_TAMANHO_PAGINA, BUSCA_TERMO_MAX, FILTROS_VAZIOS, UFS, totalDePaginas, validarFiltrosBusca,
  type FiltroHomologado, type FiltrosBusca, type TipoParceiroRotina,
} from '@/hooks/parceirosRotinasRegras';

const TODOS = '__todos__';
const DEBOUNCE_MS = 400;

interface Props {
  tipo: TipoParceiroRotina;
  onAbrirFicha: (id: string) => void;
}

export function BuscaParceiros({ tipo, onAbrirFicha }: Props) {
  const [filtros, setFiltros] = useState<FiltrosBusca>(FILTROS_VAZIOS);
  const [termoDigitado, setTermoDigitado] = useState('');
  const segmentos = useSegmentosParceiro(tipo);
  const erroFiltro = validarFiltrosBusca(filtros);
  const busca = useBuscaParceiros(tipo, erroFiltro ? FILTROS_VAZIOS : filtros);

  useEffect(() => {
    const t = setTimeout(() => setFiltros((f) => (f.termo === termoDigitado ? f : { ...f, termo: termoDigitado, pagina: 0 })), DEBOUNCE_MS);
    return () => clearTimeout(t);
  }, [termoDigitado]);

  const mudar = (parcial: Partial<FiltrosBusca>) => setFiltros((f) => ({ ...f, ...parcial, pagina: 0 }));
  const total = busca.data?.total ?? 0;
  const paginas = totalDePaginas(total);
  const itens = busca.data?.itens ?? [];

  return (
    <div className="space-y-3">
      <div className="flex flex-wrap items-end gap-2">
        <div className="relative min-w-56 flex-1">
          <Search className="absolute left-2.5 top-2.5 h-4 w-4 text-muted-foreground" />
          <Input className="pl-8" placeholder="Nome, razão social ou CNPJ" value={termoDigitado}
            onChange={(e) => setTermoDigitado(e.target.value)} aria-label="Buscar parceiro" aria-invalid={!!erroFiltro} />
        </div>
        <Select value={filtros.homologado} onValueChange={(v) => mudar({ homologado: v as FiltroHomologado })}>
          <SelectTrigger className="w-44" aria-label="Homologação"><SelectValue /></SelectTrigger>
          <SelectContent>
            <SelectItem value="todos">Todos</SelectItem>
            <SelectItem value="sim">Homologados</SelectItem>
            <SelectItem value="nao">Não homologados</SelectItem>
          </SelectContent>
        </Select>
        <Select value={filtros.segmento || TODOS} onValueChange={(v) => mudar({ segmento: v === TODOS ? '' : v })}>
          <SelectTrigger className="w-44" aria-label="Segmento"><SelectValue /></SelectTrigger>
          <SelectContent>
            <SelectItem value={TODOS}>Todos os segmentos</SelectItem>
            {(segmentos.data ?? []).map((s) => <SelectItem key={s.codigo} value={s.codigo}>{s.nome}</SelectItem>)}
          </SelectContent>
        </Select>
        <Select value={filtros.estado || TODOS} onValueChange={(v) => mudar({ estado: v === TODOS ? '' : v })}>
          <SelectTrigger className="w-40" aria-label="Estado"><SelectValue /></SelectTrigger>
          <SelectContent>
            <SelectItem value={TODOS}>Todos os estados</SelectItem>
            {UFS.map((uf) => <SelectItem key={uf} value={uf}>{uf}</SelectItem>)}
          </SelectContent>
        </Select>
      </div>
      {erroFiltro && <p className="text-xs text-destructive" role="alert">{erroFiltro} (limite de {BUSCA_TERMO_MAX} caracteres na busca)</p>}

      {busca.isLoading && <div className="space-y-2">{Array.from({ length: 6 }).map((_, i) => <Skeleton key={i} className="h-10 w-full" />)}</div>}
      {busca.isError && <p className="text-sm text-destructive" role="alert">{busca.error instanceof Error ? busca.error.message : 'Não foi possível buscar.'}</p>}
      {!busca.isLoading && !busca.isError && itens.length === 0 && <p className="py-6 text-center text-sm text-muted-foreground">Nenhum parceiro encontrado com esses filtros.</p>}

      {itens.length > 0 && (
        <Table>
          <TableHeader>
            <TableRow><TableHead>Nome</TableHead><TableHead>CNPJ</TableHead><TableHead>UF</TableHead><TableHead>Homologação</TableHead><TableHead>Score</TableHead><TableHead>Classificação</TableHead><TableHead className="text-right">Ficha</TableHead></TableRow>
          </TableHeader>
          <TableBody>
            {itens.map((p) => (
              <TableRow key={p.id}>
                <TableCell className="font-medium">{p.nome}</TableCell>
                <TableCell>{p.cnpj ?? '—'}</TableCell>
                <TableCell>{p.estado ?? '—'}</TableCell>
                <TableCell><Badge variant={p.homologado ? 'default' : 'outline'}>{p.homologado ? 'Homologado' : 'Não homologado'}</Badge></TableCell>
                <TableCell>{p.scoreGeral === null ? '—' : p.scoreGeral.toLocaleString('pt-BR', { maximumFractionDigits: 1 })}</TableCell>
                <TableCell>{p.classificacao ?? '—'}</TableCell>
                <TableCell className="text-right"><Button size="sm" variant="outline" onClick={() => onAbrirFicha(p.id)}>Abrir</Button></TableCell>
              </TableRow>
            ))}
          </TableBody>
        </Table>
      )}

      <div className="flex items-center justify-between text-sm text-muted-foreground">
        <span>{total.toLocaleString('pt-BR')} resultado(s) · {BUSCA_TAMANHO_PAGINA} por página</span>
        <div className="flex items-center gap-2">
          <Button size="sm" variant="outline" disabled={filtros.pagina === 0 || busca.isFetching} onClick={() => setFiltros((f) => ({ ...f, pagina: f.pagina - 1 }))} aria-label="Página anterior"><ChevronLeft className="h-4 w-4" /></Button>
          <span>Página {filtros.pagina + 1} de {paginas}</span>
          <Button size="sm" variant="outline" disabled={filtros.pagina + 1 >= paginas || busca.isFetching} onClick={() => setFiltros((f) => ({ ...f, pagina: f.pagina + 1 }))} aria-label="Próxima página"><ChevronRight className="h-4 w-4" /></Button>
        </div>
      </div>
    </div>
  );
}
