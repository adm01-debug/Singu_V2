import { useState } from 'react';
import { format } from 'date-fns';
import { Plus, Tag, X, Zap } from 'lucide-react';
import { Button } from '@/components/ui/button';
import { Card, CardContent, CardHeader, CardTitle } from '@/components/ui/card';
import { Input } from '@/components/ui/input';
import { Textarea } from '@/components/ui/textarea';
import { Badge } from '@/components/ui/badge';
import { Label } from '@/components/ui/label';
import { Skeleton } from '@/components/ui/skeleton';
import { Select, SelectContent, SelectItem, SelectTrigger, SelectValue } from '@/components/ui/select';
import {
  AlertDialog, AlertDialogAction, AlertDialogCancel, AlertDialogContent,
  AlertDialogDescription, AlertDialogFooter, AlertDialogHeader, AlertDialogTitle,
} from '@/components/ui/alert-dialog';
import { CompanyAgendaCard } from '@/components/company-detail/CompanyAgendaCard';
import { CompanyStructureCard } from '@/components/company-detail/CompanyStructureCard';
import { CompanyNotesNpsCard } from './CompanyNotesNpsCard';
import { CompanyCommercialActionsCard } from '@/components/company-detail/CompanyCommercialActionsCard';
import { useVendedores } from '@/hooks/useBibliotecaRelatorios';
import {
  STATUS_EMPRESA, TIPOS_ATIVIDADE, statusExigeConfirmacao, useAcoesEmpresa, useEstadoEmpresa,
  validarAtividade, validarTag, type StatusEmpresa, type TipoAtividade,
} from '@/hooks/useCompanyQuickActions';

const hojeLocal = () => format(new Date(), 'yyyy-MM-dd');

export function CompanyQuickActionsPanel({ companyId }: { companyId: string }) {
  const { data: estado, isLoading, isError, refetch } = useEstadoEmpresa(companyId);
  const { data: vendedores = [], isError: vendedoresErro } = useVendedores();
  const { registrar, adicionarTag, removerTag, mudarStatus } = useAcoesEmpresa(companyId);

  const [tipo, setTipo] = useState<TipoAtividade>('call');
  const [vendedor, setVendedor] = useState('');
  const [resumo, setResumo] = useState('');
  const [data, setData] = useState('');
  const [tocado, setTocado] = useState(false);
  const [novaTag, setNovaTag] = useState('');
  const [tagTocada, setTagTocada] = useState(false);
  const [statusPendente, setStatusPendente] = useState<StatusEmpresa | null>(null);

  const agendando = tipo === 'schedule_visit';
  const input = { tipo, vendedorId: vendedor ? Number(vendedor) : null, resumo, data };
  const erroAtividade = tocado ? validarAtividade(input, hojeLocal()) : null;
  const tags = estado?.tags ?? [];
  const erroTag = tagTocada ? validarTag(novaTag, tags) : null;

  const enviar = () => {
    setTocado(true);
    if (validarAtividade(input, hojeLocal())) return;
    registrar.mutate(input, { onSuccess: () => { setResumo(''); setData(''); setTocado(false); } });
  };

  const incluirTag = () => {
    setTagTocada(true);
    if (validarTag(novaTag, tags)) return;
    adicionarTag.mutate(novaTag, { onSuccess: () => { setNovaTag(''); setTagTocada(false); } });
  };

  const escolherStatus = (novo: StatusEmpresa) => {
    if (statusExigeConfirmacao(estado?.status ?? null, novo)) setStatusPendente(novo);
    else if (novo !== estado?.status) mudarStatus.mutate(novo);
  };

  const confirmarStatus = () => {
    if (statusPendente) mudarStatus.mutate(statusPendente);
    setStatusPendente(null);
  };

  return (
    <div className="space-y-4">
      <Card>
        <CardHeader><CardTitle className="flex items-center gap-2 text-base"><Zap className="h-4 w-4" /> Registrar atividade</CardTitle></CardHeader>
        <CardContent className="space-y-3">
          <div className="grid gap-3 sm:grid-cols-2">
            <div className="space-y-1">
              <Label>Tipo</Label>
              <Select value={tipo} onValueChange={(v) => setTipo(v as TipoAtividade)}>
                <SelectTrigger><SelectValue /></SelectTrigger>
                <SelectContent>{TIPOS_ATIVIDADE.map((t) => <SelectItem key={t.value} value={t.value}>{t.label}</SelectItem>)}</SelectContent>
              </Select>
            </div>
            <div className="space-y-1">
              <Label>Vendedor responsável</Label>
              <Select value={vendedor} onValueChange={setVendedor}>
                <SelectTrigger><SelectValue placeholder={vendedoresErro ? 'Falha ao carregar vendedores' : 'Selecione'} /></SelectTrigger>
                <SelectContent>{vendedores.map((v) => <SelectItem key={v.id} value={String(v.id)}>{v.nome}</SelectItem>)}</SelectContent>
              </Select>
            </div>
          </div>
          <div className="space-y-1">
            <Label htmlFor="atv-data">{agendando ? 'Data da visita' : 'Follow-up (opcional)'}</Label>
            <Input id="atv-data" type="date" min={hojeLocal()} value={data} onChange={(e) => setData(e.target.value)} className="sm:w-48" />
          </div>
          <div className="space-y-1">
            <Label htmlFor="atv-resumo">{agendando ? 'Observação (opcional)' : 'O que aconteceu'}</Label>
            <Textarea id="atv-resumo" rows={3} value={resumo} onChange={(e) => setResumo(e.target.value)} aria-invalid={!!erroAtividade} />
          </div>
          {erroAtividade && <p className="text-xs text-destructive">{erroAtividade}</p>}
          <div className="flex justify-end">
            <Button size="sm" onClick={enviar} disabled={registrar.isPending}>{agendando ? 'Agendar' : 'Registrar'}</Button>
          </div>
        </CardContent>
      </Card>

      <Card>
        <CardHeader><CardTitle className="flex items-center gap-2 text-base"><Tag className="h-4 w-4" /> Tags e status</CardTitle></CardHeader>
        <CardContent className="space-y-4">
          {isLoading && <Skeleton className="h-16 w-full" />}
          {isError && (
            <p className="text-sm text-destructive">
              Não foi possível carregar tags e status.{' '}
              <button className="underline" onClick={() => refetch()}>Tentar de novo</button>
            </p>
          )}
          {!isLoading && !isError && (
            <>
              <div className="space-y-2">
                <div className="flex flex-wrap gap-2">
                  {tags.length === 0 && <p className="text-sm text-muted-foreground">Nenhuma tag nesta empresa.</p>}
                  {tags.map((t) => (
                    <Badge key={t} variant="secondary" className="gap-1">
                      {t}
                      <button aria-label={`Remover tag ${t}`} disabled={removerTag.isPending} onClick={() => removerTag.mutate(t)}><X className="h-3 w-3" /></button>
                    </Badge>
                  ))}
                </div>
                <div className="flex gap-2">
                  <Input value={novaTag} onChange={(e) => setNovaTag(e.target.value)} placeholder="Nova tag" className="max-w-xs"
                    onKeyDown={(e) => { if (e.key === 'Enter') incluirTag(); }} aria-invalid={!!erroTag} />
                  <Button size="sm" variant="outline" onClick={incluirTag} disabled={adicionarTag.isPending}><Plus className="mr-1 h-4 w-4" /> Adicionar</Button>
                </div>
                {erroTag && <p className="text-xs text-destructive">{erroTag}</p>}
              </div>
              <div className="space-y-1">
                <Label>Status da empresa</Label>
                <Select value={estado?.status ?? ''} onValueChange={(v) => escolherStatus(v as StatusEmpresa)} disabled={mudarStatus.isPending}>
                  <SelectTrigger className="w-48"><SelectValue placeholder="—" /></SelectTrigger>
                  <SelectContent>{STATUS_EMPRESA.map((s) => <SelectItem key={s.value} value={s.value}>{s.label}</SelectItem>)}</SelectContent>
                </Select>
              </div>
            </>
          )}
        </CardContent>
      </Card>

      <CompanyAgendaCard companyId={companyId} />
      <CompanyCommercialActionsCard companyId={companyId} />
      <CompanyStructureCard companyId={companyId} />
      <CompanyNotesNpsCard companyId={companyId} />

      <AlertDialog open={!!statusPendente} onOpenChange={(o) => { if (!o) setStatusPendente(null); }}>
        <AlertDialogContent>
          <AlertDialogHeader>
            <AlertDialogTitle>Alterar status para “{STATUS_EMPRESA.find((s) => s.value === statusPendente)?.label}”?</AlertDialogTitle>
            <AlertDialogDescription>A empresa deixa de aparecer como ativa nas rotinas comerciais. Você pode voltar para “Ativo” depois.</AlertDialogDescription>
          </AlertDialogHeader>
          <AlertDialogFooter>
            <AlertDialogCancel>Cancelar</AlertDialogCancel>
            <AlertDialogAction onClick={confirmarStatus}>Confirmar</AlertDialogAction>
          </AlertDialogFooter>
        </AlertDialogContent>
      </AlertDialog>
    </div>
  );
}
