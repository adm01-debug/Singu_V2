import { useState } from 'react';
import { Loader2 } from 'lucide-react';
import { Card, CardContent, CardDescription, CardHeader, CardTitle } from '@/components/ui/card';
import { Badge } from '@/components/ui/badge';
import { Button } from '@/components/ui/button';
import { Skeleton } from '@/components/ui/skeleton';
import { Select, SelectContent, SelectItem, SelectTrigger, SelectValue } from '@/components/ui/select';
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
import { useDesativarRedeSocial, useRedesSociais, type RedeSocial } from '@/hooks/useQualidadeCadastro';
import type { TipoEntidadeSocial } from '@/hooks/qualidadeCadastro.regras';
import { SeletorContato, SeletorEmpresa } from './SeletorEntidade';

export function RedesSociaisCard() {
  const [tipo, setTipo] = useState<TipoEntidadeSocial>('company');
  const [entidade, setEntidade] = useState<{ id: string; nome: string } | null>(null);
  const [alvo, setAlvo] = useState<RedeSocial | null>(null);
  const redes = useRedesSociais(tipo, entidade?.id ?? null);
  const desativar = useDesativarRedeSocial();

  const confirmar = () => {
    if (alvo && entidade) {
      desativar.mutate({ tipo, entidadeId: entidade.id, plataforma: alvo.plataforma });
    }
    setAlvo(null);
  };

  return (
    <Card>
      <CardHeader>
        <CardTitle>Redes sociais desatualizadas</CardTitle>
        <CardDescription>
          Desative o perfil que deixou de existir ou que está errado. O registro é mantido, só deixa de contar como ativo.
        </CardDescription>
      </CardHeader>
      <CardContent className="space-y-3">
        <Select
          value={tipo}
          onValueChange={(v) => {
            setTipo(v === 'contact' ? 'contact' : 'company');
            setEntidade(null);
          }}
        >
          <SelectTrigger className="w-48" aria-label="Tipo de cadastro">
            <SelectValue />
          </SelectTrigger>
          <SelectContent>
            <SelectItem value="company">Empresa</SelectItem>
            <SelectItem value="contact">Contato</SelectItem>
          </SelectContent>
        </Select>
        {tipo === 'company' ? (
          <SeletorEmpresa selecionadoId={entidade?.id ?? null} aoEscolher={(e) => setEntidade({ id: e.id, nome: e.nome_crm })} />
        ) : (
          <SeletorContato
            selecionadoId={entidade?.id ?? null}
            aoEscolher={(c) => setEntidade({ id: c.id, nome: c.full_name ?? 'Sem nome' })}
          />
        )}
        {entidade && (
          <div className="space-y-2">
            <p className="text-sm font-medium">Redes de {entidade.nome}</p>
            {redes.isLoading && <Skeleton className="h-16 w-full" />}
            {redes.isError && <p className="text-sm text-destructive">Não foi possível carregar as redes.</p>}
            {redes.data?.length === 0 && <p className="text-sm text-muted-foreground">Nenhuma rede cadastrada.</p>}
            {redes.data?.map((r) => (
              <div key={r.id} className="flex items-center gap-2 text-sm">
                <Badge variant={r.is_active ? 'default' : 'secondary'}>{r.plataforma}</Badge>
                <span className="flex-1 truncate">{r.handle ?? r.url ?? 'Sem endereço'}</span>
                {r.is_active ? (
                  <Button size="sm" variant="outline" disabled={desativar.isPending} onClick={() => setAlvo(r)}>
                    {desativar.isPending && <Loader2 className="mr-1 h-4 w-4 animate-spin" />}
                    Desativar
                  </Button>
                ) : (
                  <span className="text-xs text-muted-foreground">Inativa</span>
                )}
              </div>
            ))}
          </div>
        )}
      </CardContent>
      <AlertDialog open={alvo !== null} onOpenChange={(aberto) => !aberto && setAlvo(null)}>
        <AlertDialogContent>
          <AlertDialogHeader>
            <AlertDialogTitle>Desativar {alvo?.plataforma}?</AlertDialogTitle>
            <AlertDialogDescription>
              A rede deixa de aparecer como ativa para {entidade?.nome}. Todos os perfis dessa plataforma serão desativados.
            </AlertDialogDescription>
          </AlertDialogHeader>
          <AlertDialogFooter>
            <AlertDialogCancel>Cancelar</AlertDialogCancel>
            <AlertDialogAction onClick={confirmar}>Desativar</AlertDialogAction>
          </AlertDialogFooter>
        </AlertDialogContent>
      </AlertDialog>
    </Card>
  );
}
