import { useState } from 'react';
import { Briefcase, Plus, Edit2, Trash2, ExternalLink, Star } from 'lucide-react';
import { Card, CardContent, CardHeader, CardTitle } from '@/components/ui/card';
import { Badge } from '@/components/ui/badge';
import { Button } from '@/components/ui/button';
import { Input } from '@/components/ui/input';
import { Label } from '@/components/ui/label';
import { Textarea } from '@/components/ui/textarea';
import { Switch } from '@/components/ui/switch';
import { Select, SelectContent, SelectItem, SelectTrigger, SelectValue } from '@/components/ui/select';
import { Dialog, DialogContent, DialogHeader, DialogTitle, DialogTrigger, DialogFooter } from '@/components/ui/dialog';
import { DATA_SOURCE_LABELS, type ContactProfessionalHistory } from '@/hooks/useContactPersonalData';
import { SourceBadge } from './PersonalDataSourceBadge';

export type HistoryDraft = Omit<
  ContactProfessionalHistory,
  'id' | 'contact_id' | 'user_id' | 'created_at' | 'updated_at'
>;

const SOURCES = Object.keys(DATA_SOURCE_LABELS);

const emptyHistory: HistoryDraft = {
  company_name: '',
  role_title: null,
  area: null,
  start_date: null,
  end_date: null,
  is_current: false,
  description: null,
  source: 'manual',
  source_url: null,
  source_date: null,
};

function HistoryDialog({
  initialData,
  onSave,
  trigger,
}: {
  initialData?: ContactProfessionalHistory;
  onSave: (data: HistoryDraft) => void;
  trigger: React.ReactNode;
}) {
  const [open, setOpen] = useState(false);
  const [form, setForm] = useState<HistoryDraft>(() => ({
    ...emptyHistory,
    ...(initialData
      ? {
          company_name: initialData.company_name,
          role_title: initialData.role_title,
          area: initialData.area,
          start_date: initialData.start_date,
          end_date: initialData.end_date,
          is_current: initialData.is_current,
          description: initialData.description,
          source: initialData.source,
          source_url: initialData.source_url,
          source_date: initialData.source_date,
        }
      : {}),
  }));

  const submit = () => {
    if (!form.company_name.trim()) return;
    onSave({
      ...form,
      company_name: form.company_name.trim(),
      role_title: form.role_title?.trim() || null,
      area: form.area?.trim() || null,
      end_date: form.is_current ? null : form.end_date,
      description: form.description?.trim() || null,
      source_url: form.source_url?.trim() || null,
    });
    setOpen(false);
  };

  return (
    <Dialog open={open} onOpenChange={setOpen}>
      <DialogTrigger asChild>{trigger}</DialogTrigger>
      <DialogContent className="max-w-lg">
        <DialogHeader>
          <DialogTitle>{initialData ? 'Editar experiencia' : 'Nova experiencia profissional'}</DialogTitle>
        </DialogHeader>
        <div className="grid gap-3">
          <div className="space-y-1">
            <Label className="text-xs">Empresa</Label>
            <Input
              className="h-8"
              value={form.company_name}
              onChange={(e) => setForm((f) => ({ ...f, company_name: e.target.value }))}
              placeholder="Promo Brindes"
            />
          </div>
          <div className="grid grid-cols-2 gap-2">
            <div className="space-y-1">
              <Label className="text-xs">Cargo</Label>
              <Input
                className="h-8"
                value={form.role_title ?? ''}
                onChange={(e) => setForm((f) => ({ ...f, role_title: e.target.value }))}
              />
            </div>
            <div className="space-y-1">
              <Label className="text-xs">Area</Label>
              <Input
                className="h-8"
                value={form.area ?? ''}
                onChange={(e) => setForm((f) => ({ ...f, area: e.target.value }))}
                placeholder="Compras"
              />
            </div>
          </div>
          <div className="grid grid-cols-2 gap-2">
            <div className="space-y-1">
              <Label className="text-xs">Inicio</Label>
              <Input
                className="h-8"
                type="date"
                value={form.start_date ?? ''}
                onChange={(e) => setForm((f) => ({ ...f, start_date: e.target.value || null }))}
              />
            </div>
            <div className="space-y-1">
              <Label className="text-xs">Fim</Label>
              <Input
                className="h-8"
                type="date"
                disabled={form.is_current}
                value={form.end_date ?? ''}
                onChange={(e) => setForm((f) => ({ ...f, end_date: e.target.value || null }))}
              />
            </div>
          </div>
          <div className="flex items-center gap-2">
            <Switch
              checked={form.is_current}
              onCheckedChange={(v) => setForm((f) => ({ ...f, is_current: v, end_date: v ? null : f.end_date }))}
            />
            <Label className="text-xs">Emprego atual</Label>
          </div>
          <div className="grid grid-cols-2 gap-2">
            <div className="space-y-1">
              <Label className="text-xs">Fonte do dado</Label>
              <Select value={form.source} onValueChange={(v) => setForm((f) => ({ ...f, source: v }))}>
                <SelectTrigger className="h-8"><SelectValue /></SelectTrigger>
                <SelectContent>
                  {SOURCES.map((s) => (
                    <SelectItem key={s} value={s}>{DATA_SOURCE_LABELS[s]}</SelectItem>
                  ))}
                </SelectContent>
              </Select>
            </div>
            <div className="space-y-1">
              <Label className="text-xs">Data da fonte</Label>
              <Input
                className="h-8"
                type="date"
                value={form.source_date ?? ''}
                onChange={(e) => setForm((f) => ({ ...f, source_date: e.target.value || null }))}
              />
            </div>
          </div>
          <div className="space-y-1">
            <Label className="text-xs">Link da fonte</Label>
            <Input
              className="h-8"
              value={form.source_url ?? ''}
              onChange={(e) => setForm((f) => ({ ...f, source_url: e.target.value }))}
              placeholder="https://..."
            />
          </div>
          <div className="space-y-1">
            <Label className="text-xs">Descricao</Label>
            <Textarea
              className="min-h-[60px] text-sm"
              value={form.description ?? ''}
              onChange={(e) => setForm((f) => ({ ...f, description: e.target.value }))}
            />
          </div>
        </div>
        <DialogFooter>
          <Button variant="outline" size="sm" onClick={() => setOpen(false)}>Cancelar</Button>
          <Button size="sm" onClick={submit} disabled={!form.company_name.trim()}>Salvar</Button>
        </DialogFooter>
      </DialogContent>
    </Dialog>
  );
}

export function ProfessionalHistoryCard({
  history,
  onAdd,
  onUpdate,
  onDelete,
}: {
  history: ContactProfessionalHistory[];
  onAdd: (data: HistoryDraft) => void;
  onUpdate: (id: string, updates: HistoryDraft) => void;
  onDelete: (id: string) => void;
}) {
  return (
    <Card>
      <CardHeader className="pb-3">
        <CardTitle className="flex items-center justify-between text-sm font-medium">
          <div className="flex items-center gap-2">
            <Briefcase className="h-4 w-4 text-success" />
            Historico profissional ({history.length})
          </div>
          <HistoryDialog
            onSave={onAdd}
            trigger={
              <Button variant="ghost" size="sm" className="h-6 px-2 text-xs">
                <Plus className="h-3 w-3 mr-1" />Adicionar
              </Button>
            }
          />
        </CardTitle>
      </CardHeader>
      <CardContent className="space-y-2">
        {history.length > 0 ? history.map((job) => (
          <div key={job.id} className="rounded-lg border p-2.5 text-sm space-y-1 group">
            <div className="flex items-start justify-between gap-2">
              <div className="min-w-0">
                <p className="font-medium text-foreground truncate">{job.company_name}</p>
                <p className="text-xs text-muted-foreground truncate">
                  {[job.role_title, job.area].filter(Boolean).join(' · ') || 'Cargo nao informado'}
                </p>
                <p className="text-[10px] text-muted-foreground">
                  {job.start_date ? job.start_date.split('-').reverse().join('/') : '?'}
                  {' — '}
                  {job.is_current ? 'atual' : job.end_date ? job.end_date.split('-').reverse().join('/') : '?'}
                </p>
              </div>
              <div className="flex items-center gap-1">
                {job.is_current && (
                  <Badge variant="outline" className="text-[10px] border-success/30 text-success">
                    <Star className="h-2.5 w-2.5 mr-0.5" />Atual
                  </Badge>
                )}
                <div className="flex items-center opacity-0 group-hover:opacity-100 transition-opacity">
                  <HistoryDialog
                    initialData={job}
                    onSave={(updates) => onUpdate(job.id, updates)}
                    trigger={
                      <button
                        aria-label={`Editar ${job.company_name}`}
                        className="rounded p-0.5 text-muted-foreground hover:text-primary transition-colors"
                      >
                        <Edit2 className="h-3 w-3" />
                      </button>
                    }
                  />
                  <button
                    onClick={() => onDelete(job.id)}
                    aria-label={`Remover ${job.company_name}`}
                    className="rounded p-0.5 text-muted-foreground hover:text-destructive transition-colors"
                  >
                    <Trash2 className="h-3 w-3" />
                  </button>
                </div>
              </div>
            </div>
            <div className="flex items-center gap-2">
              <SourceBadge source={job.source} date={job.source_date} />
              {job.source_url && (
                <a
                  href={job.source_url}
                  target="_blank"
                  rel="noopener noreferrer"
                  className="inline-flex items-center gap-0.5 text-[10px] text-primary hover:underline"
                >
                  <ExternalLink className="h-2.5 w-2.5" />fonte
                </a>
              )}
            </div>
            {job.description && <p className="text-[10px] text-muted-foreground italic">{job.description}</p>}
          </div>
        )) : (
          <p className="text-xs text-muted-foreground text-center py-4">Nenhuma experiencia registrada</p>
        )}
      </CardContent>
    </Card>
  );
}