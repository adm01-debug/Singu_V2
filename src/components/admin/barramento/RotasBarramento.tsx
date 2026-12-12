import { useState } from 'react';
import { Power, PowerOff, Plus, Pencil } from 'lucide-react';
import { Badge } from '@/components/ui/badge';
import { Button } from '@/components/ui/button';
import { Card, CardContent, CardDescription, CardHeader, CardTitle } from '@/components/ui/card';
import {
  Dialog, DialogContent, DialogDescription, DialogFooter, DialogHeader, DialogTitle,
} from '@/components/ui/dialog';
import { Input } from '@/components/ui/input';
import { Label } from '@/components/ui/label';
import { EmptyState } from '@/components/ui/empty-state';
import { Skeleton } from '@/components/ui/skeleton';
import { Switch } from '@/components/ui/switch';
import { useActionToast } from '@/hooks/useActionToast';
import {
  useAtivarDestino, useDestinosBarramento, useSalvarDestino,
  type DestinoBarramento,
} from '@/hooks/useBarramento';
import { fmtData, mensagemDoErro } from './barramentoUi';

interface Formulario {
  nome: string;
  url: string;
  tipos: string;
  segredo_env: string;
  ativo: boolean;
  max_tentativas: string;
}

const VAZIO: Formulario = {
  nome: '', url: '', tipos: '', segredo_env: 'PROMO_EVENTOS_', ativo: true, max_tentativas: '8',
};

function paraFormulario(d: DestinoBarramento): Formulario {
  return {
    nome: d.nome,
    url: d.url,
    tipos: d.tipos.join(', '),
    segredo_env: d.segredo_env,
    ativo: d.ativo,
    max_tentativas: String(d.max_tentativas),
  };
}

function LinhaRota({
  destino, onEditar, onAlternar, alternando,
}: {
  destino: DestinoBarramento;
  onEditar: (d: DestinoBarramento) => void;
  onAlternar: (d: DestinoBarramento) => void;
  alternando: boolean;
}) {
  return (
    <div className="rounded-lg border bg-card p-3 space-y-2">
      <div className="flex flex-wrap items-center justify-between gap-2">
        <div className="flex flex-wrap items-center gap-2">
          <code className="text-sm font-semibold">{destino.nome}</code>
          <Badge variant={destino.ativo ? 'default' : 'outline'}>
            {destino.ativo ? 'ativa' : 'desligada'}
          </Badge>
          {destino.mortos > 0 && (
            <Badge variant="destructive">{destino.mortos} morta(s)</Badge>
          )}
        </div>
        <div className="flex items-center gap-1">
          <Button size="sm" variant="ghost" onClick={() => onEditar(destino)}>
            <Pencil className="h-4 w-4" />
            <span className="ml-1 hidden sm:inline">Editar</span>
          </Button>
          <Button
            size="sm"
            variant={destino.ativo ? 'ghost' : 'outline'}
            disabled={alternando}
            onClick={() => onAlternar(destino)}
            title={destino.ativo ? 'Desligar a rota (não apaga)' : 'Ligar a rota'}
          >
            {destino.ativo ? <PowerOff className="h-4 w-4" /> : <Power className="h-4 w-4" />}
            <span className="ml-1 hidden sm:inline">{destino.ativo ? 'Desligar' : 'Ligar'}</span>
          </Button>
        </div>
      </div>

      <p className="truncate font-mono text-xs text-muted-foreground" title={destino.url}>
        {destino.url}
      </p>
      <div className="flex flex-wrap gap-1">
        {destino.tipos.map(t => (
          <Badge key={t} variant="secondary" className="font-mono text-[11px]">{t}</Badge>
        ))}
      </div>
      <dl className="grid grid-cols-2 gap-x-4 gap-y-1 text-xs text-muted-foreground sm:grid-cols-4">
        <div><dt className="inline">na fila: </dt><dd className="inline font-medium text-foreground">{destino.pendentes}</dd></div>
        <div><dt className="inline">entregues: </dt><dd className="inline font-medium text-foreground">{destino.entregues}</dd></div>
        <div><dt className="inline">tentativas máx.: </dt><dd className="inline font-medium text-foreground">{destino.max_tentativas}</dd></div>
        <div><dt className="inline">última entrega: </dt><dd className="inline font-medium text-foreground">{fmtData(destino.ultima_entrega_em)}</dd></div>
      </dl>
      <p className="text-xs text-muted-foreground">
        segredo na variável <code className="font-mono">{destino.segredo_env}</code> (o valor nunca sai do servidor)
      </p>
      {destino.ultimo_erro && (
        <p className="rounded bg-destructive/5 p-2 font-mono text-xs text-destructive">
          último erro: {destino.ultimo_erro}
        </p>
      )}
    </div>
  );
}

export function RotasBarramento() {
  const { data: destinos, isLoading, error } = useDestinosBarramento();
  const salvar = useSalvarDestino();
  const ativar = useAtivarDestino();
  const aviso = useActionToast();
  const [aberto, setAberto] = useState(false);
  const [editando, setEditando] = useState<string | null>(null);
  const [form, setForm] = useState<Formulario>(VAZIO);

  function abrirNovo() {
    setEditando(null);
    setForm(VAZIO);
    setAberto(true);
  }

  function abrirEdicao(d: DestinoBarramento) {
    setEditando(d.nome);
    setForm(paraFormulario(d));
    setAberto(true);
  }

  function enviar() {
    const tipos = form.tipos.split(',').map(t => t.trim()).filter(Boolean);
    salvar.mutate(
      {
        nome: form.nome,
        url: form.url,
        tipos,
        segredo_env: form.segredo_env,
        ativo: form.ativo,
        max_tentativas: Number(form.max_tentativas) || 8,
      },
      {
        onSuccess: nome => {
          aviso.success(`Rota "${nome}" salva.`);
          setAberto(false);
        },
        onError: e => aviso.error(mensagemDoErro(e)),
      },
    );
  }

  return (
    <Card>
      <CardHeader className="flex flex-row items-start justify-between gap-4">
        <div>
          <CardTitle>Rotas</CardTitle>
          <CardDescription>
            Quem recebe cada tipo de evento. A rota não se apaga — desliga-se, porque a fila
            de entregas aponta para ela.
          </CardDescription>
        </div>
        <Button size="sm" onClick={abrirNovo}>
          <Plus className="h-4 w-4" />
          <span className="ml-1 hidden sm:inline">Nova rota</span>
        </Button>
      </CardHeader>
      <CardContent className="space-y-3">
        {isLoading && <Skeleton className="h-28 w-full" />}
        {error && <p className="text-sm text-destructive">{mensagemDoErro(error)}</p>}
        {!isLoading && !error && (destinos?.length ?? 0) === 0 && (
          <EmptyState
            icon={Plus}
            title="Nenhuma rota cadastrada"
            description="O barramento aceita e guarda eventos, mas sem rota não entrega a ninguém."
            actions={[{ label: 'Cadastrar a primeira rota', onClick: abrirNovo, icon: Plus }]}
          />
        )}
        {destinos?.map(d => (
          <LinhaRota
            key={d.nome}
            destino={d}
            onEditar={abrirEdicao}
            alternando={ativar.isPending}
            onAlternar={x => ativar.mutate(
              { nome: x.nome, ativo: !x.ativo },
              {
                onSuccess: ativo => aviso.success(`Rota "${x.nome}" ${ativo ? 'ligada' : 'desligada'}.`),
                onError: e => aviso.error(mensagemDoErro(e)),
              },
            )}
          />
        ))}
      </CardContent>

      <Dialog open={aberto} onOpenChange={setAberto}>
        <DialogContent className="max-w-lg">
          <DialogHeader>
            <DialogTitle>{editando ? `Editar rota "${editando}"` : 'Nova rota'}</DialogTitle>
            <DialogDescription>
              A URL precisa ser https (http só em localhost). O segredo entra como NOME de uma
              variável PROMO_EVENTOS_*, nunca como valor.
            </DialogDescription>
          </DialogHeader>

          <div className="space-y-3">
            <div className="space-y-1">
              <Label htmlFor="br-nome">Nome</Label>
              <Input
                id="br-nome" value={form.nome} disabled={!!editando}
                placeholder="finance"
                onChange={e => setForm({ ...form, nome: e.target.value })}
              />
            </div>
            <div className="space-y-1">
              <Label htmlFor="br-url">URL</Label>
              <Input
                id="br-url" value={form.url}
                placeholder="https://xxx.supabase.co/functions/v1/eventos-inbox"
                onChange={e => setForm({ ...form, url: e.target.value })}
              />
            </div>
            <div className="space-y-1">
              <Label htmlFor="br-tipos">Tipos assinados</Label>
              <Input
                id="br-tipos" value={form.tipos}
                placeholder="empresa.criada, empresa.atualizada  (ou  *  para todos)"
                onChange={e => setForm({ ...form, tipos: e.target.value })}
              />
              <p className="text-xs text-muted-foreground">
                separados por vírgula, no formato dominio.fato
              </p>
            </div>
            <div className="space-y-1">
              <Label htmlFor="br-env">Variável do segredo</Label>
              <Input
                id="br-env" value={form.segredo_env} className="font-mono"
                placeholder="PROMO_EVENTOS_FINANCE"
                onChange={e => setForm({ ...form, segredo_env: e.target.value })}
              />
            </div>
            <div className="flex items-center gap-6">
              <div className="space-y-1">
                <Label htmlFor="br-max">Tentativas máximas</Label>
                <Input
                  id="br-max" type="number" min={1} max={20} className="w-24"
                  value={form.max_tentativas}
                  onChange={e => setForm({ ...form, max_tentativas: e.target.value })}
                />
              </div>
              <div className="flex items-center gap-2 pt-5">
                <Switch
                  id="br-ativo" checked={form.ativo}
                  onCheckedChange={v => setForm({ ...form, ativo: v })}
                />
                <Label htmlFor="br-ativo">Ativa</Label>
              </div>
            </div>
          </div>

          <DialogFooter>
            <Button variant="ghost" onClick={() => setAberto(false)}>Cancelar</Button>
            <Button onClick={enviar} disabled={salvar.isPending}>
              {salvar.isPending ? 'Salvando…' : 'Salvar'}
            </Button>
          </DialogFooter>
        </DialogContent>
      </Dialog>
    </Card>
  );
}
