import { Card, CardContent } from '@/components/ui/card';
import { RpcResultTable } from '@/components/admin/rpc-catalog/RpcResultTable';
import { ResultadoObjeto } from '@/components/relatorios/ResultadoObjeto';

const isObj = (v: unknown): v is Record<string, unknown> => v !== null && typeof v === 'object' && !Array.isArray(v);

/** Mostra o retorno de uma rotina: número vira destaque, lista vira tabela, objeto vira cartões. */
export function ResultadoRotina({ nome, resultado, ms }: { nome: string; resultado: unknown; ms: number }) {
  if (Array.isArray(resultado)) {
    return <RpcResultTable nome={nome} rows={resultado.filter(isObj)} ms={ms} />;
  }
  if (isObj(resultado)) return <ResultadoObjeto nome={nome} dado={resultado} ms={ms} />;
  return (
    <Card>
      <CardContent className="flex items-baseline justify-between p-4">
        <span className="text-sm text-muted-foreground">Registros afetados ou encontrados</span>
        <span className="text-2xl font-bold">{typeof resultado === 'number' ? resultado.toLocaleString('pt-BR') : String(resultado ?? '—')}</span>
      </CardContent>
    </Card>
  );
}
