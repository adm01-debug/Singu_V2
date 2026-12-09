import { Download } from 'lucide-react';
import { Button } from '@/components/ui/button';
import { Card, CardContent } from '@/components/ui/card';
import { RpcResultTable } from '@/components/admin/rpc-catalog/RpcResultTable';
import { toRows } from '@/hooks/useRpcCatalog';
import { exportToCSV } from '@/lib/export-utils';

const LABEL = (k: string) => k.replace(/_/g, ' ').replace(/^./, (c) => c.toUpperCase());
const isPlain = (v: unknown): v is Record<string, unknown> => v !== null && typeof v === 'object' && !Array.isArray(v);

/** Formata números com separador de milhar; o resto vira texto. */
function fmt(v: unknown): string {
  if (v === null || v === undefined) return '—';
  if (typeof v === 'number') return v.toLocaleString('pt-BR', { maximumFractionDigits: 2 });
  if (typeof v === 'boolean') return v ? 'Sim' : 'Não';
  return String(v);
}

/**
 * Resposta em forma de objeto: valores simples viram cartões; listas de objetos viram
 * tabelas; objetos aninhados viram uma seção com os mesmos critérios (1 nível).
 */
export function ResultadoObjeto({ nome, dado, ms }: { nome: string; dado: Record<string, unknown>; ms: number }) {
  const simples = Object.entries(dado).filter(([, v]) => !(v !== null && typeof v === 'object'));
  const listas = Object.entries(dado).filter(([, v]) => Array.isArray(v) && v.length > 0);
  const aninhados = Object.entries(dado).filter(([, v]) => isPlain(v));

  return (
    <div className="space-y-4">
      <div className="flex items-center justify-between">
        <p className="text-xs text-muted-foreground">{ms} ms</p>
        <Button size="sm" variant="outline" onClick={() => exportToCSV([dado], nome)}>
          <Download className="mr-1 h-4 w-4" /> Baixar CSV
        </Button>
      </div>
      {simples.length > 0 && (
        <div className="grid grid-cols-2 gap-2 sm:grid-cols-3 lg:grid-cols-4">
          {simples.map(([k, v]) => (
            <Card key={k}><CardContent className="p-3"><p className="text-lg font-semibold">{fmt(v)}</p><p className="text-xs text-muted-foreground">{LABEL(k)}</p></CardContent></Card>
          ))}
        </div>
      )}
      {aninhados.map(([k, v]) => (
        <div key={k} className="space-y-1">
          <p className="text-sm font-medium">{LABEL(k)}</p>
          <div className="grid grid-cols-2 gap-2 sm:grid-cols-3 lg:grid-cols-4">
            {Object.entries(v as Record<string, unknown>).map(([k2, v2]) => (
              <Card key={k2}><CardContent className="p-3"><p className="text-base font-semibold">{typeof v2 === 'object' && v2 !== null ? JSON.stringify(v2) : fmt(v2)}</p><p className="text-xs text-muted-foreground">{LABEL(k2)}</p></CardContent></Card>
            ))}
          </div>
        </div>
      ))}
      {listas.map(([k, v]) => (
        <div key={k} className="space-y-1">
          <p className="text-sm font-medium">{LABEL(k)}</p>
          <RpcResultTable nome={`${nome}_${k}`} rows={toRows(v)} ms={ms} />
        </div>
      ))}
    </div>
  );
}
