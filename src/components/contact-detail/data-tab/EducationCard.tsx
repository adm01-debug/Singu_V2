import { useState } from 'react';
import { GraduationCap, Plus, Edit2, Trash2, ExternalLink } from 'lucide-react';
import { Card, CardContent, CardHeader, CardTitle } from '@/components/ui/card';
import { Badge } from '@/components/ui/badge';
import { Button } from '@/components/ui/button';
import { Input } from '@/components/ui/input';
import { Label } from '@/components/ui/label';
import { Textarea } from '@/components/ui/textarea';
import { Select, SelectContent, SelectItem, SelectTrigger, SelectValue } from '@/components/ui/select';
import { Dialog, DialogContent, DialogHeader, DialogTitle, DialogTrigger, DialogFooter } from '@/components/ui/dialog';
import {
  DATA_SOURCE_LABELS,
  EDUCATION_LEVEL_LABELS,
  EDUCATION_STATUS_LABELS,
  type ContactEducation,
} from '@/hooks/useContactPersonalData';
import { SourceBadge } from './PersonalDataSourceBadge';

export type EducationDraft = Omit<
  ContactEducation,
  'id' | 'contact_id' | 'user_id' | 'created_at' | 'updated_at'
>;

const EDU_LEVELS = Object.keys(EDUCATION_LEVEL_LABELS);
const EDU_STATUS = Object.keys(EDUCATION_STATUS_LABELS);
const SOURCES = Object.keys(DATA_SOURCE_LABELS);

const emptyEducation: EducationDraft = {
  level: 'graduacao',
  course: null,
  institution: null,
  status: 'concluido',
  start_year: null,
  end_year: null,
  source: 'manual',
  source_url: null,
  source_date: null,
  notes: null,
};

function EducationDialog({
  initialData,
  onSave,
  trigger,
}: {
  initialData?: ContactEducation;
  onSave: (data: EducationDraft) => void;
  trigger: React.ReactNode;
}) {
  const [open, setOpen] = useState(false);
  const [form, setForm] = useState<EducationDraft>(() => ({
    ...emptyEducation,
    ...(initialData
      ? {
          level: initialData.level,
          course: initialData.course,
          institution: initialData.institution,
          status: initialData.status,
          start_year: initialData.start_year,
          end_year: initialData.end_year,
          source: initialData.source,
          source_url: initialData.source_url,
          source_date: initialData.source_date,
          notes: initialData.notes,
        }
      : {}),
  }));

  const submit = () => {
    onSave({
      ...form,
      course: form.course?.trim() || null,
      institution: form.institution?.trim() || null,
      source_url: form.source_url?.trim() || null,
      notes: form.notes?.trim() || null,
    });
    setOpen(false);
  };

  return (
    <Dialog open={open} onOpenChange={setOpen}>
      <DialogTrigger asChild>{trigger}</DialogTrigger>
      <DialogContent className="max-w-lg">
        <DialogHeader>
          <DialogTitle>{initialData ? 'Editar formacao' : 'Nova formacao academica'}</DialogTitle>
        </DialogHeader>
        <div className="grid gap-3">
          <div className="grid grid-cols-2 gap-2">
            <div className="space-y-1">
              <Label className="text-xs">Nivel</Label>
              <Select value={form.level} onValueChange={(v) => setForm((f) => ({ ...f, level: v }))}>
                <SelectTrigger className="h-8"><SelectValue /></SelectTrigger>
                <SelectContent>
                  {EDU_LEVELS.map((l) => (
                    <SelectItem key={l} value={l}>{EDUCATION_LEVEL_LABELS[l]}</SelectItem>
                  ))}
                </SelectContent>
              </Select>
            </div>
            <div className="space-y-1">
              <Label className="text-xs">Situacao</Label>
              <Select value={form.status} onValueChange={(v) => setForm((f) => ({ ...f, status: v }))}>
                <SelectTrigger className="h-8"><SelectValue /></SelectTrigger>
                <SelectContent>
                  {EDU_STATUS.map((s) => (
                    <SelectItem key={s} value={s}>{EDUCATION_STATUS_LABELS[s]}</SelectItem>
                  ))}
                </SelectContent>
              </Select>
            </div>
          </div>
          <div className="space-y-1">
            <Label className="text-xs">Curso</Label>
            <Input
              className="h-8"
              value={form.course ?? ''}
              onChange={(e) => setForm((f) => ({ ...f, course: e.target.value }))}
              placeholder="Administracao de Empresas"
            />
          </div>
          <div className="space-y-1">
            <Label className="text-xs">Instituicao</Label>
            <Input
              className="h-8"
              value={form.institution ?? ''}
              onChange={(e) => setForm((f) => ({ ...f, institution: e.target.value }))}
              placeholder="USP"
            />
          </div>
          <div className="grid grid-cols-2 gap-2">
            <div className="space-y-1">
              <Label className="text-xs">Ano de inicio</Label>
              <Input
                className="h-8"
                type="number"
                value={form.start_year ?? ''}
                onChange={(e) => setForm((f) => ({ ...f, start_year: e.target.value ? Number(e.target.value) : null }))}
              />
            </div>
            <div className="space-y-1">
              <Label className="text-xs">Ano de conclusao</Label>
              <Input
                className="h-8"
                type="number"
                value={form.end_year ?? ''}
                onChange={(e) => setForm((f) => ({ ...f, end_year: e.target.value ? Number(e.target.value) : null }))}
              />
            </div>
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
            <Label className="text-xs">Observacoes</Label>
            <Textarea
              className="min-h-[60px] text-sm"
              value={form.notes ?? ''}
              onChange={(e) => setForm((f) => ({ ...f, notes: e.target.value }))}
            />
          </div>
        </div>
        <DialogFooter>
          <Button variant="outline" size="sm" onClick={() => setOpen(false)}>Cancelar</Button>
          <Button size="sm" onClick={submit}>Salvar</Button>
        </DialogFooter>
      </DialogContent>
    </Dialog>
  );
}

export function EducationCard({
  education,
  onAdd,
  onUpdate,
  onDelete,
}: {
  education: ContactEducation[];
  onAdd: (data: EducationDraft) => void;
  onUpdate: (id: string, updates: EducationDraft) => void;
  onDelete: (id: string) => void;
}) {
  return (
    <Card>
      <CardHeader className="pb-3">
        <CardTitle className="flex items-center justify-between text-sm font-medium">
          <div className="flex items-center gap-2">
            <GraduationCap className="h-4 w-4 text-primary" />
            Formacao academica ({education.length})
          </div>
          <EducationDialog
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
        {education.length > 0 ? education.map((edu) => (
          <div key={edu.id} className="rounded-lg border p-2.5 text-sm space-y-1 group">
            <div className="flex items-start justify-between gap-2">
              <div className="min-w-0">
                <p className="font-medium text-foreground truncate">
                  {edu.course || EDUCATION_LEVEL_LABELS[edu.level] || 'Formacao'}
                </p>
                <p className="text-xs text-muted-foreground truncate">
                  {[edu.institution, EDUCATION_STATUS_LABELS[edu.status], edu.end_year ?? edu.start_year]
                    .filter(Boolean)
                    .join(' · ')}
                </p>
              </div>
              <div className="flex items-center gap-1">
                <Badge variant="secondary" className="text-[10px]">
                  {EDUCATION_LEVEL_LABELS[edu.level] ?? edu.level}
                </Badge>
                <div className="flex items-center opacity-0 group-hover:opacity-100 transition-opacity">
                  <EducationDialog
                    initialData={edu}
                    onSave={(updates) => onUpdate(edu.id, updates)}
                    trigger={
                      <button
                        aria-label={`Editar ${edu.course ?? 'formacao'}`}
                        className="rounded p-0.5 text-muted-foreground hover:text-primary transition-colors"
                      >
                        <Edit2 className="h-3 w-3" />
                      </button>
                    }
                  />
                  <button
                    onClick={() => onDelete(edu.id)}
                    aria-label={`Remover ${edu.course ?? 'formacao'}`}
                    className="rounded p-0.5 text-muted-foreground hover:text-destructive transition-colors"
                  >
                    <Trash2 className="h-3 w-3" />
                  </button>
                </div>
              </div>
            </div>
            <div className="flex items-center gap-2">
              <SourceBadge source={edu.source} date={edu.source_date} />
              {edu.source_url && (
                <a
                  href={edu.source_url}
                  target="_blank"
                  rel="noopener noreferrer"
                  className="inline-flex items-center gap-0.5 text-[10px] text-primary hover:underline"
                >
                  <ExternalLink className="h-2.5 w-2.5" />fonte
                </a>
              )}
            </div>
            {edu.notes && <p className="text-[10px] text-muted-foreground italic">{edu.notes}</p>}
          </div>
        )) : (
          <p className="text-xs text-muted-foreground text-center py-4">Nenhuma formacao registrada</p>
        )}
      </CardContent>
    </Card>
  );
}