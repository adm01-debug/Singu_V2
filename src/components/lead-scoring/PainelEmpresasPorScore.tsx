import { useState } from 'react';
import { Link } from 'react-router-dom';
import { AlertTriangle, Building2 } from 'lucide-react';
import { Alert, AlertDescription } from '@/components/ui/alert';
import { Badge } from '@/components/ui/badge';
import { Card, CardContent, CardDescription, CardHeader, CardTitle } from '@/components/ui/card';
import { Skeleton } from '@/components/ui/skeleton';
import { Table, TableBody, TableCell, TableHead, TableHeader, TableRow } from '@/components/ui/table';
import { Tabs, TabsList, TabsTrigger } from '@/components/ui/tabs';
import { parseApiError } from '@/lib/errorMessages';
import {
  GRADES_EMPRESA,
  useDistribuicaoGradeEmpresas,
  useEmpresasPorScore,
  type GradeEmpresa,
} from '@/hooks/useEmpresasPorScore';

const numero = (v: number) => v.toLocaleString('pt-BR');

const data = (v: string | null) => (v ? new Date(v).toLocaleDateString('pt-BR') : '—');

const FAIXA_GRADE: Record<string, string> = {
  A: '80 a 100',
  B: '60 a 79',
  C: '40 a 59',
  D: '20 a 39',
  F: 'abaixo de 20',
};

function corGrade(grade: string) {
  if (grade === 'A') return 'bg-success/10 text-success border-success/30';
  if (grade === 'B') return 'bg-primary/10 text-primary border-primary/30';
  if (grade === 'C') return 'bg-warning/10 text-warning border-warning/30';
  return 'bg-destructive/10 text-destructive border-destructive/30';
}

export function PainelEmpresasPorScore() {
  const [grade, setGrade] = useState<GradeEmpresa | 'todas'>('todas');
  const distribuicao = useDistribuicaoGradeEmpresas();
  const empresas = useEmpresasPorScore(grade, 50);

  const contagem: Record<GradeEmpresa, number> = {
    A: distribuicao.data?.grade_a ?? 0,
    B: distribuicao.data?.grade_b ?? 0,
    C: distribuicao.data?.grade_c ?? 0,
    D: distribuicao.data?.grade_d ?? 0,
    F: distribuicao.data?.grade_f ?? 0,
  };

  return (
    <Card>
      <CardHeader>
        <CardTitle className="flex items-center gap-2 text-base">
          <Building2 className="h-4 w-4 text-primary" />
          Empresas por score
        </CardTitle>
        <CardDescription>
          Pontuação da base cadastral de empresas ativas — dimensão distinta do score por contato acima
        </CardDescription>
      </CardHeader>
      <CardContent className="space-y-4">
        {distribuicao.isLoading ? (
          <Skeleton className="h-24 w-full" />
        ) : distribuicao.isError ? (
          <Alert variant="destructive">
            <AlertTriangle className="h-4 w-4" />
            <AlertDescription>{parseApiError(distribuicao.error as Error)}</AlertDescription>
          </Alert>
        ) : (
          <div className="flex flex-wrap items-center gap-3">
            <div>
              <p className="text-xs text-muted-foreground">Empresas ativas</p>
              <p className="text-2xl font-bold tabular-nums">{numero(distribuicao.data?.total ?? 0)}</p>
            </div>
            <div>
              <p className="text-xs text-muted-foreground">Score médio</p>
              <p className="text-2xl font-bold tabular-nums">{distribuicao.data?.avg_score ?? 0}</p>
            </div>
            <div className="flex flex-wrap gap-2">
              {GRADES_EMPRESA.map((g) => (
                <Badge key={g} variant="outline" className={corGrade(g)}>
                  {g} ({FAIXA_GRADE[g]}): {numero(contagem[g])}
                </Badge>
              ))}
            </div>
          </div>
        )}

        <Tabs value={grade} onValueChange={(v) => setGrade(v as GradeEmpresa | 'todas')}>
          <TabsList className="h-8">
            <TabsTrigger value="todas" className="text-xs">
              Todas
            </TabsTrigger>
            {GRADES_EMPRESA.map((g) => (
              <TabsTrigger key={g} value={g} className="text-xs">
                {g}
              </TabsTrigger>
            ))}
          </TabsList>
        </Tabs>

        {empresas.isLoading ? (
          <Skeleton className="h-40 w-full" />
        ) : empresas.isError ? (
          <Alert variant="destructive">
            <AlertTriangle className="h-4 w-4" />
            <AlertDescription>{parseApiError(empresas.error as Error)}</AlertDescription>
          </Alert>
        ) : (empresas.data ?? []).length === 0 ? (
          <p className="text-sm text-muted-foreground">Nenhuma empresa nesta grade.</p>
        ) : (
          <Table>
            <TableHeader>
              <TableRow>
                <TableHead>Empresa</TableHead>
                <TableHead className="text-right">Score</TableHead>
                <TableHead>Grade</TableHead>
                <TableHead>Cliente</TableHead>
                <TableHead className="text-right">Última interação</TableHead>
              </TableRow>
            </TableHeader>
            <TableBody>
              {(empresas.data ?? []).map((e) => (
                <TableRow key={e.company_id}>
                  <TableCell className="font-medium">
                    <Link to={`/empresas/${e.company_id}`} className="hover:underline">
                      {e.nome_crm ?? 'Sem nome'}
                    </Link>
                  </TableCell>
                  <TableCell className="text-right tabular-nums">{e.lead_score}</TableCell>
                  <TableCell>
                    <Badge variant="outline" className={corGrade(e.grade)}>
                      {e.grade}
                    </Badge>
                  </TableCell>
                  <TableCell>{e.is_customer ? 'Sim' : 'Não'}</TableCell>
                  <TableCell className="text-right">{data(e.last_interaction)}</TableCell>
                </TableRow>
              ))}
            </TableBody>
          </Table>
        )}
      </CardContent>
    </Card>
  );
}
