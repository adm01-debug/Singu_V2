import { Pencil, Trash2 } from 'lucide-react';
import { Button } from '@/components/ui/button';
import { Skeleton } from '@/components/ui/skeleton';
import { Table, TableBody, TableCell, TableHead, TableHeader, TableRow } from '@/components/ui/table';
import type { LinhaConsole } from '@/hooks/useConsoleDados';

const MAX_COLUNAS = 8;

function texto(v: unknown): string {
  if (v === null || v === undefined) return '—';
  const s = typeof v === 'object' ? JSON.stringify(v) : String(v);
  return s.length > 60 ? `${s.slice(0, 60)}…` : s;
}

interface Props {
  linhas: LinhaConsole[] | undefined;
  carregando: boolean;
  erro: boolean;
  onEditar: (l: LinhaConsole) => void;
  onApagar: (l: LinhaConsole) => void;
}

export function ResultadoTabela({ linhas, carregando, erro, onEditar, onApagar }: Props) {
  if (carregando) return <Skeleton className="h-32 w-full" />;
  if (erro) return <p role="alert" className="text-sm text-destructive">Não foi possível consultar a tabela. Confira os filtros e tente de novo.</p>;
  if (!linhas) return <p className="text-sm text-muted-foreground">Escolha a tabela e toque em Consultar.</p>;
  if (linhas.length === 0) return <p className="text-sm text-muted-foreground">Nenhuma linha encontrada com esses filtros.</p>;
  const colunas = Object.keys(linhas[0]).slice(0, MAX_COLUNAS);
  return (
    <div className="overflow-x-auto rounded-md border">
      <Table>
        <TableHeader>
          <TableRow>
            {colunas.map((c) => <TableHead key={c}>{c}</TableHead>)}
            <TableHead className="w-24 text-right">Ações</TableHead>
          </TableRow>
        </TableHeader>
        <TableBody>
          {linhas.map((l, i) => (
            <TableRow key={typeof l.id === 'string' ? l.id : i}>
              {colunas.map((c) => <TableCell key={c} className="max-w-[16rem] truncate">{texto(l[c])}</TableCell>)}
              <TableCell className="text-right">
                <Button size="icon" variant="ghost" aria-label="Editar linha" onClick={() => onEditar(l)}><Pencil className="h-4 w-4" /></Button>
                <Button size="icon" variant="ghost" aria-label="Apagar linha" onClick={() => onApagar(l)}><Trash2 className="h-4 w-4 text-destructive" /></Button>
              </TableCell>
            </TableRow>
          ))}
        </TableBody>
      </Table>
    </div>
  );
}
