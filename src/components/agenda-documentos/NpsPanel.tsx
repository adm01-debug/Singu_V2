import { useState } from 'react';
import { format } from 'date-fns';
import { ptBR } from 'date-fns/locale';
import { Badge } from '@/components/ui/badge';
import { Button } from '@/components/ui/button';
import { Card, CardContent, CardHeader, CardTitle } from '@/components/ui/card';
import { Input } from '@/components/ui/input';
import { Label } from '@/components/ui/label';
import { Skeleton } from '@/components/ui/skeleton';
import { Textarea } from '@/components/ui/textarea';
import { categoriaNps, parseNota, validarNps, type CategoriaNps } from '@/hooks/agendaDocumentosRegras';
import { useNpsPendentes, useRegistrarNps } from '@/hooks/useModelosNpsCusto';

const ROTULO: Record<CategoriaNps, string> = { promotor: 'Promotor', neutro: 'Neutro', detrator: 'Detrator' };

export function NpsPanel() {
  const { data: pesquisas = [], isLoading, isError, refetch } = useNpsPendentes();
  const registrar = useRegistrarNps();
  const [aberta, setAberta] = useState<string | null>(null);
  const [nota, setNota] = useState('');
  const [comentario, setComentario] = useState('');
  const [tocado, setTocado] = useState(false);
  const erro = tocado ? validarNps({ nota, comentario }) : null;
  const n = parseNota(nota);

  const fechar = () => { setAberta(null); setNota(''); setComentario(''); setTocado(false); };

  const enviar = (id: string) => {
    setTocado(true);
    if (validarNps({ nota, comentario })) return;
    if (!window.confirm(`Registrar nota ${nota} para esta pesquisa? A resposta não pode ser alterada depois.`)) return;
    registrar.mutate({ pesquisaId: id, nota, comentario }, { onSuccess: fechar });
  };

  return (
    <Card>
      <CardHeader><CardTitle className="text-base">Registrar resposta de NPS</CardTitle></CardHeader>
      <CardContent className="space-y-2">
        <p className="text-xs text-muted-foreground">Para pesquisas enviadas e ainda sem resposta (por exemplo, quando o cliente respondeu por telefone). Cada pesquisa só aceita uma resposta.</p>
        {isLoading && <Skeleton className="h-16 w-full" />}
        {isError && <p className="text-sm text-destructive">Não foi possível carregar as pesquisas. <button className="underline" onClick={() => refetch()}>Tentar de novo</button></p>}
        {!isLoading && !isError && pesquisas.length === 0 && <p className="text-sm text-muted-foreground">Nenhuma pesquisa de NPS aguardando resposta.</p>}
        <ul className="space-y-2">
          {pesquisas.map((p) => (
            <li key={p.id} className="rounded-md border px-3 py-2 text-sm">
              <div className="flex items-center justify-between gap-2">
                <div>
                  <p className="font-medium">{p.empresa ?? p.contato ?? 'Cliente sem nome'}</p>
                  <p className="text-xs text-muted-foreground">
                    {p.empresa && p.contato ? `${p.contato} · ` : ''}Enviada em {p.enviadaEm ? format(new Date(p.enviadaEm), 'dd/MM/yyyy', { locale: ptBR }) : '—'}
                  </p>
                </div>
                <Button size="sm" variant="outline" onClick={() => (aberta === p.id ? fechar() : (fechar(), setAberta(p.id)))}>
                  {aberta === p.id ? 'Cancelar' : 'Registrar resposta'}
                </Button>
              </div>
              {aberta === p.id && (
                <div className="mt-3 space-y-3">
                  <div className="flex items-end gap-3">
                    <div className="space-y-1"><Label htmlFor={`nps-${p.id}`}>Nota (0 a 10)</Label>
                      <Input id={`nps-${p.id}`} className="w-24" inputMode="numeric" value={nota} onChange={(e) => setNota(e.target.value)} aria-invalid={!!erro} /></div>
                    {n !== null && <Badge variant="outline">{ROTULO[categoriaNps(n)]}</Badge>}
                  </div>
                  <div className="space-y-1"><Label htmlFor={`nps-c-${p.id}`}>Comentário (opcional)</Label>
                    <Textarea id={`nps-c-${p.id}`} rows={2} value={comentario} onChange={(e) => setComentario(e.target.value)} /></div>
                  {erro && <p className="text-xs text-destructive">{erro}</p>}
                  <div className="flex justify-end"><Button size="sm" disabled={registrar.isPending} onClick={() => enviar(p.id)}>Salvar resposta</Button></div>
                </div>
              )}
            </li>
          ))}
        </ul>
      </CardContent>
    </Card>
  );
}
