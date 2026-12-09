import { useState } from 'react';
import { Button } from '@/components/ui/button';
import { Checkbox } from '@/components/ui/checkbox';
import { Dialog, DialogContent, DialogDescription, DialogFooter, DialogHeader, DialogTitle } from '@/components/ui/dialog';
import { Input } from '@/components/ui/input';
import { Label } from '@/components/ui/label';
import { Select, SelectContent, SelectItem, SelectTrigger, SelectValue } from '@/components/ui/select';
import { TagInput } from '@/components/ui/tag-input';
import { Textarea } from '@/components/ui/textarea';
import { LIMITES_MODELO, TIPOS_MODELO, useCriarModeloInteracao, validarModelo } from '@/hooks/useModelosInteracao';

interface Props { aberto: boolean; aoFechar: () => void }

const VAZIO = { nome: '', tipo: '', assunto: '', conteudo: '', tags: [] as string[], publico: false };

export function NovoModeloDialog({ aberto, aoFechar }: Props) {
  const [f, setF] = useState(VAZIO);
  const [tocado, setTocado] = useState(false);
  const criar = useCriarModeloInteracao(() => { setF(VAZIO); setTocado(false); aoFechar(); });
  const erro = tocado ? validarModelo(f) : null;

  return (
    <Dialog open={aberto} onOpenChange={(o) => { if (!o && !criar.isPending) aoFechar(); }}>
      <DialogContent className="max-w-lg">
        <DialogHeader>
          <DialogTitle>Novo modelo de interação</DialogTitle>
          <DialogDescription>Use {'{{nome_empresa}}'} no texto para o sistema trocar pelo nome da empresa ao usar o modelo.</DialogDescription>
        </DialogHeader>
        <form
          className="space-y-3"
          onSubmit={(e) => { e.preventDefault(); setTocado(true); if (!validarModelo(f)) criar.mutate(f); }}
        >
          <div className="space-y-1.5">
            <Label htmlFor="modelo-nome">Nome</Label>
            <Input id="modelo-nome" value={f.nome} maxLength={LIMITES_MODELO.nome} disabled={criar.isPending} onChange={(e) => setF({ ...f, nome: e.target.value })} />
          </div>
          <div className="space-y-1.5">
            <Label htmlFor="modelo-tipo">Tipo</Label>
            <Select value={f.tipo} onValueChange={(v) => setF({ ...f, tipo: v })} disabled={criar.isPending}>
              <SelectTrigger id="modelo-tipo"><SelectValue placeholder="Escolha o tipo" /></SelectTrigger>
              <SelectContent>
                {TIPOS_MODELO.map((t) => <SelectItem key={t.value} value={t.value}>{t.label}</SelectItem>)}
              </SelectContent>
            </Select>
          </div>
          {f.tipo === 'email' && (
            <div className="space-y-1.5">
              <Label htmlFor="modelo-assunto">Assunto (opcional)</Label>
              <Input id="modelo-assunto" value={f.assunto} maxLength={LIMITES_MODELO.assunto} disabled={criar.isPending} onChange={(e) => setF({ ...f, assunto: e.target.value })} />
            </div>
          )}
          <div className="space-y-1.5">
            <Label htmlFor="modelo-texto">Texto</Label>
            <Textarea id="modelo-texto" rows={6} value={f.conteudo} maxLength={LIMITES_MODELO.conteudo} disabled={criar.isPending} onChange={(e) => setF({ ...f, conteudo: e.target.value })} />
            <p className="text-xs text-muted-foreground">{f.conteudo.length}/{LIMITES_MODELO.conteudo}</p>
          </div>
          <div className="space-y-1.5">
            <Label>Etiquetas (opcional)</Label>
            <TagInput value={f.tags} onChange={(tags) => setF({ ...f, tags })} maxTags={LIMITES_MODELO.tags} disabled={criar.isPending} placeholder="Digite e pressione Enter" />
          </div>
          <div className="flex items-center gap-2">
            <Checkbox id="modelo-publico" checked={f.publico} disabled={criar.isPending} onCheckedChange={(c) => setF({ ...f, publico: c === true })} />
            <Label htmlFor="modelo-publico" className="font-normal">Marcar como modelo público</Label>
          </div>
          {erro && <p role="alert" className="text-sm text-destructive">{erro}</p>}
          <DialogFooter>
            <Button type="button" variant="outline" onClick={aoFechar} disabled={criar.isPending}>Cancelar</Button>
            <Button type="submit" disabled={criar.isPending}>{criar.isPending ? 'Salvando…' : 'Criar modelo'}</Button>
          </DialogFooter>
        </form>
      </DialogContent>
    </Dialog>
  );
}
