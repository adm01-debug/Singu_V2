import { useState, type FormEvent } from 'react';
import { Link } from 'react-router-dom';
import { Building2, Plus, Search } from 'lucide-react';
import { Badge } from '@/components/ui/badge';
import { Button } from '@/components/ui/button';
import { Card, CardContent, CardDescription, CardHeader, CardTitle } from '@/components/ui/card';
import { Input } from '@/components/ui/input';
import { cn } from '@/lib/utils';
import { usePesquisaExistencia } from '@/hooks/useMinhaCarteira';
import { VEREDITO_TEXTO, mensagemErroCarteira, type TomSelo } from '@/lib/carteiraTextos';

const TOM_BORDA: Record<TomSelo, string> = {
  neutro: 'border-border',
  sucesso: 'border-success/40',
  atencao: 'border-warning/40',
  perigo: 'border-destructive/40',
  info: 'border-info/40',
};

const formatarCnpj = (d: string) =>
  d.length === 14 ? `${d.slice(0, 2)}.${d.slice(2, 5)}.${d.slice(5, 8)}/${d.slice(8, 12)}-${d.slice(12)}` : d;

/**
 * Pesquisa de existência: o vendedor descobre se a empresa já está no Singu e com quem, sem ver os
 * dados de empresa que não é dele (só o veredito). Cada consulta fica registrada para o gestor.
 */
export function PesquisaExistenciaCard() {
  const [termo, setTermo] = useState('');
  const pesquisa = usePesquisaExistencia();
  const resposta = pesquisa.data;

  const enviar = (e: FormEvent) => {
    e.preventDefault();
    if (termo.trim()) pesquisa.mutate(termo.trim());
  };

  return (
    <Card>
      <CardHeader className="pb-3">
        <CardTitle className="flex items-center gap-2 text-base"><Search className="h-4 w-4" /> A empresa já existe?</CardTitle>
        <CardDescription>
          Pesquise pelo CNPJ ou por pelo menos 4 letras do nome antes de cadastrar. Mostramos só se a empresa
          está livre, é sua, é de outro vendedor, está sem responsável ou fora do perfil.
        </CardDescription>
      </CardHeader>
      <CardContent className="space-y-3">
        <form onSubmit={enviar} className="flex flex-col gap-2 sm:flex-row" role="search">
          <Input
            value={termo}
            onChange={(e) => setTermo(e.target.value)}
            placeholder="CNPJ (só números ou formatado) ou nome da empresa"
            aria-label="CNPJ ou nome da empresa"
            maxLength={120}
          />
          <Button type="submit" disabled={pesquisa.isPending || termo.trim().length === 0}>
            <Search className="mr-1.5 h-4 w-4" /> {pesquisa.isPending ? 'Pesquisando…' : 'Pesquisar'}
          </Button>
        </form>

        {pesquisa.isError && (
          <p role="alert" className="text-sm text-destructive">Não foi possível pesquisar agora. Tente de novo.</p>
        )}

        {resposta?.status === 'error' && (
          <p role="alert" className="text-sm text-destructive">{mensagemErroCarteira(resposta.code, resposta.message)}</p>
        )}

        {resposta?.status === 'success' && (
          <div className="space-y-2" aria-live="polite">
            {resposta.tipo === 'CNPJ' && resposta.cnpj && (
              <p className="text-xs text-muted-foreground">CNPJ pesquisado: {formatarCnpj(resposta.cnpj)}</p>
            )}
            {resposta.tipo === 'NOME' && resposta.resultados.length > 1 && (
              <p className="text-xs text-muted-foreground">
                {resposta.resultados.length} empresas parecidas (no máximo 5). Para ter certeza, pesquise pelo CNPJ.
              </p>
            )}
            {resposta.resultados.map((r, i) => {
              const v = VEREDITO_TEXTO[r.veredito];
              return (
                <div key={`${r.veredito}-${r.company_id ?? i}`} className={cn('flex flex-wrap items-center justify-between gap-2 rounded-lg border px-3 py-2', TOM_BORDA[v.tom])}>
                  <div className="min-w-0">
                    <div className="flex items-center gap-2">
                      <Badge variant="outline">{v.titulo}</Badge>
                      {r.veredito === 'SUA' && r.nome && <span className="truncate text-sm font-medium">{r.nome}</span>}
                    </div>
                    <p className="mt-1 text-xs text-muted-foreground">{v.descricao}</p>
                  </div>
                  {r.veredito === 'SUA' && r.company_id && (
                    <Button asChild size="sm" variant="outline">
                      <Link to={`/empresas/${r.company_id}`}><Building2 className="mr-1.5 h-4 w-4" /> Abrir ficha</Link>
                    </Button>
                  )}
                  {r.veredito === 'NAO_CADASTRADA' && (
                    <Button asChild size="sm">
                      <Link to="/empresas?novo=1"><Plus className="mr-1.5 h-4 w-4" /> Cadastrar na minha carteira</Link>
                    </Button>
                  )}
                </div>
              );
            })}
          </div>
        )}
      </CardContent>
    </Card>
  );
}
