import { useState } from 'react';
import { Loader2, Save } from 'lucide-react';
import { Card, CardContent, CardDescription, CardHeader, CardTitle } from '@/components/ui/card';
import { Input } from '@/components/ui/input';
import { Button } from '@/components/ui/button';
import { Skeleton } from '@/components/ui/skeleton';
import {
  AlertDialog,
  AlertDialogAction,
  AlertDialogCancel,
  AlertDialogContent,
  AlertDialogDescription,
  AlertDialogFooter,
  AlertDialogHeader,
  AlertDialogTitle,
} from '@/components/ui/alert-dialog';
import { useContactsSemApelido } from '@/hooks/useContactsSemApelidoView';
import { useSalvarApelido, useSalvarApelidosLote } from '@/hooks/useQualidadeCadastro';
import { APELIDO_MAX } from '@/hooks/qualidadeCadastro.regras';

export function ApelidosCard() {
  const { data, isLoading, isError, refetch } = useContactsSemApelido(50);
  const salvarUm = useSalvarApelido();
  const salvarLote = useSalvarApelidosLote();
  const [valores, setValores] = useState<Record<string, string>>({});
  const [confirmando, setConfirmando] = useState(false);

  const contatos = data ?? [];
  const preenchidos = contatos.filter((c) => (valores[c.contact_id] ?? '').trim() !== '');
  const ocupado = salvarUm.isPending || salvarLote.isPending;

  const limpar = (ids: string[]) =>
    setValores((atual) => Object.fromEntries(Object.entries(atual).filter(([id]) => !ids.includes(id))));

  const salvarLinha = (contatoId: string) =>
    salvarUm.mutate({ contatoId, apelido: valores[contatoId] ?? '' }, { onSuccess: () => limpar([contatoId]) });

  const confirmarLote = () => {
    const linhas = preenchidos.map((c) => ({ id: c.contact_id, apelido: valores[c.contact_id] ?? '' }));
    salvarLote.mutate(linhas, { onSuccess: () => limpar(linhas.map((l) => l.id)) });
    setConfirmando(false);
  };

  return (
    <Card>
      <CardHeader>
        <CardTitle>Contatos sem apelido</CardTitle>
        <CardDescription>
          As automações usam o apelido para tratar o contato. Os mais ativos aparecem primeiro.
        </CardDescription>
      </CardHeader>
      <CardContent className="space-y-3">
        {isLoading && <Skeleton className="h-32 w-full" />}
        {isError && (
          <div className="flex items-center gap-3 text-sm text-destructive">
            Não foi possível carregar os contatos.
            <Button size="sm" variant="outline" onClick={() => void refetch()}>
              Tentar de novo
            </Button>
          </div>
        )}
        {!isLoading && !isError && contatos.length === 0 && (
          <p className="text-sm text-muted-foreground">Todos os contatos já têm apelido.</p>
        )}
        {contatos.map((c) => (
          <div key={c.contact_id} className="flex flex-wrap items-center gap-2">
            <div className="min-w-48 flex-1">
              <p className="text-sm font-medium">{c.full_name}</p>
              <p className="text-xs text-muted-foreground">{c.empresa ?? 'Sem empresa'}</p>
            </div>
            <Input
              className="w-56"
              maxLength={APELIDO_MAX}
              placeholder="Apelido"
              aria-label={`Apelido de ${c.full_name}`}
              value={valores[c.contact_id] ?? ''}
              disabled={ocupado}
              onChange={(e) => setValores((v) => ({ ...v, [c.contact_id]: e.target.value }))}
            />
            <Button
              size="sm"
              variant="outline"
              disabled={ocupado || !(valores[c.contact_id] ?? '').trim()}
              onClick={() => salvarLinha(c.contact_id)}
            >
              {salvarUm.isPending && salvarUm.variables?.contatoId === c.contact_id ? (
                <Loader2 className="h-4 w-4 animate-spin" />
              ) : (
                <Save className="h-4 w-4" />
              )}
              <span className="ml-1">Salvar</span>
            </Button>
          </div>
        ))}
        {preenchidos.length > 0 && (
          <Button disabled={ocupado} onClick={() => setConfirmando(true)}>
            {salvarLote.isPending && <Loader2 className="mr-2 h-4 w-4 animate-spin" />}
            Salvar {preenchidos.length} preenchidos de uma vez
          </Button>
        )}
      </CardContent>
      <AlertDialog open={confirmando} onOpenChange={setConfirmando}>
        <AlertDialogContent>
          <AlertDialogHeader>
            <AlertDialogTitle>Salvar {preenchidos.length} apelidos?</AlertDialogTitle>
            <AlertDialogDescription>
              Os apelidos passam a valer nas automações e substituem o valor anterior desses contatos.
            </AlertDialogDescription>
          </AlertDialogHeader>
          <AlertDialogFooter>
            <AlertDialogCancel>Cancelar</AlertDialogCancel>
            <AlertDialogAction onClick={confirmarLote}>Salvar</AlertDialogAction>
          </AlertDialogFooter>
        </AlertDialogContent>
      </AlertDialog>
    </Card>
  );
}
