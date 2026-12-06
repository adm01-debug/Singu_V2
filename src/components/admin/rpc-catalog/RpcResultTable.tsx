import { Download } from 'lucide-react';
import { Button } from '@/components/ui/button';
import { Table, TableBody, TableCell, TableHead, TableHeader, TableRow } from '@/components/ui/table';
import { exportToCSV } from '@/lib/export-utils';

const LIMITE_LINHAS = 100;

interface Props {
  nome: string;
  rows: Array<Record<string, unknown>>;
  ms: number;
}

function celula(valor: unknown): string {
  if (valor === null || valor === undefined) return '—';
  if (typeof valor === 'object') return JSON.stringify(valor);
  return String(valor);
}

export function RpcResultTable({ nome, rows, ms }: Props) {
  if (rows.length === 0) {
    return (
      <div className="rounded-lg border border-dashed p-6 text-center text-sm text-muted-foreground">
        A função respondeu sem nenhuma linha ({ms} ms).
      </div>
    );
  }

  const colunas = Array.from(new Set(rows.flatMap((r) => Object.keys(r))));
  const visiveis = rows.slice(0, LIMITE_LINHAS);

  return (
    <div className="space-y-2">
      <div className="flex items-center justify-between gap-2">
        <p className="text-xs text-muted-foreground">
          {rows.length} linha(s) · {colunas.length} coluna(s) · {ms} ms
          {rows.length > LIMITE_LINHAS && ` · mostrando as ${LIMITE_LINHAS} primeiras`}
        </p>
        <Button size="sm" variant="outline" onClick={() => exportToCSV(rows, nome)}>
          <Download className="mr-1 h-4 w-4" /> Baixar CSV
        </Button>
      </div>

      <div className="max-h-[420px] overflow-auto rounded-lg border">
        <Table>
          <TableHeader>
            <TableRow>
              {colunas.map((c) => (
                <TableHead key={c} className="whitespace-nowrap font-mono text-xs">{c}</TableHead>
              ))}
            </TableRow>
          </TableHeader>
          <TableBody>
            {visiveis.map((row, i) => (
              <TableRow key={i}>
                {colunas.map((c) => (
                  <TableCell key={c} className="max-w-[320px] truncate text-xs" title={celula(row[c])}>
                    {celula(row[c])}
                  </TableCell>
                ))}
              </TableRow>
            ))}
          </TableBody>
        </Table>
      </div>
    </div>
  );
}
