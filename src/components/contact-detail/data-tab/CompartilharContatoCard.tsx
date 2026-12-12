/**
 * Compartilhar o contato com um colega — leitor e escritor de `user_contacts_link`, tabela
 * que existia no banco sem nenhuma linha de código.
 *
 * O cartão diz na tela que o compartilhamento só passa a valer quando
 * `20261209173000_habilita_compartilhamento_de_contato.sql` for aplicada em produção. Essa
 * honestidade é o ponto: hoje nenhuma policy de `contacts` consulta o vínculo, então um
 * botão silencioso daria a entender que o colega passou a ver o contato — e ele não veria.
 */
import { useState } from 'react';
import { Card, CardContent, CardHeader, CardTitle } from '@/components/ui/card';
import { Alert, AlertDescription } from '@/components/ui/alert';
import { Badge } from '@/components/ui/badge';
import { Button } from '@/components/ui/button';
import { Label } from '@/components/ui/label';
import { Skeleton } from '@/components/ui/skeleton';
import {
  Select,
  SelectContent,
  SelectItem,
  SelectTrigger,
  SelectValue,
} from '@/components/ui/select';
import { Info, Share2, Trash2, UserPlus } from 'lucide-react';
import { format } from 'date-fns';
import { ptBR } from 'date-fns/locale';
import { toast } from 'sonner';
import { mensagemDeErroRelacionamento } from '@/hooks/useInteligenciaRelacionamento';
import {
  DESCRICAO_PERMISSAO,
  PERMISSOES_COMPARTILHAMENTO,
  ROTULO_PERMISSAO,
  useColegas,
  useCompartilharContato,
  useRevogarCompartilhamento,
  useVinculosDoContato,
  type PermissaoCompartilhamento,
} from '@/hooks/useCompartilharContato';

export function CompartilharContatoCard({ contactId }: { contactId: string }) {
  const [colegaId, setColegaId] = useState('');
  const [permissao, setPermissao] = useState<PermissaoCompartilhamento>('view');

  const vinculos = useVinculosDoContato(contactId);
  const colegas = useColegas();
  const compartilhar = useCompartilharContato();
  const revogar = useRevogarCompartilhamento(contactId);

  const nomeDoColega = (id: string): string =>
    colegas.data?.find((c) => c.id === id)?.nome ?? 'Colega';

  const compartilhavel = !colegas.isError && (colegas.data?.length ?? 0) > 0;

  async function aoCompartilhar(): Promise<void> {
    if (!colegaId) return;
    try {
      await compartilhar.mutateAsync({ contatoId: contactId, colegaId, permissao });
      toast.success(`Compartilhado com ${nomeDoColega(colegaId)}.`);
      setColegaId('');
    } catch (erro) {
      toast.error(mensagemDeErroRelacionamento(erro));
    }
  }

  async function aoRevogar(id: string, nome: string): Promise<void> {
    try {
      await revogar.mutateAsync(id);
      toast.success(`Acesso de ${nome} removido.`);
    } catch (erro) {
      toast.error(mensagemDeErroRelacionamento(erro));
    }
  }

  if (vinculos.isLoading) return <Skeleton className="h-48 w-full" />;

  return (
    <Card>
      <CardHeader className="pb-3">
        <CardTitle className="text-sm font-bold flex items-center gap-2">
          <Share2 className="h-4 w-4 text-primary" />
          Compartilhar com um colega
        </CardTitle>
      </CardHeader>
      <CardContent className="space-y-4">
        <Alert>
          <Info className="h-4 w-4" />
          <AlertDescription className="text-xs">
            O compartilhamento só passa a valer quando quem administra o banco aplicar a
            liberação de acesso (migration <code>20261209170000</code>). Até lá, registrar
            aqui não faz o colega ver o contato.
          </AlertDescription>
        </Alert>

        {colegas.isError ? (
          <p className="text-xs text-muted-foreground">
            {mensagemDeErroRelacionamento(colegas.error)}
          </p>
        ) : null}

        <div className="space-y-2">
          <Label htmlFor={`colega-${contactId}`} className="text-xs">
            Colega
          </Label>
          <Select value={colegaId} onValueChange={setColegaId} disabled={!compartilhavel}>
            <SelectTrigger id={`colega-${contactId}`} aria-label="Escolher colega">
              <SelectValue
                placeholder={colegas.isLoading ? 'Carregando…' : 'Escolha um colega'}
              />
            </SelectTrigger>
            <SelectContent>
              {(colegas.data ?? []).map((c) => (
                <SelectItem key={c.id} value={c.id}>
                  {c.nome}
                </SelectItem>
              ))}
            </SelectContent>
          </Select>
        </div>

        <div className="space-y-2">
          <Label htmlFor={`permissao-${contactId}`} className="text-xs">
            Permissão
          </Label>
          <Select
            value={permissao}
            onValueChange={(v) => setPermissao(v as PermissaoCompartilhamento)}
          >
            <SelectTrigger id={`permissao-${contactId}`} aria-label="Escolher permissão">
              <SelectValue />
            </SelectTrigger>
            <SelectContent>
              {PERMISSOES_COMPARTILHAMENTO.map((p) => (
                <SelectItem key={p} value={p}>
                  {ROTULO_PERMISSAO[p]}
                </SelectItem>
              ))}
            </SelectContent>
          </Select>
          <p className="text-[10px] text-muted-foreground">{DESCRICAO_PERMISSAO[permissao]}</p>
        </div>

        <Button
          type="button"
          size="sm"
          className="w-full"
          onClick={() => void aoCompartilhar()}
          disabled={!colegaId || compartilhar.isPending}
        >
          <UserPlus className="h-3.5 w-3.5 mr-1.5" />
          {compartilhar.isPending ? 'Compartilhando…' : 'Compartilhar'}
        </Button>

        <div className="space-y-2 border-t pt-3">
          <p className="text-xs font-semibold">Quem já tem acesso</p>
          {vinculos.isError ? (
            <p className="text-xs text-muted-foreground">
              {mensagemDeErroRelacionamento(vinculos.error)}
            </p>
          ) : (vinculos.data?.length ?? 0) === 0 ? (
            <p className="text-xs text-muted-foreground">
              Este contato não está compartilhado com ninguém.
            </p>
          ) : (
            (vinculos.data ?? []).map((v) => (
              <div
                key={v.id}
                className="flex items-center justify-between gap-2 text-xs p-2 rounded-lg bg-muted/30 border border-border/50"
              >
                <div className="min-w-0">
                  <p className="font-medium truncate">{nomeDoColega(v.user_id)}</p>
                  <p className="text-[10px] text-muted-foreground">
                    {v.created_at
                      ? format(new Date(v.created_at), "dd/MM/yyyy 'às' HH:mm", { locale: ptBR })
                      : 'Data não registrada'}
                  </p>
                </div>
                <div className="flex items-center gap-2 shrink-0">
                  <Badge variant="outline" className="text-[10px]">
                    {ROTULO_PERMISSAO[v.permission as PermissaoCompartilhamento] ?? v.permission}
                  </Badge>
                  <Button
                    type="button"
                    variant="ghost"
                    size="icon"
                    className="h-7 w-7"
                    aria-label={`Remover acesso de ${nomeDoColega(v.user_id)}`}
                    onClick={() => void aoRevogar(v.id, nomeDoColega(v.user_id))}
                    disabled={revogar.isPending}
                  >
                    <Trash2 className="h-3.5 w-3.5" />
                  </Button>
                </div>
              </div>
            ))
          )}
        </div>
      </CardContent>
    </Card>
  );
}
