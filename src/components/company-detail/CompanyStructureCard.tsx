import { useState } from 'react';
import { Network } from 'lucide-react';
import { Button } from '@/components/ui/button';
import { Card, CardContent, CardHeader, CardTitle } from '@/components/ui/card';
import { Label } from '@/components/ui/label';
import { Skeleton } from '@/components/ui/skeleton';
import { Select, SelectContent, SelectItem, SelectTrigger, SelectValue } from '@/components/ui/select';
import { FiltroRelatorio } from '@/components/relatorios/FiltroRelatorio';
import { useAcoesEstrutura, useEstruturaEmpresa, useGruposEconomicos, validarGrupo, validarMatriz } from '@/hooks/useCompanyStructure';

export function CompanyStructureCard({ companyId }: { companyId: string }) {
  const { data: estrutura, isLoading, isError, refetch } = useEstruturaEmpresa(companyId);
  const { data: grupos = [] } = useGruposEconomicos(true);
  const { vincularGrupo, definirFilial } = useAcoesEstrutura(companyId);
  const [grupo, setGrupo] = useState('');
  const [matriz, setMatriz] = useState('');
  const [chaveBusca, setChaveBusca] = useState(0);
  const [tocado, setTocado] = useState<'grupo' | 'matriz' | null>(null);

  const erroGrupo = tocado === 'grupo' ? validarGrupo(grupo, estrutura?.grupoId ?? null) : null;
  const erroMatriz = tocado === 'matriz' ? validarMatriz(companyId, matriz) : null;
  const nomeGrupoAtual = grupos.find((g) => g.id === estrutura?.grupoId)?.nome;

  const salvarGrupo = () => {
    setTocado('grupo');
    if (validarGrupo(grupo, estrutura?.grupoId ?? null)) return;
    vincularGrupo.mutate(grupo, { onSuccess: () => { setGrupo(''); setTocado(null); } });
  };
  const salvarMatriz = () => {
    setTocado('matriz');
    if (validarMatriz(companyId, matriz)) return;
    definirFilial.mutate(matriz, { onSuccess: () => { setMatriz(''); setChaveBusca((c) => c + 1); setTocado(null); } });
  };

  return (
    <Card>
      <CardHeader><CardTitle className="flex items-center gap-2 text-base"><Network className="h-4 w-4" /> Grupo econômico e matriz</CardTitle></CardHeader>
      <CardContent className="space-y-4">
        {isLoading && <Skeleton className="h-16 w-full" />}
        {isError && <p className="text-sm text-destructive">Não foi possível carregar a estrutura. <button className="underline" onClick={() => refetch()}>Tentar de novo</button></p>}
        {estrutura && (
          <p className="text-sm text-muted-foreground">
            Grupo atual: {nomeGrupoAtual ?? (estrutura.grupoId ? 'definido' : 'nenhum')} · {estrutura.matrizId ? 'é filial de outra empresa' : 'sem matriz definida'}
          </p>
        )}
        <div className="space-y-1">
          <Label>Vincular a um grupo econômico</Label>
          <div className="flex gap-2">
            <Select value={grupo} onValueChange={setGrupo}>
              <SelectTrigger className="max-w-xs"><SelectValue placeholder="Escolha o grupo" /></SelectTrigger>
              <SelectContent>{grupos.map((g) => <SelectItem key={g.id} value={g.id}>{g.nome}</SelectItem>)}</SelectContent>
            </Select>
            <Button size="sm" variant="outline" onClick={salvarGrupo} disabled={vincularGrupo.isPending}>Vincular</Button>
          </div>
          {erroGrupo && <p className="text-xs text-destructive">{erroGrupo}</p>}
        </div>
        <div className="space-y-1">
          <FiltroRelatorio key={chaveBusca} param={{ nome: 'matriz', rotulo: 'Definir como filial de', tipo: 'empresa' }} valor={matriz} onChange={setMatriz} />
          <div className="flex justify-end"><Button size="sm" variant="outline" onClick={salvarMatriz} disabled={definirFilial.isPending}>Definir matriz</Button></div>
          {erroMatriz && <p className="text-xs text-destructive">{erroMatriz}</p>}
        </div>
      </CardContent>
    </Card>
  );
}
