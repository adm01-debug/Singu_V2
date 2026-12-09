import { useState } from 'react';
import { ClipboardCopy, FilePlus2, History } from 'lucide-react';
import { Badge } from '@/components/ui/badge';
import { Button } from '@/components/ui/button';
import { Card, CardContent, CardHeader, CardTitle } from '@/components/ui/card';
import { Skeleton } from '@/components/ui/skeleton';
import { TIPOS_MODELO, useModelosInteracao, type ModeloInteracao } from '@/hooks/useModelosInteracao';
import { NovoModeloDialog } from './NovoModeloDialog';
import { UsarModeloDialog, type ModoUso } from './UsarModeloDialog';

const rotuloTipo = (tipo: string) => TIPOS_MODELO.find((t) => t.value === tipo)?.label ?? tipo;

export function ModelosInteracaoPanel() {
  const modelos = useModelosInteracao();
  const [novo, setNovo] = useState(false);
  const [uso, setUso] = useState<{ modelo: ModeloInteracao; modo: ModoUso } | null>(null);

  return (
    <div className="space-y-4">
      <div className="flex items-center justify-between gap-2">
        <p className="text-sm text-muted-foreground">Textos prontos para ligações, e-mails, WhatsApp e reuniões.</p>
        <Button onClick={() => setNovo(true)}><FilePlus2 className="mr-2 h-4 w-4" /> Novo modelo</Button>
      </div>

      {modelos.isLoading && (
        <div className="grid gap-3 md:grid-cols-2">{[0, 1, 2, 3].map((i) => <Skeleton key={i} className="h-36 w-full" />)}</div>
      )}
      {modelos.isError && (
        <div role="alert" className="rounded-md border border-destructive/40 p-4 text-sm text-destructive">
          Não foi possível carregar os modelos.{' '}
          <Button variant="link" className="h-auto p-0" onClick={() => void modelos.refetch()}>Tentar de novo</Button>
        </div>
      )}
      {modelos.isSuccess && modelos.data.length === 0 && (
        <p className="rounded-md border border-dashed p-8 text-center text-sm text-muted-foreground">Nenhum modelo ainda. Crie o primeiro em “Novo modelo”.</p>
      )}

      <div className="grid gap-3 md:grid-cols-2">
        {(modelos.data ?? []).map((m) => (
          <Card key={m.id}>
            <CardHeader className="pb-2">
              <CardTitle className="flex items-start justify-between gap-2 text-base">
                <span className="break-words">{m.name}</span>
                <span className="flex shrink-0 gap-1">
                  <Badge variant="secondary">{rotuloTipo(m.type)}</Badge>
                  {m.is_public && <Badge variant="outline">Público</Badge>}
                </span>
              </CardTitle>
            </CardHeader>
            <CardContent className="space-y-3">
              {m.subject && <p className="text-sm font-medium">{m.subject}</p>}
              <p className="line-clamp-3 whitespace-pre-line text-sm text-muted-foreground">{m.content || 'Sem texto.'}</p>
              <div className="flex flex-wrap gap-1">
                {(m.tags ?? []).map((t) => <Badge key={t} variant="outline">{t}</Badge>)}
              </div>
              <div className="flex flex-wrap items-center justify-between gap-2">
                <span className="text-xs text-muted-foreground">{m.usage_count ?? 0} {(m.usage_count ?? 0) === 1 ? 'uso' : 'usos'}</span>
                <span className="flex gap-2">
                  <Button size="sm" variant="outline" onClick={() => setUso({ modelo: m, modo: 'copiar' })}><ClipboardCopy className="mr-1 h-4 w-4" /> Copiar texto</Button>
                  <Button size="sm" onClick={() => setUso({ modelo: m, modo: 'registrar' })}><History className="mr-1 h-4 w-4" /> Registrar interação</Button>
                </span>
              </div>
            </CardContent>
          </Card>
        ))}
      </div>

      <NovoModeloDialog aberto={novo} aoFechar={() => setNovo(false)} />
      {/* key força estado limpo a cada modelo/modo aberto */}
      <UsarModeloDialog key={uso ? `${uso.modelo.id}-${uso.modo}` : 'fechado'} modelo={uso?.modelo ?? null} modo={uso?.modo ?? 'copiar'} aoFechar={() => setUso(null)} />
    </div>
  );
}
