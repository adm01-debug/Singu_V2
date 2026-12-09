import { useState } from 'react';
import { Network } from 'lucide-react';
import { Badge } from '@/components/ui/badge';
import { Button } from '@/components/ui/button';
import { Card, CardContent, CardDescription, CardHeader, CardTitle } from '@/components/ui/card';
import { Input } from '@/components/ui/input';
import { Label } from '@/components/ui/label';
import { Select, SelectContent, SelectItem, SelectTrigger, SelectValue } from '@/components/ui/select';
import { Skeleton } from '@/components/ui/skeleton';
import { Textarea } from '@/components/ui/textarea';
import { EmpresaPicker } from '@/components/carteira-lote/EmpresaPicker';
import { LIMITE_OBSERVACAO, PAPEIS_GRUPO, ROTULO_PAPEL_GRUPO, type PapelGrupo } from '@/hooks/carteiraLoteRegras';
import type { EmpresaLite } from '@/hooks/useCarteiraLote';
import {
  useAdicionarAoGrupo,
  useCriarGrupoEconomico,
  useGruposEconomicos,
  useMembrosGrupo,
} from '@/hooks/useEstruturaComercial';

function NovoGrupo() {
  const [nome, setNome] = useState('');
  const [descricao, setDescricao] = useState('');
  const [principal, setPrincipal] = useState<EmpresaLite | null>(null);
  const criar = useCriarGrupoEconomico();

  return (
    <div className="space-y-3">
      <h3 className="text-sm font-semibold">Criar grupo econômico</h3>
      <div className="space-y-1.5">
        <Label htmlFor="nome-grupo">Nome do grupo</Label>
        <Input id="nome-grupo" maxLength={120} value={nome} disabled={criar.isPending} onChange={(e) => setNome(e.target.value)} />
      </div>
      <div className="space-y-1.5">
        <Label htmlFor="desc-grupo">Descrição (opcional)</Label>
        <Textarea id="desc-grupo" rows={2} maxLength={LIMITE_OBSERVACAO} value={descricao} disabled={criar.isPending}
          onChange={(e) => setDescricao(e.target.value)} />
      </div>
      <EmpresaPicker rotulo="Empresa principal" valor={principal} onChange={setPrincipal} disabled={criar.isPending} />
      <Button type="button" disabled={criar.isPending || nome.trim().length < 3 || !principal}
        onClick={() =>
          criar.mutate(
            { nome, descricao, empresaPrincipalId: principal?.id ?? null },
            { onSuccess: () => { setNome(''); setDescricao(''); setPrincipal(null); } },
          )
        }>
        {criar.isPending ? 'Criando...' : 'Criar grupo'}
      </Button>
    </div>
  );
}

function IncluirNoGrupo() {
  const [grupoId, setGrupoId] = useState('');
  const [papel, setPapel] = useState<PapelGrupo>('member');
  const [empresa, setEmpresa] = useState<EmpresaLite | null>(null);
  const { data: grupos = [], isLoading, isError } = useGruposEconomicos();
  const { data: membros = [], isLoading: carregandoMembros } = useMembrosGrupo(grupoId || null);
  const adicionar = useAdicionarAoGrupo();
  const grupo = grupos.find((g) => g.id === grupoId);

  return (
    <div className="space-y-3">
      <h3 className="text-sm font-semibold">Incluir empresa em um grupo</h3>
      {isLoading && <Skeleton className="h-9" />}
      {isError && <p className="text-sm text-destructive">Erro ao carregar os grupos.</p>}
      {!isLoading && !isError && (
        <div className="space-y-1.5">
          <Label>Grupo</Label>
          <Select value={grupoId} onValueChange={setGrupoId} disabled={adicionar.isPending}>
            <SelectTrigger><SelectValue placeholder={grupos.length === 0 ? 'Nenhum grupo criado ainda' : 'Escolha o grupo'} /></SelectTrigger>
            <SelectContent>
              {grupos.map((g) => <SelectItem key={g.id} value={g.id}>{g.name} ({g.total_companies ?? 0})</SelectItem>)}
            </SelectContent>
          </Select>
        </div>
      )}
      {grupoId && (
        <div className="flex flex-wrap items-center gap-1.5 text-sm">
          <span className="text-muted-foreground">Membros:</span>
          {carregandoMembros && <Skeleton className="h-5 w-24" />}
          {!carregandoMembros && membros.length === 0 && <span className="text-muted-foreground">nenhum</span>}
          {membros.map((m) => (
            <Badge key={m.company_id ?? m.nome} variant={m.role === 'main' ? 'default' : 'secondary'}>
              {m.nome}{m.role === 'main' ? ' (principal)' : ''}
            </Badge>
          ))}
        </div>
      )}
      <EmpresaPicker rotulo="Empresa a incluir" valor={empresa} onChange={setEmpresa} disabled={adicionar.isPending} />
      <div className="space-y-1.5">
        <Label>Papel no grupo</Label>
        <Select value={papel} onValueChange={(v) => setPapel(v as PapelGrupo)} disabled={adicionar.isPending}>
          <SelectTrigger><SelectValue /></SelectTrigger>
          <SelectContent>
            {PAPEIS_GRUPO.map((p) => <SelectItem key={p} value={p}>{ROTULO_PAPEL_GRUPO[p]}</SelectItem>)}
          </SelectContent>
        </Select>
      </div>
      <Button type="button" disabled={adicionar.isPending || !grupoId || !empresa}
        onClick={() =>
          adicionar.mutate(
            { grupoId, empresaId: empresa?.id ?? null, papel, empresaPrincipalDoGrupoId: grupo?.main_company_id ?? null },
            { onSuccess: () => setEmpresa(null) },
          )
        }>
        {adicionar.isPending ? 'Incluindo...' : 'Incluir no grupo'}
      </Button>
    </div>
  );
}

/** Grupos econômicos: criação (empresa principal) e inclusão de empresas com papel. */
export function GrupoEconomicoCard() {
  return (
    <Card>
      <CardHeader className="pb-3">
        <CardTitle className="flex items-center gap-2 text-base"><Network className="h-4 w-4" /> Grupos econômicos</CardTitle>
        <CardDescription>Reúna empresas do mesmo grupo. Só empresas da sua carteira podem ser incluídas.</CardDescription>
      </CardHeader>
      <CardContent className="grid gap-8 md:grid-cols-2">
        <NovoGrupo />
        <IncluirNoGrupo />
      </CardContent>
    </Card>
  );
}
