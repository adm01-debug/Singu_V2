import { AlertTriangle, CheckCircle2 } from 'lucide-react';
import { Link } from 'react-router-dom';
import { Alert, AlertDescription } from '@/components/ui/alert';
import { Card, CardContent, CardDescription, CardHeader, CardTitle } from '@/components/ui/card';
import { Skeleton } from '@/components/ui/skeleton';
import { Table, TableBody, TableCell, TableHead, TableHeader, TableRow } from '@/components/ui/table';
import { parseApiError } from '@/lib/errorMessages';
import { useContatosSemEmpresa, useEmpresasSemCnpj } from '@/hooks/usePendenciasCadastro';
import { useTriagemCadastros } from '@/hooks/useTriagemCadastros';
import { JuncoesRecentes } from './JuntarPendente';
import { TriagemFila } from './TriagemFila';

const LIMITE = 20;

const data = (v: string) => new Date(v).toLocaleDateString('pt-BR');

function Fila({
  titulo,
  descricao,
  carregando,
  erro,
  vazio,
  children,
}: {
  titulo: string;
  descricao: string;
  carregando: boolean;
  erro: Error | null;
  vazio: boolean;
  children: React.ReactNode;
}) {
  return (
    <Card>
      <CardHeader>
        <CardTitle>{titulo}</CardTitle>
        <CardDescription>{descricao}</CardDescription>
      </CardHeader>
      <CardContent>
        {carregando ? (
          <Skeleton className="h-24 w-full" />
        ) : erro ? (
          <Alert variant="destructive">
            <AlertTriangle className="h-4 w-4" />
            <AlertDescription>{parseApiError(erro)}</AlertDescription>
          </Alert>
        ) : vazio ? (
          <Alert>
            <CheckCircle2 className="h-4 w-4" />
            <AlertDescription>Nada pendente aqui.</AlertDescription>
          </Alert>
        ) : (
          children
        )}
      </CardContent>
    </Card>
  );
}

export function PendenciasPanel() {
  const triagem = useTriagemCadastros(LIMITE);
  const contatos = useContatosSemEmpresa(LIMITE);
  const empresas = useEmpresasSemCnpj(LIMITE);

  return (
    <div className="space-y-6">
      <Fila
        titulo="Chegaram sozinhos"
        descricao={`Pessoas que escreveram ou ligaram sem ter cadastro. Confira o papel e a empresa (até ${LIMITE} por vez)`}
        carregando={triagem.isLoading}
        erro={triagem.isError ? (triagem.error as Error) : null}
        vazio={(triagem.data ?? []).length === 0}
      >
        <TriagemFila itens={triagem.data ?? []} />
      </Fila>
      <JuncoesRecentes />

      <Fila
        titulo="Contatos sem empresa"
        descricao={`Pessoas cadastradas sem vínculo com nenhuma empresa (até ${LIMITE} mais recentes)`}
        carregando={contatos.isLoading}
        erro={contatos.isError ? (contatos.error as Error) : null}
        vazio={(contatos.data ?? []).length === 0}
      >
        <Table>
          <TableHeader>
            <TableRow>
              <TableHead>Pessoa</TableHead>
              <TableHead className="text-right">Cadastrada em</TableHead>
            </TableRow>
          </TableHeader>
          <TableBody>
            {(contatos.data ?? []).map((c) => (
              <TableRow key={c.contact_id}>
                <TableCell>
                  <Link className="underline-offset-2 hover:underline" to={`/contatos/${c.contact_id}`}>
                    {c.nome ?? 'Sem nome'}
                  </Link>
                </TableCell>
                <TableCell className="text-right">{data(c.created_at)}</TableCell>
              </TableRow>
            ))}
          </TableBody>
        </Table>
      </Fila>

      <Fila
        titulo="Empresas sem CNPJ"
        descricao={`Empresas que não podem ser enriquecidas nem conferidas na Receita (até ${LIMITE} mais recentes)`}
        carregando={empresas.isLoading}
        erro={empresas.isError ? (empresas.error as Error) : null}
        vazio={(empresas.data ?? []).length === 0}
      >
        <Table>
          <TableHeader>
            <TableRow>
              <TableHead>Empresa</TableHead>
              <TableHead>Situação</TableHead>
              <TableHead className="text-right">Cadastrada em</TableHead>
            </TableRow>
          </TableHeader>
          <TableBody>
            {(empresas.data ?? []).map((e) => (
              <TableRow key={e.company_id}>
                <TableCell>
                  <Link className="underline-offset-2 hover:underline" to={`/empresas/${e.company_id}`}>
                    {e.nome ?? 'Sem nome'}
                  </Link>
                </TableCell>
                <TableCell>{e.status ?? '—'}</TableCell>
                <TableCell className="text-right">{data(e.created_at)}</TableCell>
              </TableRow>
            ))}
          </TableBody>
        </Table>
      </Fila>
    </div>
  );
}
