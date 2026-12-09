import { useState, type ChangeEvent } from 'react';
import { toast } from 'sonner';
import { Upload } from 'lucide-react';
import { Badge } from '@/components/ui/badge';
import { Button } from '@/components/ui/button';
import { Card, CardContent, CardDescription, CardHeader, CardTitle } from '@/components/ui/card';
import { Input } from '@/components/ui/input';
import { Label } from '@/components/ui/label';
import { Select, SelectContent, SelectItem, SelectTrigger, SelectValue } from '@/components/ui/select';
import { Skeleton } from '@/components/ui/skeleton';
import { ENTITIES, type EntityKey } from '@/lib/reports/reportEngine';
import { useCriarTrabalhoImportacao, useTrabalhosImportacao } from '@/hooks/useCampanhasERelatorios';
import {
  ENTIDADES_IMPORTACAO,
  ErroDeRegra,
  LIMITES,
  analisarCsv,
  sugerirMapeamento,
  type AnaliseCsv,
} from '@/hooks/relatoriosAgendadosRegras';

const IGNORAR = '__ignorar__';
const TAMANHO_MAXIMO_BYTES = 10 * 1024 * 1024;
const STATUS: Record<string, string> = {
  pending: 'Na fila', validating: 'Validando', importing: 'Importando', completed: 'Concluída', failed: 'Falhou',
};

export function ImportacaoCard() {
  const criar = useCriarTrabalhoImportacao();
  const jobs = useTrabalhosImportacao();
  const [nome, setNome] = useState('');
  const [entidade, setEntidade] = useState<EntityKey>('companies');
  const [arquivo, setArquivo] = useState('');
  const [analise, setAnalise] = useState<AnaliseCsv | null>(null);
  const [mapa, setMapa] = useState<Record<string, string>>({});

  const campos = ENTITIES[entidade].fields;

  const aoEscolherArquivo = async (ev: ChangeEvent<HTMLInputElement>) => {
    const arq = ev.target.files?.[0];
    ev.target.value = '';
    if (!arq) return;
    if (arq.size > TAMANHO_MAXIMO_BYTES) {
      toast.error('O arquivo passa de 10 MB.');
      return;
    }
    try {
      const resultado = analisarCsv(await arq.text());
      setAnalise(resultado);
      setArquivo(arq.name);
      setMapa(sugerirMapeamento(resultado.cabecalho, campos));
      if (!nome) setNome(arq.name.replace(/\.[^.]+$/, ''));
    } catch (e) {
      setAnalise(null);
      setArquivo('');
      toast.error(e instanceof ErroDeRegra ? e.message : 'Não foi possível ler o arquivo.');
    }
  };

  const trocarEntidade = (e: EntityKey) => {
    setEntidade(e);
    if (analise) setMapa(sugerirMapeamento(analise.cabecalho, ENTITIES[e].fields));
  };

  const enviar = () => {
    criar.mutate(
      { nome, entidade, arquivo, totalLinhas: analise?.totalLinhas ?? 0, mapeamento: mapa },
      { onSuccess: () => { setNome(''); setArquivo(''); setAnalise(null); setMapa({}); } },
    );
  };

  return (
    <Card>
      <CardHeader>
        <CardTitle className="flex items-center gap-2 text-base">
          <Upload className="h-4 w-4" aria-hidden /> Registrar importação de CSV
        </CardTitle>
        <CardDescription>
          Lê o cabeçalho e a contagem de linhas do arquivo no seu navegador e registra o trabalho na fila com o mapeamento
          de colunas. O arquivo não é enviado e as linhas não são importadas por esta tela.
        </CardDescription>
      </CardHeader>
      <CardContent className="space-y-4">
        <div className="grid gap-4 sm:grid-cols-2">
          <div className="space-y-1.5">
            <Label htmlFor="im-nome">Nome da importação</Label>
            <Input id="im-nome" value={nome} maxLength={LIMITES.nome} onChange={(e) => setNome(e.target.value)} />
          </div>
          <div className="space-y-1.5">
            <Label>Tipo de dado</Label>
            <Select value={entidade} onValueChange={(v) => trocarEntidade(v as EntityKey)}>
              <SelectTrigger aria-label="Tipo de dado"><SelectValue /></SelectTrigger>
              <SelectContent>
                {ENTIDADES_IMPORTACAO.map((k) => <SelectItem key={k} value={k}>{ENTITIES[k].label}</SelectItem>)}
              </SelectContent>
            </Select>
          </div>
        </div>
        <div className="space-y-1.5">
          <Label htmlFor="im-arquivo">Arquivo CSV (até 10 MB)</Label>
          <Input id="im-arquivo" type="file" accept=".csv,text/csv" onChange={(e) => void aoEscolherArquivo(e)} />
          {analise && (
            <p className="text-xs text-muted-foreground">
              {arquivo}: {analise.totalLinhas.toLocaleString('pt-BR')} linha(s) de dados, {analise.cabecalho.length} coluna(s).
            </p>
          )}
        </div>
        {analise && (
          <div className="space-y-2">
            <Label>Mapeamento das colunas</Label>
            {analise.cabecalho.map((coluna) => (
              <div key={coluna} className="grid items-center gap-2 sm:grid-cols-2">
                <span className="truncate text-sm">{coluna}</span>
                <Select
                  value={mapa[coluna] ?? IGNORAR}
                  onValueChange={(v) => setMapa((m) => ({ ...m, [coluna]: v === IGNORAR ? '' : v }))}
                >
                  <SelectTrigger aria-label={`Campo para a coluna ${coluna}`}><SelectValue /></SelectTrigger>
                  <SelectContent>
                    <SelectItem value={IGNORAR}>Ignorar coluna</SelectItem>
                    {campos.map((c) => <SelectItem key={c.key} value={c.key}>{c.label}</SelectItem>)}
                  </SelectContent>
                </Select>
              </div>
            ))}
          </div>
        )}
        <Button onClick={enviar} disabled={criar.isPending || !analise}>
          {criar.isPending ? 'Registrando...' : 'Registrar importação'}
        </Button>
        <div className="space-y-2 border-t pt-4">
          <h3 className="text-sm font-medium">Minhas importações</h3>
          {jobs.isLoading && <Skeleton className="h-12 w-full" />}
          {jobs.isError && <p className="text-sm text-destructive">Não foi possível carregar as importações.</p>}
          {jobs.data?.length === 0 && <p className="text-sm text-muted-foreground">Nenhuma importação registrada.</p>}
          {jobs.data?.map((j) => (
            <div key={j.id} className="flex items-center justify-between rounded-md border p-3 text-sm">
              <div className="min-w-0">
                <p className="truncate font-medium">{j.name}</p>
                <p className="text-xs text-muted-foreground">
                  {j.entity_type} · {j.file_name ?? 'sem arquivo'} · {j.processed_rows ?? 0}/{j.total_rows ?? 0} linhas
                </p>
              </div>
              <Badge variant="secondary">{STATUS[j.status ?? 'pending'] ?? j.status}</Badge>
            </div>
          ))}
        </div>
      </CardContent>
    </Card>
  );
}
