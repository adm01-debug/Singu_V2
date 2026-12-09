import { useState } from 'react';
import { Plus, Trash2 } from 'lucide-react';
import { Button } from '@/components/ui/button';
import { Input } from '@/components/ui/input';
import { Label } from '@/components/ui/label';
import { Textarea } from '@/components/ui/textarea';
import {
  Dialog, DialogContent, DialogDescription, DialogFooter, DialogHeader, DialogTitle,
} from '@/components/ui/dialog';
import { Select, SelectContent, SelectItem, SelectTrigger, SelectValue } from '@/components/ui/select';
import { useCriarCadencia } from '@/hooks/useCadenciasAutomacoes';
import {
  CANAIS_CADENCIA,
  LIMITES_CADENCIA,
  type CadenciaRascunho,
  type PassoRascunho,
} from '@/hooks/cadenciasAutomacoesRegras';

const PASSO_INICIAL: PassoRascunho = { canal: 'whatsapp', titulo: '', atrasoDias: '0' };
const RASCUNHO_INICIAL: CadenciaRascunho = { nome: '', descricao: '', segmento: '', passos: [PASSO_INICIAL] };

interface CadenciaFormDialogProps {
  open: boolean;
  onOpenChange: (aberto: boolean) => void;
}

export function CadenciaFormDialog({ open, onOpenChange }: CadenciaFormDialogProps) {
  const [rascunho, setRascunho] = useState<CadenciaRascunho>(RASCUNHO_INICIAL);
  const criar = useCriarCadencia();

  const atualizarPasso = (i: number, parcial: Partial<PassoRascunho>) =>
    setRascunho((r) => ({ ...r, passos: r.passos.map((p, idx) => (idx === i ? { ...p, ...parcial } : p)) }));

  const enviar = () => {
    criar.mutate(rascunho, {
      onSuccess: () => {
        setRascunho(RASCUNHO_INICIAL);
        onOpenChange(false);
      },
    });
  };

  return (
    <Dialog open={open} onOpenChange={(aberto) => !criar.isPending && onOpenChange(aberto)}>
      <DialogContent className="max-w-2xl max-h-[90vh] overflow-y-auto">
        <DialogHeader>
          <DialogTitle>Nova cadência</DialogTitle>
          <DialogDescription>
            Sequência de passos de contato. A espera de cada passo é contada em dias.
          </DialogDescription>
        </DialogHeader>

        <div className="space-y-4">
          <div className="space-y-2">
            <Label htmlFor="cad-nome">Nome</Label>
            <Input
              id="cad-nome"
              value={rascunho.nome}
              maxLength={LIMITES_CADENCIA.nomeMax}
              onChange={(e) => setRascunho((r) => ({ ...r, nome: e.target.value }))}
              placeholder="Ex.: Reativação de clientes inativos"
            />
          </div>
          <div className="grid gap-4 sm:grid-cols-2">
            <div className="space-y-2">
              <Label htmlFor="cad-segmento">Segmento (opcional)</Label>
              <Input
                id="cad-segmento"
                value={rascunho.segmento}
                maxLength={LIMITES_CADENCIA.segmentoMax}
                onChange={(e) => setRascunho((r) => ({ ...r, segmento: e.target.value }))}
                placeholder="Ex.: Indústria"
              />
            </div>
            <div className="space-y-2">
              <Label htmlFor="cad-descricao">Descrição (opcional)</Label>
              <Textarea
                id="cad-descricao"
                rows={2}
                value={rascunho.descricao}
                maxLength={LIMITES_CADENCIA.descricaoMax}
                onChange={(e) => setRascunho((r) => ({ ...r, descricao: e.target.value }))}
              />
            </div>
          </div>

          <div className="space-y-3">
            <div className="flex items-center justify-between">
              <Label>Passos ({rascunho.passos.length}/{LIMITES_CADENCIA.passosMax})</Label>
              <Button
                type="button"
                variant="outline"
                size="sm"
                disabled={rascunho.passos.length >= LIMITES_CADENCIA.passosMax || criar.isPending}
                onClick={() => setRascunho((r) => ({ ...r, passos: [...r.passos, { ...PASSO_INICIAL, atrasoDias: '2' }] }))}
              >
                <Plus className="mr-1 h-4 w-4" /> Adicionar passo
              </Button>
            </div>
            {rascunho.passos.map((p, i) => (
              <div key={i} className="grid gap-2 rounded-md border p-3 sm:grid-cols-[110px_1fr_90px_auto]">
                <Select value={p.canal} onValueChange={(v) => atualizarPasso(i, { canal: v })}>
                  <SelectTrigger aria-label={`Canal do passo ${i + 1}`}><SelectValue /></SelectTrigger>
                  <SelectContent>
                    {CANAIS_CADENCIA.map((c) => <SelectItem key={c.value} value={c.value}>{c.label}</SelectItem>)}
                  </SelectContent>
                </Select>
                <Input
                  aria-label={`Ação do passo ${i + 1}`}
                  value={p.titulo}
                  maxLength={LIMITES_CADENCIA.tituloPassoMax}
                  onChange={(e) => atualizarPasso(i, { titulo: e.target.value })}
                  placeholder="O que fazer neste passo"
                />
                <Input
                  aria-label={`Dias de espera do passo ${i + 1}`}
                  type="number"
                  min={0}
                  max={LIMITES_CADENCIA.atrasoMaxDias}
                  value={p.atrasoDias}
                  onChange={(e) => atualizarPasso(i, { atrasoDias: e.target.value })}
                  placeholder="Dias"
                />
                <Button
                  type="button"
                  variant="ghost"
                  size="icon"
                  aria-label={`Remover passo ${i + 1}`}
                  disabled={rascunho.passos.length <= LIMITES_CADENCIA.passosMin || criar.isPending}
                  onClick={() => setRascunho((r) => ({ ...r, passos: r.passos.filter((_, idx) => idx !== i) }))}
                >
                  <Trash2 className="h-4 w-4" />
                </Button>
              </div>
            ))}
          </div>
        </div>

        <DialogFooter>
          <Button variant="outline" onClick={() => onOpenChange(false)} disabled={criar.isPending}>Cancelar</Button>
          <Button onClick={enviar} disabled={criar.isPending}>
            {criar.isPending ? 'Criando...' : 'Criar cadência'}
          </Button>
        </DialogFooter>
      </DialogContent>
    </Dialog>
  );
}
