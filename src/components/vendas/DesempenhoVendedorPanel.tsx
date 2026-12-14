import { useEffect, useMemo, useState } from 'react';
import { format } from 'date-fns';
import { ptBR } from 'date-fns/locale';
import { Award, Save, Target, Trophy, Volume2 } from 'lucide-react';
import { Badge } from '@/components/ui/badge';
import { Button } from '@/components/ui/button';
import { Card, CardContent, CardHeader, CardTitle } from '@/components/ui/card';
import { Input } from '@/components/ui/input';
import { Label } from '@/components/ui/label';
import { Progress } from '@/components/ui/progress';
import { Select, SelectContent, SelectItem, SelectTrigger, SelectValue } from '@/components/ui/select';
import { Skeleton } from '@/components/ui/skeleton';
import { Switch } from '@/components/ui/switch';
import { Table, TableBody, TableCell, TableHead, TableHeader, TableRow } from '@/components/ui/table';
import { useDesempenhoActions, useExtratoXp, usePainelDesempenho } from '@/hooks/useDesempenhoVendas';
import {
  CANAIS, CANAL_LABEL, ORIGEM_XP_LABEL, SONS, SOM_LABEL, canaisEmFalta, descreverErroDesempenho,
  limiarDoNivel, percentualDaMeta, progressoDoNivel, validarMetas, validarPreferencias,
  xpPotencialDoDia, type Canal, type Som,
} from '@/lib/vendas/xp';

const quando = (iso: string) => format(new Date(iso), "dd/MM/yy HH:mm", { locale: ptBR });

export function DesempenhoVendedorPanel() {
  const painel = usePainelDesempenho();
  const extrato = useExtratoXp();
  const { definirMetas, definirPreferencias } = useDesempenhoActions();

  const [metas, setMetas] = useState<Record<Canal, number>>({ calls: 0, emails: 0, meetings: 0, linkedin: 0, whatsapp: 0 });
  const [somAtivo, setSomAtivo] = useState(true);
  const [volume, setVolume] = useState(0.7);
  const [celebracao, setCelebracao] = useState<Som>('default');
  const [notificacao, setNotificacao] = useState<Som>('default');

  const dados = painel.data ?? null;

  useEffect(() => {
    if (!dados) return;
    setMetas(dados.metas);
    setSomAtivo(dados.somAtivo);
    setVolume(dados.volume);
    setCelebracao(dados.somCelebracao);
    setNotificacao(dados.somNotificacao);
  }, [dados]);

  const emFalta = useMemo(() => (dados ? canaisEmFalta(dados) : []), [dados]);
  const potencial = useMemo(() => (dados ? xpPotencialDoDia(dados) : 0), [dados]);
  const erroMetas = validarMetas(metas);
  const erroPrefs = validarPreferencias(volume, celebracao, notificacao);

  if (painel.isLoading) {
    return <div className="space-y-3" data-testid="desempenho-carregando"><Skeleton className="h-28 w-full" /><Skeleton className="h-64 w-full" /></div>;
  }

  if (painel.isError) {
    return (
      <Card>
        <CardContent className="p-6">
          <p className="text-sm text-destructive" data-testid="desempenho-erro">{descreverErroDesempenho(painel.error)}</p>
          <Button variant="outline" size="sm" className="mt-3" onClick={() => void painel.refetch()}>Tentar de novo</Button>
        </CardContent>
      </Card>
    );
  }

  if (!dados) {
    return (
      <Card>
        <CardContent className="p-6">
          <p className="text-sm text-muted-foreground" data-testid="desempenho-sem-vendedor">
            Seu usuário ainda não está ligado a um cadastro de vendedor. Peça ao gestor para vincular seu acesso em Vendedores.
          </p>
        </CardContent>
      </Card>
    );
  }

  return (
    <div className="space-y-4">
      <Card>
        <CardHeader className="pb-2">
          <CardTitle className="flex items-center gap-2 text-base">
            <Trophy className="h-4 w-4" /> {dados.nome} — nível {dados.nivel}
          </CardTitle>
        </CardHeader>
        <CardContent className="space-y-3">
          <div className="flex flex-wrap items-center gap-3 text-sm">
            <span data-testid="desempenho-xp" className="font-semibold">{dados.totalXp} XP</span>
            <span className="text-muted-foreground">
              faltam {dados.xpProximoNivel} XP para o nível {dados.nivel + 1} (a partir de {limiarDoNivel(dados.nivel + 1)} XP)
            </span>
          </div>
          <Progress value={progressoDoNivel(dados.totalXp)} aria-label="Progresso do nível" />
          <div className="flex flex-wrap gap-2">
            <Badge variant="secondary" data-testid="desempenho-ganhas">{dados.vendasGanhas} ganhas</Badge>
            <Badge variant="outline">{dados.vendasPerdidas} perdidas</Badge>
            <Badge variant="outline" className="gap-1"><Award className="h-3 w-3" />{dados.conquistas} conquistas</Badge>
            {potencial > 0 && (
              <Badge variant="outline" data-testid="desempenho-potencial">
                +{potencial} XP se fechar as metas de hoje
              </Badge>
            )}
          </div>
        </CardContent>
      </Card>

      <Card>
        <CardHeader className="pb-2">
          <CardTitle className="flex items-center gap-2 text-base"><Target className="h-4 w-4" /> Meta do dia por canal</CardTitle>
        </CardHeader>
        <CardContent className="space-y-4">
          <div className="grid gap-3 sm:grid-cols-2 lg:grid-cols-5">
            {CANAIS.map((c) => (
              <div key={c} className="space-y-1">
                <Label htmlFor={`meta-${c}`} className="text-xs">{CANAL_LABEL[c]}</Label>
                <Input
                  id={`meta-${c}`}
                  data-testid={`meta-${c}`}
                  type="number"
                  min={0}
                  max={500}
                  value={metas[c]}
                  onChange={(e) => setMetas((m) => ({ ...m, [c]: Number(e.target.value) }))}
                />
                <div className="space-y-1">
                  <Progress value={percentualDaMeta(dados.realizado[c], dados.metas[c])} aria-label={`Meta de ${CANAL_LABEL[c]}`} />
                  <p className="text-xs text-muted-foreground" data-testid={`realizado-${c}`}>
                    {dados.realizado[c]} de {dados.metas[c]} hoje
                  </p>
                </div>
              </div>
            ))}
          </div>
          {emFalta.length > 0 && (
            <p className="text-xs text-muted-foreground" data-testid="desempenho-em-falta">
              Ainda faltam: {emFalta.map((c) => `${CANAL_LABEL[c]} (${dados.metas[c] - dados.realizado[c]})`).join(', ')}.
            </p>
          )}
          {erroMetas && <p className="text-sm text-destructive" data-testid="erro-metas">{erroMetas}</p>}
          <Button
            size="sm"
            data-testid="salvar-metas"
            disabled={!!erroMetas || definirMetas.isPending}
            onClick={() => definirMetas.mutate(metas)}
          >
            <Save className="mr-2 h-4 w-4" /> Salvar metas
          </Button>
        </CardContent>
      </Card>

      <Card>
        <CardHeader className="pb-2">
          <CardTitle className="flex items-center gap-2 text-base"><Volume2 className="h-4 w-4" /> Som de celebração</CardTitle>
        </CardHeader>
        <CardContent className="space-y-3">
          <div className="flex items-center gap-2">
            <Switch id="som-ativo" checked={somAtivo} onCheckedChange={setSomAtivo} data-testid="som-ativo" />
            <Label htmlFor="som-ativo" className="text-sm">Tocar som ao bater meta e ao fechar venda</Label>
          </div>
          <div className="grid gap-3 sm:grid-cols-3">
            <div className="space-y-1">
              <Label htmlFor="volume" className="text-xs">Volume (0 a 1)</Label>
              <Input
                id="volume" data-testid="volume" type="number" step="0.05" min={0} max={1}
                value={volume} onChange={(e) => setVolume(Number(e.target.value))}
              />
            </div>
            <div className="space-y-1">
              <Label className="text-xs">Celebração</Label>
              <Select value={celebracao} onValueChange={(v) => setCelebracao(v as Som)}>
                <SelectTrigger data-testid="som-celebracao"><SelectValue /></SelectTrigger>
                <SelectContent>
                  {SONS.map((s) => <SelectItem key={s} value={s}>{SOM_LABEL[s]}</SelectItem>)}
                </SelectContent>
              </Select>
            </div>
            <div className="space-y-1">
              <Label className="text-xs">Notificação</Label>
              <Select value={notificacao} onValueChange={(v) => setNotificacao(v as Som)}>
                <SelectTrigger data-testid="som-notificacao"><SelectValue /></SelectTrigger>
                <SelectContent>
                  {SONS.map((s) => <SelectItem key={s} value={s}>{SOM_LABEL[s]}</SelectItem>)}
                </SelectContent>
              </Select>
            </div>
          </div>
          {erroPrefs && <p className="text-sm text-destructive" data-testid="erro-preferencias">{erroPrefs}</p>}
          <Button
            size="sm" variant="outline" data-testid="salvar-preferencias"
            disabled={!!erroPrefs || definirPreferencias.isPending}
            onClick={() => definirPreferencias.mutate({ ativo: somAtivo, volume, celebracao, notificacao })}
          >
            <Save className="mr-2 h-4 w-4" /> Salvar preferências
          </Button>
        </CardContent>
      </Card>

      <Card>
        <CardHeader className="pb-2"><CardTitle className="text-base">Extrato de XP</CardTitle></CardHeader>
        <CardContent>
          {extrato.isLoading ? (
            <Skeleton className="h-24 w-full" />
          ) : (extrato.data ?? []).length === 0 ? (
            <p className="text-sm text-muted-foreground" data-testid="extrato-vazio">
              Sem XP ainda. Registre uma atividade ou feche uma venda para pontuar.
            </p>
          ) : (
            <Table>
              <TableHeader>
                <TableRow><TableHead>Quando</TableHead><TableHead>Origem</TableHead><TableHead>Descrição</TableHead><TableHead className="text-right">XP</TableHead></TableRow>
              </TableHeader>
              <TableBody>
                {(extrato.data ?? []).map((l) => (
                  <TableRow key={l.id} data-testid="extrato-linha">
                    <TableCell className="whitespace-nowrap text-xs">{quando(l.em)}</TableCell>
                    <TableCell className="text-xs">{ORIGEM_XP_LABEL[l.origem] ?? l.origem}</TableCell>
                    <TableCell className="text-xs">{l.descricao ?? '—'}</TableCell>
                    <TableCell className="text-right text-xs font-semibold">+{l.xp}</TableCell>
                  </TableRow>
                ))}
              </TableBody>
            </Table>
          )}
        </CardContent>
      </Card>
    </div>
  );
}
