import { useState } from 'react';
import { Copy, FileText, Hash } from 'lucide-react';
import { toast } from 'sonner';
import { Alert, AlertDescription } from '@/components/ui/alert';
import { Button } from '@/components/ui/button';
import { Card, CardContent, CardHeader, CardTitle } from '@/components/ui/card';
import { Label } from '@/components/ui/label';
import { Skeleton } from '@/components/ui/skeleton';
import { Select, SelectContent, SelectItem, SelectTrigger, SelectValue } from '@/components/ui/select';
import {
  AlertDialog, AlertDialogAction, AlertDialogCancel, AlertDialogContent, AlertDialogDescription,
  AlertDialogFooter, AlertDialogHeader, AlertDialogTitle,
} from '@/components/ui/alert-dialog';
import { FiltroRelatorio } from '@/components/relatorios/FiltroRelatorio';
import { VARIAVEIS_SUPORTADAS, variaveisPendentes } from '@/hooks/agendaDocumentosRegras';
import { useAplicarModelo, useModelosMensagem, useReservarNumeroProposta } from '@/hooks/useModelosNpsCusto';

async function copiar(texto: string) {
  try {
    await navigator.clipboard.writeText(texto);
    toast.success('Copiado.');
  } catch {
    toast.error('Não foi possível copiar. Selecione o texto e copie manualmente.');
  }
}

export function ModelosPropostasPanel() {
  const { data: modelos = [], isLoading, isError, refetch } = useModelosMensagem();
  const aplicar = useAplicarModelo();
  const reservar = useReservarNumeroProposta();
  const [modeloId, setModeloId] = useState('');
  const [empresaId, setEmpresaId] = useState('');
  const [contatoId, setContatoId] = useState('');
  const [confirmaNumero, setConfirmaNumero] = useState(false);
  const pendentes = aplicar.data ? variaveisPendentes(`${aplicar.data.assunto ?? ''} ${aplicar.data.corpo}`) : [];

  return (
    <div className="space-y-4">
      <Card>
        <CardHeader><CardTitle className="flex items-center gap-2 text-base"><FileText className="h-4 w-4" /> Preencher modelo de mensagem</CardTitle></CardHeader>
        <CardContent className="space-y-3">
          <p className="text-xs text-muted-foreground">
            Troca {VARIAVEIS_SUPORTADAS.join(', ')} pelos dados da empresa e do contato escolhidos. O uso do modelo é contabilizado. Só a empresa da sua carteira pode ser usada.
          </p>
          {isLoading && <Skeleton className="h-10 w-full" />}
          {isError && <p className="text-sm text-destructive">Não foi possível carregar os modelos. <button className="underline" onClick={() => refetch()}>Tentar de novo</button></p>}
          {!isLoading && !isError && modelos.length === 0 && <p className="text-sm text-muted-foreground">Nenhum modelo de mensagem ativo.</p>}
          {modelos.length > 0 && (
            <div className="space-y-3">
              <div className="space-y-1"><Label>Modelo</Label>
                <Select value={modeloId} onValueChange={setModeloId}>
                  <SelectTrigger><SelectValue placeholder="Escolha um modelo" /></SelectTrigger>
                  <SelectContent>{modelos.map((m) => <SelectItem key={m.id} value={m.id}>{m.name} ({m.channel})</SelectItem>)}</SelectContent>
                </Select></div>
              <div className="grid gap-3 sm:grid-cols-2">
                <div className="space-y-1"><Label>Empresa (opcional)</Label>
                  <FiltroRelatorio param={{ nome: 'empresa', rotulo: 'Empresa do modelo', tipo: 'empresa' }} valor={empresaId} onChange={setEmpresaId} /></div>
                <div className="space-y-1"><Label>Contato (opcional)</Label>
                  <FiltroRelatorio param={{ nome: 'contato', rotulo: 'Contato do modelo', tipo: 'contato' }} valor={contatoId} onChange={setContatoId} /></div>
              </div>
              <div className="flex justify-end">
                <Button size="sm" disabled={!modeloId || aplicar.isPending} onClick={() => aplicar.mutate({ modeloId, empresaId, contatoId })}>Preencher modelo</Button>
              </div>
            </div>
          )}
          {aplicar.data && (
            <div className="space-y-2 rounded-md border p-3 text-sm">
              {aplicar.data.assunto && <p><span className="font-medium">Assunto:</span> {aplicar.data.assunto}</p>}
              <p className="whitespace-pre-wrap">{aplicar.data.corpo}</p>
              {pendentes.length > 0 && (
                <Alert><AlertDescription>Estas variáveis não são preenchidas automaticamente e continuam no texto: {pendentes.join(', ')}.</AlertDescription></Alert>
              )}
              <Button size="sm" variant="outline" onClick={() => void copiar(aplicar.data.corpo)}><Copy className="mr-1 h-4 w-4" /> Copiar mensagem</Button>
            </div>
          )}
        </CardContent>
      </Card>

      <Card>
        <CardHeader><CardTitle className="flex items-center gap-2 text-base"><Hash className="h-4 w-4" /> Reservar número de proposta</CardTitle></CardHeader>
        <CardContent className="space-y-3">
          <p className="text-sm text-muted-foreground">Gera o próximo número da sequência de propostas (PROP-ano-número). Cada clique consome um número; ele não volta se a proposta não for criada.</p>
          <Button size="sm" disabled={reservar.isPending} onClick={() => setConfirmaNumero(true)}>Gerar número</Button>
          {reservar.data && (
            <div className="flex items-center justify-between rounded-md border p-3">
              <span className="text-lg font-bold">{reservar.data}</span>
              <Button size="sm" variant="outline" onClick={() => void copiar(reservar.data)}><Copy className="mr-1 h-4 w-4" /> Copiar</Button>
            </div>
          )}
        </CardContent>
      </Card>

      <AlertDialog open={confirmaNumero} onOpenChange={setConfirmaNumero}>
        <AlertDialogContent>
          <AlertDialogHeader>
            <AlertDialogTitle>Gerar número de proposta?</AlertDialogTitle>
            <AlertDialogDescription>Isso consome o próximo número da sequência de propostas. Se ele não for usado, a numeração fica com um buraco. Não dá para desfazer.</AlertDialogDescription>
          </AlertDialogHeader>
          <AlertDialogFooter>
            <AlertDialogCancel>Cancelar</AlertDialogCancel>
            <AlertDialogAction onClick={() => reservar.mutate()}>Gerar número</AlertDialogAction>
          </AlertDialogFooter>
        </AlertDialogContent>
      </AlertDialog>
    </div>
  );
}
