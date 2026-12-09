import { useState } from 'react';
import { Mail, X } from 'lucide-react';
import { AlertDialog, AlertDialogAction, AlertDialogCancel, AlertDialogContent, AlertDialogDescription, AlertDialogFooter, AlertDialogHeader, AlertDialogTitle } from '@/components/ui/alert-dialog';
import { Badge } from '@/components/ui/badge';
import { Button } from '@/components/ui/button';
import { Card, CardContent, CardDescription, CardHeader, CardTitle } from '@/components/ui/card';
import { Input } from '@/components/ui/input';
import { Label } from '@/components/ui/label';
import { Select, SelectContent, SelectItem, SelectTrigger, SelectValue } from '@/components/ui/select';
import { useDebounce } from '@/hooks/useDebounce';
import {
  useAgendarEmailEmMassa,
  useBuscaEmpresas,
  useModelosEmail,
  type EmpresaOpcao,
} from '@/hooks/useCampanhasERelatorios';
import { LIMITES } from '@/hooks/relatoriosAgendadosRegras';

export function EmailMassaCard() {
  const modelos = useModelosEmail();
  const agendar = useAgendarEmailEmMassa();
  const [templateId, setTemplateId] = useState('');
  const [quando, setQuando] = useState('');
  const [termo, setTermo] = useState('');
  const [selecionadas, setSelecionadas] = useState<EmpresaOpcao[]>([]);
  const [confirmando, setConfirmando] = useState(false);
  const busca = useBuscaEmpresas(useDebounce(termo, 300));

  const adicionar = (e: EmpresaOpcao) =>
    setSelecionadas((atual) => (atual.some((x) => x.id === e.id) ? atual : [...atual, e]));
  const remover = (id: string) => setSelecionadas((atual) => atual.filter((x) => x.id !== id));

  const confirmar = () => {
    setConfirmando(false);
    agendar.mutate(
      { templateId, idsEmpresas: selecionadas.map((e) => e.id), quando },
      { onSuccess: () => { setSelecionadas([]); setQuando(''); setTermo(''); } },
    );
  };

  return (
    <Card>
      <CardHeader>
        <CardTitle className="flex items-center gap-2 text-base">
          <Mail className="h-4 w-4" aria-hidden /> Agendar e-mail em massa
        </CardTitle>
        <CardDescription>
          Registra na linha do tempo de cada empresa selecionada um e-mail de saída com o assunto e o texto do modelo,
          na data escolhida. Esta ação não envia o e-mail.
        </CardDescription>
      </CardHeader>
      <CardContent className="space-y-4">
        <div className="grid gap-4 sm:grid-cols-2">
          <div className="space-y-1.5">
            <Label>Modelo de e-mail</Label>
            <Select value={templateId} onValueChange={setTemplateId} disabled={modelos.isLoading}>
              <SelectTrigger aria-label="Modelo de e-mail"><SelectValue placeholder="Escolha um modelo" /></SelectTrigger>
              <SelectContent>
                {modelos.data?.map((m) => <SelectItem key={m.id} value={m.id}>{m.name}</SelectItem>)}
              </SelectContent>
            </Select>
            {modelos.isError && <p className="text-xs text-destructive">Não foi possível carregar os modelos.</p>}
            {modelos.data?.length === 0 && <p className="text-xs text-muted-foreground">Nenhum modelo de e-mail cadastrado.</p>}
          </div>
          <div className="space-y-1.5">
            <Label htmlFor="em-quando">Data e hora</Label>
            <Input id="em-quando" type="datetime-local" value={quando} onChange={(e) => setQuando(e.target.value)} />
          </div>
        </div>
        <div className="space-y-1.5">
          <Label htmlFor="em-busca">Buscar empresa (mín. 2 letras)</Label>
          <Input id="em-busca" value={termo} onChange={(e) => setTermo(e.target.value)} />
          {busca.isFetching && <p className="text-xs text-muted-foreground">Buscando...</p>}
          {busca.isError && <p className="text-xs text-destructive">Falha na busca de empresas.</p>}
          {busca.data?.length === 0 && <p className="text-xs text-muted-foreground">Nenhuma empresa encontrada.</p>}
          <ul className="space-y-1">
            {busca.data?.map((e) => (
              <li key={e.id} className="flex items-center justify-between rounded-md border px-3 py-1.5 text-sm">
                <span className="truncate">{e.nome_fantasia || e.nome_crm}</span>
                <Button size="sm" variant="ghost" onClick={() => adicionar(e)} disabled={selecionadas.some((x) => x.id === e.id)}>
                  Adicionar
                </Button>
              </li>
            ))}
          </ul>
        </div>
        <div className="space-y-1.5">
          <Label>Empresas selecionadas ({selecionadas.length}/{LIMITES.empresasEmMassa})</Label>
          <div className="flex flex-wrap gap-1.5">
            {selecionadas.length === 0 && <span className="text-xs text-muted-foreground">Nenhuma empresa selecionada.</span>}
            {selecionadas.map((e) => (
              <Badge key={e.id} variant="secondary" className="gap-1">
                {e.nome_fantasia || e.nome_crm}
                <button type="button" aria-label={`Remover ${e.nome_crm}`} onClick={() => remover(e.id)}>
                  <X className="h-3 w-3" aria-hidden />
                </button>
              </Badge>
            ))}
          </div>
        </div>
        <Button onClick={() => setConfirmando(true)} disabled={agendar.isPending || selecionadas.length === 0}>
          {agendar.isPending ? 'Agendando...' : 'Agendar e-mails'}
        </Button>
      </CardContent>
      <AlertDialog open={confirmando} onOpenChange={setConfirmando}>
        <AlertDialogContent>
          <AlertDialogHeader>
            <AlertDialogTitle>Agendar {selecionadas.length} e-mail(s)?</AlertDialogTitle>
            <AlertDialogDescription>
              Será criado um registro de e-mail agendado para cada empresa selecionada. O registro não pode ser desfeito por esta tela.
            </AlertDialogDescription>
          </AlertDialogHeader>
          <AlertDialogFooter>
            <AlertDialogCancel>Cancelar</AlertDialogCancel>
            <AlertDialogAction onClick={confirmar}>Agendar</AlertDialogAction>
          </AlertDialogFooter>
        </AlertDialogContent>
      </AlertDialog>
    </Card>
  );
}
