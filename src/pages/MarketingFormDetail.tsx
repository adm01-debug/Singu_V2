import { useParams, Link } from 'react-router-dom';
import { Helmet } from 'react-helmet-async';
import { useState, useEffect } from 'react';
import { Card, CardContent, CardHeader, CardTitle } from '@/components/ui/card';
import { Button } from '@/components/ui/button';
import { Input } from '@/components/ui/input';
import { Label } from '@/components/ui/label';
import { Textarea } from '@/components/ui/textarea';
import { ArrowLeft, Save, Copy, ExternalLink } from 'lucide-react';
import { Select, SelectContent, SelectItem, SelectTrigger, SelectValue } from '@/components/ui/select';
import { useForm, useFormSubmissions, type MarketingForm } from '@/hooks/useForms';
import { useNurturingWorkflows } from '@/hooks/useNurturingWorkflows';
import { FormBuilder } from '@/components/marketing/FormBuilder';
import { PublicFormRenderer } from '@/components/marketing/PublicFormRenderer';
import { supabase } from '@/integrations/supabase/client';
import { toast } from 'sonner';
import { useQueryClient } from '@tanstack/react-query';
import { useAuth } from '@/hooks/useAuth';
import type { TablesUpdate } from '@/integrations/supabase/types';
import { parseApiError } from '@/lib/errorMessages';
import { ErrorState } from '@/components/feedback';
import { useNavigate } from 'react-router-dom';

export default function MarketingFormDetail() {
  const { id } = useParams<{ id: string }>();
  const navigate = useNavigate();
  const { user } = useAuth();
  const { data: form, isLoading, error: loadError, isFetching, refetch } = useForm(id);
  const { data: submissions = [] } = useFormSubmissions(id);
  const { workflows } = useNurturingWorkflows();
  const qc = useQueryClient();

  const [draft, setDraft] = useState<MarketingForm | null>(null);

  useEffect(() => {
    if (form) setDraft(form);
  }, [form]);

  if (isLoading) return <div className="container py-8 text-sm text-muted-foreground">Carregando...</div>;

  if (loadError) {
    return (
      <div className="container max-w-3xl py-8">
        <ErrorState
          title="Não foi possível carregar o formulário"
          description={parseApiError(loadError)}
          onRetry={() => { void refetch(); }}
          isRetrying={isFetching}
        />
      </div>
    );
  }

  if (form === null) {
    return (
      <div className="container max-w-3xl py-8">
        <ErrorState
          type="notFound"
          title="Formulário não encontrado"
          description="Ele pode ter sido excluído ou pertencer a outro usuário."
          secondaryAction={{ label: 'Voltar para Marketing', onClick: () => navigate('/marketing') }}
        />
      </div>
    );
  }

  if (!draft) return <div className="container py-8 text-sm text-muted-foreground">Carregando...</div>;

  const save = async () => {
    if (!user) return;
    const { error } = await supabase.from('forms').update({
      name: draft.name,
      description: draft.description,
      fields: draft.fields,
      redirect_url: draft.redirect_url,
      success_message: draft.success_message,
      nurturing_workflow_id: draft.nurturing_workflow_id,
    } as unknown as TablesUpdate<'forms'>).eq('user_id', user.id).eq('id', draft.id);
    if (error) toast.error(parseApiError(error));
    else {
      toast.success('Salvo!');
      qc.invalidateQueries({ queryKey: ['marketing-form', id] });
      qc.invalidateQueries({ queryKey: ['marketing-forms'] });
    }
  };

  const url = `${window.location.origin}/f/${draft.slug}`;

  return (
    <div className="container max-w-6xl py-6 space-y-4">
      <Helmet><title>{draft.name} — Form</title></Helmet>

      <div className="flex items-center justify-between">
        <Button asChild variant="ghost" size="sm" className="gap-1">
          <Link to="/marketing"><ArrowLeft className="w-4 h-4" /> Marketing</Link>
        </Button>
        <div className="flex items-center gap-2">
          <Button size="sm" variant="outline" className="gap-1" onClick={() => { navigator.clipboard.writeText(url).then(() => toast.success('URL copiada')).catch(() => toast.error('Não foi possível copiar')); }}>
            <Copy className="w-4 h-4" /> Copiar URL
          </Button>
          {draft.is_published && (
            <Button asChild size="sm" variant="outline" className="gap-1">
              <a href={`/f/${draft.slug}`} target="_blank" rel="noreferrer"><ExternalLink className="w-4 h-4" /> Abrir público</a>
            </Button>
          )}
          <Button size="sm" variant="default" className="gap-1" onClick={save}>
            <Save className="w-4 h-4" /> Salvar
          </Button>
        </div>
      </div>

      <div className="grid lg:grid-cols-2 gap-4">
        <div className="space-y-4">
          <Card>
            <CardHeader><CardTitle className="text-sm">Configurações</CardTitle></CardHeader>
            <CardContent className="space-y-3">
              <div className="space-y-1">
                <Label className="text-xs">Nome</Label>
                <Input value={draft.name} onChange={(e) => setDraft({ ...draft, name: e.target.value })} />
              </div>
              <div className="space-y-1">
                <Label className="text-xs">Descrição</Label>
                <Textarea value={draft.description ?? ''} onChange={(e) => setDraft({ ...draft, description: e.target.value })} rows={2} />
              </div>
              <div className="space-y-1">
                <Label className="text-xs">URL pública</Label>
                <p className="text-xs font-mono text-muted-foreground break-all">{url}</p>
              </div>
              <div className="space-y-1">
                <Label className="text-xs">Mensagem de sucesso</Label>
                <Input value={draft.success_message ?? ''} onChange={(e) => setDraft({ ...draft, success_message: e.target.value })} />
              </div>
              <div className="space-y-1">
                <Label className="text-xs">Redirect URL (opcional)</Label>
                <Input placeholder="https://..." value={draft.redirect_url ?? ''} onChange={(e) => setDraft({ ...draft, redirect_url: e.target.value })} />
              </div>
              <div className="space-y-1">
                <Label className="text-xs">Fluxo de nutrição (opcional)</Label>
                <Select
                  value={draft.nurturing_workflow_id ?? 'none'}
                  onValueChange={(v) => setDraft({ ...draft, nurturing_workflow_id: v === 'none' ? null : v })}
                >
                  <SelectTrigger>
                    <SelectValue placeholder="Nenhum" />
                  </SelectTrigger>
                  <SelectContent>
                    <SelectItem value="none">Nenhum</SelectItem>
                    {workflows.map((w) => (
                      <SelectItem key={w.id} value={w.id}>
                        {w.name}{w.is_active ? '' : ' (pausado)'}
                      </SelectItem>
                    ))}
                  </SelectContent>
                </Select>
                <p className="text-[11px] text-muted-foreground">
                  Quem preencher este formulário entra neste fluxo automaticamente. Fluxos pausados não recebem novas inscrições.
                </p>
              </div>
            </CardContent>
          </Card>

          <Card>
            <CardHeader><CardTitle className="text-sm">Campos</CardTitle></CardHeader>
            <CardContent>
              <FormBuilder fields={draft.fields} onChange={(fields) => setDraft({ ...draft, fields })} />
            </CardContent>
          </Card>
        </div>

        <div className="space-y-4">
          <Card>
            <CardHeader><CardTitle className="text-sm">Preview</CardTitle></CardHeader>
            <CardContent>
              <PublicFormRenderer fields={draft.fields} onSubmit={async () => { toast.info('Preview — submissão desativada aqui'); }} />
            </CardContent>
          </Card>

          <Card>
            <CardHeader>
              <CardTitle className="text-sm flex items-center justify-between">
                <span>Últimas submissões</span>
                <span className="text-xs text-muted-foreground font-normal">{submissions.length}</span>
              </CardTitle>
            </CardHeader>
            <CardContent className="max-h-96 overflow-auto space-y-2">
              {submissions.length === 0 && <p className="text-xs text-muted-foreground italic">Sem submissões ainda.</p>}
              {submissions.map((s) => (
                <div key={s.id} className="text-xs p-2 rounded border border-border/60 space-y-1">
                  <div className="flex justify-between">
                    <span className="text-muted-foreground">{new Date(s.created_at).toLocaleString('pt-BR')}</span>
                    {s.utm_source && <span className="font-mono">{s.utm_source}</span>}
                  </div>
                  <pre className="text-[10px] font-mono whitespace-pre-wrap break-all">{JSON.stringify(s.data, null, 2)}</pre>
                </div>
              ))}
            </CardContent>
          </Card>
        </div>
      </div>
    </div>
  );
}
