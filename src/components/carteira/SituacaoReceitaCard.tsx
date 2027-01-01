import { useState } from 'react';
import { Link } from 'react-router-dom';
import { AlertTriangle } from 'lucide-react';
import { Button } from '@/components/ui/button';
import { Card, CardContent, CardDescription, CardHeader, CardTitle } from '@/components/ui/card';
import { Input } from '@/components/ui/input';
import { TAMANHO_PAGINA_RECEITA, useCarteiraReceita, useCnpjNovo, useDecidirReceita, type AcaoReceita } from '@/hooks/useCarteiraReceita';
import { SeloReceita } from './SeloReceita';

type Linha = NonNullable<ReturnType<typeof useCarteiraReceita>['data']>[number];
const ACAO_TEXTO: Record<string, string> = { manter: 'Mantido', novo_cnpj: 'Trocou de CNPJ', sair: 'Fora da carteira', devolver: 'Devolvido' };

function ProcurarCnpj({ linha, motivo }: { linha: Linha; motivo: string }) {
  const achados = useCnpjNovo(linha.customer_id);
  const decidir = useDecidirReceita();
  if (achados.isLoading) return <p className="text-muted-foreground">Procurando a empresa com outro CNPJ...</p>;
  if (achados.isError) {
    return (
      <p role="alert" className="text-destructive">
        Não foi possível procurar. <Button size="sm" variant="link" onClick={() => void achados.refetch()}>Tentar de novo</Button>
      </p>
    );
  }
  if (!achados.data?.length) return <p>Nenhuma empresa ativa parecida por aqui. Pergunte ao cliente se o CNPJ mudou.</p>;
  return (
    <ul className="divide-y">
      {achados.data.map((e) => (
        <li key={e.company_id} className="flex flex-wrap items-center gap-2 py-2">
          <Link to={`/empresas/${e.company_id}`} target="_blank" className="font-medium text-primary hover:underline">{e.nome}</Link>
          {[e.cnpj, e.cidade, e.vendedor && `vendedor: ${e.vendedor}`, `por ${(e.por ?? []).join(', ')}`].filter(Boolean).map((t) => <span key={t} className="text-muted-foreground">{t}</span>)}
          <Button size="sm" variant="outline" className="ml-auto" disabled={decidir.isPending} aria-label={`${linha.nome} agora é ${e.nome}`}
            onClick={() => decidir.mutate({ customerId: linha.customer_id, acao: 'novo_cnpj', motivo: motivo.trim() || 'mesma empresa com CNPJ novo', novaEmpresaId: e.company_id })}>É esta</Button>
        </li>
      ))}
    </ul>
  );
}

function LinhaReceita({ linha, gestor }: { linha: Linha; gestor: boolean }) {
  const [aberto, setAberto] = useState(false);
  const [motivo, setMotivo] = useState('');
  const decidir = useDecidirReceita();
  const semMotivo = motivo.trim().length < 3 || decidir.isPending;
  const fazer = (acao: AcaoReceita) => decidir.mutate({ customerId: linha.customer_id, acao, motivo: motivo.trim() });

  return (
    <li className="space-y-2 py-3 text-sm">
      <div className="flex flex-wrap items-center gap-2">
        <Link to={`/empresas/${linha.company_id}`} className="font-medium hover:underline">{linha.nome ?? 'Empresa sem nome'}</Link>
        <SeloReceita cnpj={linha.cnpj} situacao={linha.situacao} data={linha.situacao_data} />
        {gestor && linha.vendedor && <span className="text-muted-foreground">vendedor: {linha.vendedor}</span>}
        {linha.acao && <span className="text-muted-foreground">{ACAO_TEXTO[linha.acao]}: {linha.acao_motivo}</span>}
        {linha.nova_empresa_id && <Link to={`/empresas/${linha.nova_empresa_id}`} className="text-primary hover:underline">{linha.nova_empresa ?? 'Abrir a nova'}</Link>}
        <Button size="sm" variant="outline" className="ml-auto" aria-expanded={aberto} onClick={() => setAberto(!aberto)} aria-label={`Resolver ${linha.nome ?? 'empresa'}`}>Resolver</Button>
      </div>
      {aberto && (
        <div className="space-y-2 rounded-md border p-3">
          {linha.acao !== 'sair' && <ProcurarCnpj linha={linha} motivo={motivo} />}
          <div className="flex flex-wrap items-center gap-2">
            <Input className="min-w-64 flex-1" aria-label={`Motivo para ${linha.nome ?? 'a empresa'}`} placeholder="Motivo" maxLength={500} value={motivo} onChange={(e) => setMotivo(e.target.value)} />
            {linha.acao === 'sair' ? (
              gestor && <Button size="sm" disabled={semMotivo} onClick={() => fazer('devolver')}>Devolver ao vendedor</Button>
            ) : (
              <>
                <Button size="sm" disabled={semMotivo} onClick={() => fazer('manter')}>Manter na carteira</Button>
                {gestor && <Button size="sm" variant="destructive" disabled={semMotivo} onClick={() => fazer('sair')}>Tirar da carteira</Button>}
              </>
            )}
          </div>
        </div>
      )}
    </li>
  );
}

/** Clientes baixados, inaptos, suspensos ou nulos na Receita. Ninguém sai da carteira sem uma pessoa decidir. */
export function SituacaoReceitaCard({ visaoGestor }: { visaoGestor: boolean }) {
  const [pendentes, setPendentes] = useState(true);
  const [pagina, setPagina] = useState(0);
  const { data: linhas = [], isError, isLoading, refetch } = useCarteiraReceita(pendentes, pagina);
  const total = linhas[0]?.total ?? 0;
  const paginas = Math.max(1, Math.ceil(total / TAMANHO_PAGINA_RECEITA));
  if (isLoading || (!isError && pendentes && pagina === 0 && linhas.length === 0)) return null;

  return (
    <Card id="receita">
      <CardHeader className="pb-3">
        <CardTitle className="flex items-center gap-2 text-base"><AlertTriangle className="h-4 w-4 text-warning" /> Não estão ativos na Receita{total > 0 && ` (${total.toLocaleString('pt-BR')})`}</CardTitle>
        <CardDescription>
          Antes de vender, veja se a empresa trocou de CNPJ. {visaoGestor ? 'Tirar da carteira é decisão sua, e dá para devolver.' : 'Só o gestor tira um cliente da carteira.'}
        </CardDescription>
      </CardHeader>
      <CardContent>
        {isError ? (
          <div role="alert" className="flex items-center justify-between gap-2 text-sm text-destructive">
            <span>Não foi possível carregar esta lista.</span>
            <Button size="sm" variant="outline" onClick={() => void refetch()}>Tentar novamente</Button>
          </div>
        ) : (
          <ul className="divide-y">{linhas.map((l) => <LinhaReceita key={l.customer_id} linha={l} gestor={visaoGestor} />)}</ul>
        )}
        <div className="mt-3 flex flex-wrap items-center justify-between gap-2 text-xs text-muted-foreground">
          <Button size="sm" variant="ghost" onClick={() => { setPendentes(!pendentes); setPagina(0); }}>{pendentes ? 'Ver também os já decididos' : 'Ver só os que faltam'}</Button>
          <span className="flex items-center gap-2">
            <Button size="sm" variant="outline" disabled={pagina === 0} onClick={() => setPagina(pagina - 1)}>Anterior</Button>
            Página {pagina + 1} de {paginas}
            <Button size="sm" variant="outline" disabled={pagina + 1 >= paginas} onClick={() => setPagina(pagina + 1)}>Próxima</Button>
          </span>
        </div>
      </CardContent>
    </Card>
  );
}
