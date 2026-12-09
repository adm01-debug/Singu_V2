import { Loader2, Stethoscope } from 'lucide-react';
import { Badge } from '@/components/ui/badge';
import { Button } from '@/components/ui/button';
import { Card, CardContent, CardDescription, CardHeader, CardTitle } from '@/components/ui/card';
import { Table, TableBody, TableCell, TableHead, TableHeader, TableRow } from '@/components/ui/table';
import { classificarStatus, resumirDiagnostico, useDiagnosticoFunctions, type SituacaoItem } from '@/hooks/useRodizioAcoes';

const BADGE: Record<SituacaoItem, { variant: 'success' | 'warning' | 'destructive'; texto: string }> = {
  ok: { variant: 'success', texto: 'OK' },
  atencao: { variant: 'warning', texto: 'Atenção' },
  falha: { variant: 'destructive', texto: 'Falta' },
};

export function DiagnosticoFuncoesCard() {
  const diag = useDiagnosticoFunctions();
  const itens = diag.data ?? [];
  const resumo = resumirDiagnostico(itens);

  return (
    <Card>
      <CardHeader>
        <CardTitle className="flex items-center gap-2 text-base"><Stethoscope className="h-4 w-4" /> Diagnóstico de funções do banco</CardTitle>
        <CardDescription>
          Confere se as funções e gatilhos de normalização de telefone, e-mail e datas existem e se os dados já estão normalizados. Somente leitura; pode levar alguns segundos.
        </CardDescription>
      </CardHeader>
      <CardContent className="space-y-3">
        <Button size="sm" onClick={() => { void diag.refetch(); }} disabled={diag.isFetching}>
          {diag.isFetching ? <Loader2 className="mr-1 h-4 w-4 animate-spin" /> : <Stethoscope className="mr-1 h-4 w-4" />}Executar diagnóstico
        </Button>
        {diag.isError && <p className="text-sm text-destructive">Não foi possível executar o diagnóstico. Tente novamente em instantes.</p>}
        {diag.isSuccess && itens.length === 0 && <p className="text-sm text-muted-foreground">O diagnóstico não retornou itens.</p>}
        {itens.length > 0 && (
          <>
            <div className="flex flex-wrap gap-2 text-xs" aria-label="Resumo">
              <Badge variant="outline">{resumo.total} verificações</Badge>
              <Badge variant="success">{resumo.ok} OK</Badge>
              {resumo.atencao > 0 && <Badge variant="warning">{resumo.atencao} com atenção</Badge>}
              {resumo.falha > 0 && <Badge variant="destructive">{resumo.falha} faltando</Badge>}
            </div>
            <Table>
              <TableHeader><TableRow><TableHead>Categoria</TableHead><TableHead>Item</TableHead><TableHead>Situação</TableHead><TableHead>Detalhes</TableHead></TableRow></TableHeader>
              <TableBody>
                {itens.map((i) => {
                  const b = BADGE[classificarStatus(i.status)];
                  return (
                    <TableRow key={`${i.categoria}-${i.item}`}>
                      <TableCell>{i.categoria}</TableCell><TableCell className="font-medium">{i.item}</TableCell>
                      <TableCell><Badge variant={b.variant}>{b.texto}</Badge></TableCell><TableCell className="text-muted-foreground">{i.detalhes}</TableCell>
                    </TableRow>
                  );
                })}
              </TableBody>
            </Table>
          </>
        )}
      </CardContent>
    </Card>
  );
}
