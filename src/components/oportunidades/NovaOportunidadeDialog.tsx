import { useState } from 'react';
import { Plus } from 'lucide-react';
import { Button } from '@/components/ui/button';
import { Input } from '@/components/ui/input';
import { Label } from '@/components/ui/label';
import { Textarea } from '@/components/ui/textarea';
import { Checkbox } from '@/components/ui/checkbox';
import {
  Dialog,
  DialogContent,
  DialogDescription,
  DialogFooter,
  DialogHeader,
  DialogTitle,
  DialogTrigger,
} from '@/components/ui/dialog';
import { Select, SelectContent, SelectItem, SelectTrigger, SelectValue } from '@/components/ui/select';
import { EmpresaSeletor } from '@/components/oportunidades/EmpresaSeletor';
import { useCriarOportunidade } from '@/hooks/useOportunidades';
import type { EmpresaResumo } from '@/hooks/useCicloCliente';
import {
  PRIORIDADES,
  ROTULO_PRIORIDADE,
  ROTULO_TIPO_OPORTUNIDADE,
  TIPOS_OPORTUNIDADE,
  hojeCivil,
  parseValorBR,
  validarNovaOportunidade,
  type EntradaNovaOportunidade,
} from '@/hooks/oportunidadesRegras';

interface FormEstado {
  empresa: EmpresaResumo | null;
  tipo: string;
  titulo: string;
  valor: string;
  descricao: string;
  prioridade: string;
  atribuirAMim: boolean;
  vencimento: string;
}

const ESTADO_INICIAL: FormEstado = {
  empresa: null,
  tipo: '',
  titulo: '',
  valor: '',
  descricao: '',
  prioridade: 'medium',
  atribuirAMim: true,
  vencimento: '',
};

export function NovaOportunidadeDialog() {
  const [aberto, setAberto] = useState(false);
  const [form, setForm] = useState<FormEstado>(ESTADO_INICIAL);
  const [erros, setErros] = useState<string[]>([]);
  const criar = useCriarOportunidade();

  const atualizar = <K extends keyof FormEstado>(campo: K, valor: FormEstado[K]) =>
    setForm((f) => ({ ...f, [campo]: valor }));

  const montarEntrada = (): EntradaNovaOportunidade => ({
    companyId: form.empresa?.id ?? '',
    tipo: form.tipo,
    titulo: form.titulo,
    // campo vazio = R$ 0 (o banco assume 0 por padrão); texto ilegível vira NaN e é barrado
    valorEstimado: form.valor.trim() === '' ? 0 : parseValorBR(form.valor),
    descricao: form.descricao,
    prioridade: form.prioridade,
    atribuirAMim: form.atribuirAMim,
    vencimento: form.vencimento,
  });

  const enviar = () => {
    const entrada = montarEntrada();
    const problemas = validarNovaOportunidade(entrada);
    setErros(problemas);
    if (problemas.length > 0) return;
    criar.mutate(entrada, {
      onSuccess: () => {
        setForm(ESTADO_INICIAL);
        setAberto(false);
      },
    });
  };

  return (
    <Dialog
      open={aberto}
      onOpenChange={(v) => {
        if (criar.isPending) return;
        setAberto(v);
        if (!v) setErros([]);
      }}
    >
      <DialogTrigger asChild>
        <Button>
          <Plus className="mr-2 h-4 w-4" />
          Nova oportunidade
        </Button>
      </DialogTrigger>
      <DialogContent className="max-h-[90vh] overflow-y-auto sm:max-w-lg">
        <DialogHeader>
          <DialogTitle>Nova oportunidade</DialogTitle>
          <DialogDescription>Registre uma oportunidade de venda para uma empresa da sua carteira.</DialogDescription>
        </DialogHeader>
        <div className="space-y-4">
          <EmpresaSeletor
            selecionada={form.empresa}
            onSelecionar={(e) => atualizar('empresa', e)}
            disabled={criar.isPending}
          />
          <div className="grid gap-4 sm:grid-cols-2">
            <div className="space-y-1.5">
              <Label>Tipo</Label>
              <Select value={form.tipo} onValueChange={(v) => atualizar('tipo', v)} disabled={criar.isPending}>
                <SelectTrigger>
                  <SelectValue placeholder="Escolha o tipo" />
                </SelectTrigger>
                <SelectContent>
                  {TIPOS_OPORTUNIDADE.map((t) => (
                    <SelectItem key={t} value={t}>
                      {ROTULO_TIPO_OPORTUNIDADE[t]}
                    </SelectItem>
                  ))}
                </SelectContent>
              </Select>
            </div>
            <div className="space-y-1.5">
              <Label>Prioridade</Label>
              <Select
                value={form.prioridade}
                onValueChange={(v) => atualizar('prioridade', v)}
                disabled={criar.isPending}
              >
                <SelectTrigger>
                  <SelectValue />
                </SelectTrigger>
                <SelectContent>
                  {PRIORIDADES.map((p) => (
                    <SelectItem key={p} value={p}>
                      {ROTULO_PRIORIDADE[p]}
                    </SelectItem>
                  ))}
                </SelectContent>
              </Select>
            </div>
          </div>
          <div className="space-y-1.5">
            <Label htmlFor="opp-titulo">Título</Label>
            <Input
              id="opp-titulo"
              value={form.titulo}
              maxLength={200}
              disabled={criar.isPending}
              onChange={(e) => atualizar('titulo', e.target.value)}
            />
          </div>
          <div className="grid gap-4 sm:grid-cols-2">
            <div className="space-y-1.5">
              <Label htmlFor="opp-valor">Valor estimado (R$)</Label>
              <Input
                id="opp-valor"
                inputMode="decimal"
                placeholder="0,00"
                value={form.valor}
                disabled={criar.isPending}
                onChange={(e) => atualizar('valor', e.target.value)}
              />
            </div>
            <div className="space-y-1.5">
              <Label htmlFor="opp-vencimento">Prazo</Label>
              <Input
                id="opp-vencimento"
                type="date"
                min={hojeCivil()}
                value={form.vencimento}
                disabled={criar.isPending}
                onChange={(e) => atualizar('vencimento', e.target.value)}
              />
            </div>
          </div>
          <div className="space-y-1.5">
            <Label htmlFor="opp-descricao">Descrição (opcional)</Label>
            <Textarea
              id="opp-descricao"
              rows={3}
              value={form.descricao}
              disabled={criar.isPending}
              onChange={(e) => atualizar('descricao', e.target.value)}
            />
          </div>
          <div className="flex items-center gap-2">
            <Checkbox
              id="opp-atribuir"
              checked={form.atribuirAMim}
              disabled={criar.isPending}
              onCheckedChange={(v) => atualizar('atribuirAMim', v === true)}
            />
            <Label htmlFor="opp-atribuir" className="font-normal">
              Atribuir a mim
            </Label>
          </div>
          {erros.length > 0 && (
            <ul role="alert" className="list-disc space-y-0.5 pl-5 text-sm text-destructive">
              {erros.map((e) => (
                <li key={e}>{e}</li>
              ))}
            </ul>
          )}
        </div>
        <DialogFooter>
          <Button variant="outline" onClick={() => setAberto(false)} disabled={criar.isPending}>
            Cancelar
          </Button>
          <Button onClick={enviar} disabled={criar.isPending}>
            {criar.isPending ? 'Criando...' : 'Criar oportunidade'}
          </Button>
        </DialogFooter>
      </DialogContent>
    </Dialog>
  );
}
