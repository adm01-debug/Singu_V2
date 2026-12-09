import { useState } from 'react';
import { X } from 'lucide-react';
import { Card, CardContent, CardDescription, CardHeader, CardTitle } from '@/components/ui/card';
import { Badge } from '@/components/ui/badge';
import { Button } from '@/components/ui/button';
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
import { useRemoverTagEmpresa, type EmpresaBusca } from '@/hooks/useQualidadeCadastro';
import { SeletorEmpresa } from './SeletorEntidade';
import { GoogleMapsForm } from './GoogleMapsForm';
import { AgendarVisitaForm } from './AgendarVisitaForm';

export function EmpresaCard() {
  const [empresa, setEmpresa] = useState<EmpresaBusca | null>(null);
  const [tagAlvo, setTagAlvo] = useState<string | null>(null);
  const remover = useRemoverTagEmpresa();

  const confirmarRemocao = () => {
    if (empresa && tagAlvo) {
      remover.mutate(
        { empresaId: empresa.id, tag: tagAlvo },
        {
          onSuccess: () =>
            setEmpresa((atual) =>
              atual ? { ...atual, tags_array: (atual.tags_array ?? []).filter((t) => t !== tagAlvo) } : atual,
            ),
        },
      );
    }
    setTagAlvo(null);
  };

  return (
    <Card>
      <CardHeader>
        <CardTitle>Dados da empresa</CardTitle>
        <CardDescription>
          Escolha a empresa para ajustar tags, localização e agendar visita. Tags e localização só podem ser alteradas
          pelo responsável pela empresa.
        </CardDescription>
      </CardHeader>
      <CardContent className="space-y-6">
        <SeletorEmpresa selecionadoId={empresa?.id ?? null} aoEscolher={setEmpresa} />
        {empresa && (
          <>
            <div className="space-y-2">
              <h3 className="text-sm font-semibold">Tags de {empresa.nome_crm}</h3>
              {(empresa.tags_array ?? []).length === 0 && (
                <p className="text-sm text-muted-foreground">Sem tags.</p>
              )}
              <div className="flex flex-wrap gap-2">
                {(empresa.tags_array ?? []).map((tag) => (
                  <Badge key={tag} variant="secondary" className="gap-1">
                    {tag}
                    <Button
                      type="button"
                      size="icon"
                      variant="ghost"
                      className="h-4 w-4"
                      aria-label={`Remover tag ${tag}`}
                      disabled={remover.isPending}
                      onClick={() => setTagAlvo(tag)}
                    >
                      <X className="h-3 w-3" />
                    </Button>
                  </Badge>
                ))}
              </div>
            </div>
            <GoogleMapsForm key={`maps-${empresa.id}`} empresaId={empresa.id} />
            <AgendarVisitaForm key={`visita-${empresa.id}`} empresaId={empresa.id} />
          </>
        )}
      </CardContent>
      <AlertDialog open={tagAlvo !== null} onOpenChange={(aberto) => !aberto && setTagAlvo(null)}>
        <AlertDialogContent>
          <AlertDialogHeader>
            <AlertDialogTitle>Remover a tag "{tagAlvo}"?</AlertDialogTitle>
            <AlertDialogDescription>A tag sai da empresa {empresa?.nome_crm}. Para voltar, será preciso adicioná-la de novo.</AlertDialogDescription>
          </AlertDialogHeader>
          <AlertDialogFooter>
            <AlertDialogCancel>Cancelar</AlertDialogCancel>
            <AlertDialogAction onClick={confirmarRemocao}>Remover</AlertDialogAction>
          </AlertDialogFooter>
        </AlertDialogContent>
      </AlertDialog>
    </Card>
  );
}
